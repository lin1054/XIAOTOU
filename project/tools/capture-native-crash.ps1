# Requires 64-bit Windows PowerShell 5.1 or PowerShell 7. No game files are changed.
# Attach briefly; first-chance AVs are passed to the application's own SEH handlers.
# Each dump contains ordinary thread stacks/contexts and modules, never full memory.
# Stop early by creating <OutputDirectory>/stop.request. Never terminate this debugger
# to stop the game; DebugSetProcessKillOnExit(false) also protects unexpected exit.
# Example (from the project):
# powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/capture-native-crash.ps1 -DurationSeconds 90
# -ProcessId selects an explicit target; without it, wait for exactly one war3.
# Wait for READY/ready.json before reproducing. summary.json reports detach/errors.
# capture-NNN.json supplies exception TID/address, module+RVA and AV read/write target;
# dumps deliberately have no ExceptionStream (use the sidecar to select its thread).
# This debugger observes all exceptions but only dumps first-chance access violations.
# Microsoft layouts/lifecycle:
# https://learn.microsoft.com/windows/win32/api/minwinbase/ns-minwinbase-debug_event
# https://learn.microsoft.com/windows/win32/api/winnt/ns-winnt-exception_record64
# https://learn.microsoft.com/windows/win32/api/debugapi/nf-debugapi-waitfordebugevent
[CmdletBinding()]
param(
    [ValidateRange(0, 2147483647)][int]$ProcessId = 0,
    [string]$OutputDirectory,
    [ValidateRange(1, 120)][int]$DurationSeconds = 90,
    [ValidateRange(1, 10)][int]$MaxCaptures = 3,
    [ValidateRange(128, 16384)][int]$StackBytes = 4096
)
$ErrorActionPreference = 'Stop'
if ([Environment]::OSVersion.Platform -ne 'Win32NT' -or [IntPtr]::Size -ne 8) {
    throw 'Use 64-bit PowerShell on Windows. Both x64 and WOW64 target processes are supported.'
}
if (-not $OutputDirectory) {
    $project = Split-Path -Parent $PSScriptRoot
    $OutputDirectory = Join-Path $project ('.vscode\logs\native-crash-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
}
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)

if (-not ('Xiaotou.NativeCrashCapture' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace Xiaotou {
public static class NativeCrashCapture {
    const uint DBG_CONTINUE = 0x00010002, DBG_EXCEPTION_NOT_HANDLED = 0x80010001;
    const uint AV = 0xC0000005, BREAKPOINT = 0x80000003, WX86_BREAKPOINT = 0x4000001F;
    // A 64-bit debugger receives the native 64-bit DEBUG_EVENT layout even for WOW64.
    // DWORDs at 0/4/8, padding at 12, union at 16, EXCEPTION_DEBUG_INFO size 160.
    // EXCEPTION_RECORD64: address +16, count +24, parameters +32, size 152.
    const int EVENT_SIZE = 176, UNION = 16, RECORD_SIZE = 152;
    // Normal (0) + ThreadInfo (0x1000). No FullMemory, DataSegs, IndirectMemory, etc.
    const uint DUMP_FLAGS = 0x00001000;
    static readonly Encoding Utf8 = new UTF8Encoding(false);
    static volatile bool cancelled;

    [DllImport("kernel32.dll", SetLastError=true)] static extern bool DebugActiveProcess(uint pid);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool DebugActiveProcessStop(uint pid);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool DebugSetProcessKillOnExit(bool kill);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool WaitForDebugEvent(IntPtr ev, uint timeout);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool ContinueDebugEvent(uint pid, uint tid, uint status);
    [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
    [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr OpenThread(uint access, bool inherit, uint tid);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool CloseHandle(IntPtr handle);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool IsWow64Process(IntPtr process, out bool wow64);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool Wow64GetThreadContext(IntPtr thread, IntPtr context);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool ReadProcessMemory(IntPtr process, IntPtr address, byte[] buffer, UIntPtr length, out UIntPtr read);
    [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr CreateToolhelp32Snapshot(uint flags, uint pid);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern bool Module32FirstW(IntPtr snapshot, ref ModuleEntry entry);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern bool Module32NextW(IntPtr snapshot, ref ModuleEntry entry);
    [DllImport("dbghelp.dll", SetLastError=true)] static extern bool MiniDumpWriteDump(IntPtr process, uint pid, IntPtr file, uint flags, IntPtr exception, IntPtr streams, IntPtr callback);
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
    struct ModuleEntry {
        public uint Size, ModuleId, ProcessId, GlobalUsage, ProcessUsage;
        public IntPtr BaseAddress;
        public uint BaseSize;
        public IntPtr ModuleHandle;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=256)] public string Name;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=260)] public string Path;
    }
    static string Hex(ulong value) { return "0x" + value.ToString("X"); }
    static uint U32(IntPtr p, int offset) { return unchecked((uint)Marshal.ReadInt32(p, offset)); }
    static ulong U64(IntPtr p, int offset) { return unchecked((ulong)Marshal.ReadInt64(p, offset)); }
    static string Error(string api) { return api + ": " + new Win32Exception(Marshal.GetLastWin32Error()).Message; }
    static Dictionary<string,object> Obj(params object[] pairs) {
        var result = new Dictionary<string,object>();
        for (int i=0; i<pairs.Length; i+=2) result[(string)pairs[i]]=pairs[i+1];
        return result;
    }
    // Keep the script compatible with .NET Framework and modern PowerShell runtimes.
    static string Json(object value) {
        if (value == null) return "null";
        string str = value as string;
        if (str != null) {
            var b = new StringBuilder("\"");
            foreach (char c in str) {
                if (c == '"') b.Append("\\\""); else if (c == '\\') b.Append("\\\\");
                else if (c < 32) b.Append("\\u" + ((int)c).ToString("x4")); else b.Append(c);
            }
            return b.Append('"').ToString();
        }
        if (value is bool) return (bool)value ? "true" : "false";
        var dict = value as IDictionary;
        if (dict != null) {
            var parts = new List<string>();
            foreach (DictionaryEntry item in dict) parts.Add(Json(item.Key.ToString())+":"+Json(item.Value));
            return "{"+String.Join(",",parts.ToArray())+"}";
        }
        var list = value as IEnumerable;
        if (list != null) {
            var parts = new List<string>(); foreach (object item in list) parts.Add(Json(item));
            return "["+String.Join(",",parts.ToArray())+"]";
        }
        return Convert.ToString(value, System.Globalization.CultureInfo.InvariantCulture);
    }
    static void Write(string path, object value) { File.WriteAllText(path, Json(value)+Environment.NewLine, Utf8); }
    static void OnCancel(object sender, ConsoleCancelEventArgs ev) { cancelled=true; ev.Cancel=true; }

    static List<object> Modules(uint pid, List<string> warnings) {
        var result = new List<object>();
        IntPtr snap = new IntPtr(-1);
        for (int i=0; i<3; i++) {
            snap = CreateToolhelp32Snapshot(0x18, pid); // MODULE | MODULE32, from a 64-bit debugger.
            if (snap != new IntPtr(-1) || Marshal.GetLastWin32Error()!=24) break;
        }
        if (snap == new IntPtr(-1)) { warnings.Add(Error("CreateToolhelp32Snapshot")); return result; }
        try {
            var entry = new ModuleEntry(); entry.Size=(uint)Marshal.SizeOf(typeof(ModuleEntry));
            if (!Module32FirstW(snap, ref entry)) { warnings.Add(Error("Module32FirstW")); return result; }
            do {
                result.Add(Obj("name",entry.Name,"path",entry.Path,"baseAddress",Hex(unchecked((ulong)entry.BaseAddress.ToInt64())),"size",entry.BaseSize));
                entry.Size=(uint)Marshal.SizeOf(typeof(ModuleEntry));
            } while (Module32NextW(snap, ref entry));
            if (Marshal.GetLastWin32Error()!=18) warnings.Add(Error("Module32NextW"));
        } finally { CloseHandle(snap); }
        return result;
    }
    static object Wow64Context(IntPtr process, uint tid, int stackBytes) {
        // WOW64_CONTEXT is 716 bytes. CONTROL|INTEGER = 0x10003.
        // Integer registers at 156..176, EBP 180, EIP 184, ESP 196.
        // Read at most 16 KB starting at ESP; no SetThreadContext/process writes.
        IntPtr thread=OpenThread(0x0008,false,tid), buffer=IntPtr.Zero;
        if (thread==IntPtr.Zero) return Obj("error",Error("OpenThread(CONTEXT)"));
        try {
            buffer=Marshal.AllocHGlobal(716); Marshal.Copy(new byte[716],0,buffer,716);
            Marshal.WriteInt32(buffer,0,0x10003);
            if (!Wow64GetThreadContext(thread,buffer)) return Obj("error",Error("Wow64GetThreadContext"));
            uint esp=U32(buffer,196);
            var answer=Obj("eip",Hex(U32(buffer,184)),"esp",Hex(esp),"ebp",Hex(U32(buffer,180)),
                "eax",Hex(U32(buffer,176)),"ebx",Hex(U32(buffer,164)),"ecx",Hex(U32(buffer,172)),
                "edx",Hex(U32(buffer,168)),"esi",Hex(U32(buffer,160)),"edi",Hex(U32(buffer,156)),
                "contextFlags","0x10003","stackAddress",Hex(esp),"stackRequestedBytes",stackBytes);
            byte[] bytes=new byte[stackBytes]; UIntPtr read;
            bool ok=ReadProcessMemory(process,new IntPtr((long)esp),bytes,new UIntPtr((uint)stackBytes),out read);
            int length=(int)Math.Min(read.ToUInt64(),(ulong)stackBytes);
            answer["stackCapturedBytes"]=length;
            answer["stackHex"]=BitConverter.ToString(bytes,0,length).Replace("-","");
            if (!ok) answer["error"]=Error("ReadProcessMemory(stack,"+stackBytes+")");
            return answer;
        } finally { if(buffer!=IntPtr.Zero)Marshal.FreeHGlobal(buffer); CloseHandle(thread); }
    }
    static void Capture(IntPtr process, IntPtr ev, bool wow64, string dir, int number, int stackBytes) {
        uint pid=U32(ev,4), tid=U32(ev,8), code=U32(ev,UNION), count=Math.Min(U32(ev,UNION+24),15U);
        ulong address=U64(ev,UNION+16);
        var parameters=new List<object>(); for(int i=0;i<count;i++)parameters.Add(Hex(U64(ev,UNION+32+i*8)));
        var warnings=new List<string>(); var modules=Modules(pid,warnings);
        object faultModule=null;
        foreach(Dictionary<string,object> module in modules) {
            ulong start=Convert.ToUInt64(((string)module["baseAddress"]).Substring(2),16);
            if(address>=start && address-start<Convert.ToUInt64(module["size"])) {
                var copy=new Dictionary<string,object>(module); copy["rva"]=Hex(address-start); faultModule=copy; break;
            }
        }
        string stem="capture-"+number.ToString("D3");
        var metadata=Obj("capturedAtUtc",DateTime.UtcNow.ToString("o"),"processId",pid,"threadId",tid,
            "code",Hex(code),"address",Hex(address),"firstChance",U32(ev,UNION+RECORD_SIZE)!=0,
            "parameters",parameters,"faultModule",faultModule,"modules",modules,"dumpFlags",Hex(DUMP_FLAGS),
            "dumpFile",stem+".dmp","exceptionStream",false,"warnings",warnings);
        if(count>=2) {
            ulong operation=U64(ev,UNION+32);
            metadata["accessOperation"]=operation==0 ? "read" : operation==1 ? "write" : operation==8 ? "execute" : Hex(operation);
            metadata["faultAddress"]=Hex(U64(ev,UNION+40));
        }
        if(wow64) metadata["wow64Context"]=Wow64Context(process,tid,stackBytes);
        // Publish the address/module evidence before attempting DbgHelp.
        Write(Path.Combine(dir,stem+".json"),metadata);
        try {
            using(var file=new FileStream(Path.Combine(dir,stem+".dmp"),FileMode.CreateNew,FileAccess.Write,FileShare.Read)) {
                // Null exception information is deliberate: avoid architecture-dependent
                // exception-pointer marshalling. Ordinary dump ThreadList has all contexts;
                // the sidecar supplies exact exception TID/address/parameters.
                bool ok=MiniDumpWriteDump(process,pid,file.SafeFileHandle.DangerousGetHandle(),DUMP_FLAGS,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero);
                metadata["dumpWritten"]=ok;
                if(!ok)metadata["dumpError"]=Error("MiniDumpWriteDump");
            }
        } catch(Exception ex) { metadata["dumpWritten"]=false; metadata["dumpError"]=ex.Message; }
        Write(Path.Combine(dir,stem+".json"),metadata);
    }
    static void CloseEventFile(IntPtr ev) {
        uint kind=U32(ev,0);
        // Process/thread event handles are owned by the debugging API, which closes
        // them on their exit event. Do not double-close them. Image/DLL file handles
        // are explicitly the debugger's responsibility (WaitForDebugEvent docs).
        if(kind==3 || kind==6) {
            IntPtr file=Marshal.ReadIntPtr(ev,UNION);
            if(file!=IntPtr.Zero && file!=new IntPtr(-1)) CloseHandle(file);
            Marshal.WriteIntPtr(ev,UNION,IntPtr.Zero);
        }
    }
    public static string Run(int requestedPid,string dir,int duration,int maxCaptures,int stackBytes) {
        if(IntPtr.Size!=8 || Marshal.SizeOf(typeof(ModuleEntry))!=1080)throw new InvalidOperationException("Unsupported native layout.");
        if(duration<1 || duration>120 || maxCaptures<1 || maxCaptures>10 || stackBytes<128 || stackBytes>16384)throw new ArgumentOutOfRangeException("Observation limits");
        Directory.CreateDirectory(dir);
        if(File.Exists(Path.Combine(dir,"ready.json")) || File.Exists(Path.Combine(dir,"summary.json")))throw new IOException("Choose a new output directory; existing captures are preserved.");
        uint pid=(uint)requestedPid; int captures=0,events=0; bool attached=false,pending=false,exited=false,ready=false,wow64=false;
        bool nativeBreakpoint=false,wowBreakpoint=false,detachOk=false;
        uint continuation=DBG_CONTINUE;
        IntPtr process=IntPtr.Zero,ev=Marshal.AllocHGlobal(EVENT_SIZE);
        var clock=Stopwatch.StartNew(); var warnings=new List<string>(); var counters=new Dictionary<string,object>();
        var summary=Obj("startedAtUtc",DateTime.UtcNow.ToString("o"),"requestedProcessId",requestedPid,"durationSeconds",duration,
            "maxCaptures",maxCaptures,"stackBytes",stackBytes,"dumpFlags",Hex(DUMP_FLAGS),"fullMemory",false,"outputDirectory",dir);
        cancelled=false; ConsoleCancelEventHandler cancel=OnCancel; Console.CancelKeyPress+=cancel;
        try {
            while(pid==0 && clock.Elapsed.TotalSeconds<duration && !cancelled && !File.Exists(Path.Combine(dir,"stop.request"))) {
                Process[] candidates=Process.GetProcessesByName("war3");
                try { if(candidates.Length>1)throw new InvalidOperationException("More than one war3 process; specify -ProcessId."); if(candidates.Length==1)pid=(uint)candidates[0].Id; }
                finally { foreach(Process candidate in candidates)candidate.Dispose(); }
                if(pid==0)Thread.Sleep(200);
            }
            if(pid==0) { summary["reason"]="No target before deadline or capture cancelled"; return Json(summary); }
            if(pid==(uint)Process.GetCurrentProcess().Id)throw new InvalidOperationException("Cannot attach this debugger to itself.");
            process=OpenProcess(0x0410,false,pid); // QUERY_INFORMATION | VM_READ, no write/terminate access.
            if(process==IntPtr.Zero)throw new Win32Exception(Marshal.GetLastWin32Error(),"OpenProcess");
            if(!IsWow64Process(process,out wow64))throw new Win32Exception(Marshal.GetLastWin32Error(),"IsWow64Process");
            if(!DebugActiveProcess(pid))throw new Win32Exception(Marshal.GetLastWin32Error(),"DebugActiveProcess");
            attached=true;
            if(!DebugSetProcessKillOnExit(false))throw new Win32Exception(Marshal.GetLastWin32Error(),"DebugSetProcessKillOnExit(false)");
            summary["killOnDebuggerExit"]=false;
            while(clock.Elapsed.TotalSeconds<duration && captures<maxCaptures && !cancelled && !File.Exists(Path.Combine(dir,"stop.request"))) {
                if(!WaitForDebugEvent(ev,100)) {
                    int error=Marshal.GetLastWin32Error();
                    if(error==121)continue; // ERROR_SEM_TIMEOUT
                    throw new Win32Exception(error,"WaitForDebugEvent");
                }
                pending=true;events++; uint kind=U32(ev,0); continuation=DBG_CONTINUE;
                bool initial=false;
                try {
                    if(kind==1) {
                        uint code=U32(ev,UNION); bool first=U32(ev,UNION+RECORD_SIZE)!=0;
                        continuation=DBG_EXCEPTION_NOT_HANDLED;
                        string key=Hex(code)+(first ? "/first" : "/second");
                        counters[key]=counters.ContainsKey(key) ? Convert.ToInt32(counters[key])+1 : 1;
                        if(first && code==BREAKPOINT && !nativeBreakpoint) { nativeBreakpoint=true;initial=true;continuation=DBG_CONTINUE; }
                        else if(first && wow64 && code==WX86_BREAKPOINT && !wowBreakpoint) { wowBreakpoint=true;initial=true;continuation=DBG_CONTINUE; }
                        else if(first && code==AV) {
                            captures++;
                            try { Capture(process,ev,wow64,dir,captures,stackBytes); }
                            catch(Exception ex) { warnings.Add("Capture "+captures+": "+ex.Message); }
                        }
                    } else if(kind==5)exited=true;
                } finally {
                    CloseEventFile(ev);
                    if(!ContinueDebugEvent(U32(ev,4),U32(ev,8),continuation))throw new Win32Exception(Marshal.GetLastWin32Error(),"ContinueDebugEvent");
                    pending=false;
                }
                if(initial && !ready) {
                    ready=true;
                    Write(Path.Combine(dir,"ready.json"),Obj("readyAtUtc",DateTime.UtcNow.ToString("o"),"processId",pid,"wow64",wow64,
                        "killOnDebuggerExit",false,"dumpFlags",Hex(DUMP_FLAGS),"fullMemory",false,"stopFile",Path.Combine(dir,"stop.request")));
                    Console.WriteLine("READY pid="+pid+" output="+dir);
                }
                if(exited)break;
            }
            summary["reason"]=exited ? "Target exited" : captures>=maxCaptures ? "Capture limit reached" : cancelled || File.Exists(Path.Combine(dir,"stop.request")) ? "Capture cancelled" : "Observation deadline reached";
        } catch(Exception ex) {
            summary["error"]=ex.ToString();
            var nativeError=ex as Win32Exception;
            if(nativeError!=null)summary["win32Error"]=nativeError.NativeErrorCode;
        }
        finally {
            // A failure while recording must never leave the target stopped at an event.
            if(pending) {
                CloseEventFile(ev);
                if(!ContinueDebugEvent(U32(ev,4),U32(ev,8),continuation))warnings.Add(Error("Finally ContinueDebugEvent"));
            }
            if(attached) {
                if(exited)detachOk=true;
                else { detachOk=DebugActiveProcessStop(pid); if(!detachOk)warnings.Add(Error("DebugActiveProcessStop")); }
            }
            if(process!=IntPtr.Zero)CloseHandle(process);
            Marshal.FreeHGlobal(ev); Console.CancelKeyPress-=cancel;
            summary["processId"]=pid; summary["wow64"]=wow64;summary["ready"]=ready;summary["events"]=events;summary["captures"]=captures;
            summary["attached"]=attached;summary["detached"]=detachOk;summary["targetExited"]=exited;summary["exceptionCounts"]=counters;
            summary["warnings"]=warnings;summary["finishedAtUtc"]=DateTime.UtcNow.ToString("o");
            summary["elapsedSeconds"]=Math.Round(clock.Elapsed.TotalSeconds,3);
            Write(Path.Combine(dir,"summary.json"),summary);
        }
        return Json(summary);
    }
}
}
'@
}
$captureResult = [Xiaotou.NativeCrashCapture]::Run($ProcessId, $OutputDirectory, $DurationSeconds, $MaxCaptures, $StackBytes)
# The finally-written file is authoritative, including cancellation before attachment.
$captureSummary = Get-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Write-Output ($captureSummary | ConvertTo-Json -Depth 5 -Compress)
if ($captureSummary.error) { throw "Native capture failed; see $OutputDirectory\summary.json. $($captureSummary.error)" }
if ($captureSummary.attached -and -not $captureSummary.detached) { throw "Debugger did not confirm detachment; inspect $OutputDirectory\summary.json." }
