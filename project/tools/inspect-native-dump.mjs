// Offline, bounded minidump inspection. No process access, symbols, or network.
// node tools/inspect-native-dump.mjs .vscode/logs/capture-001.dump --metadata .vscode/logs/capture-001.json [--output .vscode/logs/inspection.json]
// SDK layouts (MINIDUMP uses 4-byte packing; ULONG64 fields remain 8 bytes):
// https://learn.microsoft.com/windows/win32/api/minidumpapiset/ns-minidumpapiset-minidump_module
// https://learn.microsoft.com/windows/win32/api/minidumpapiset/ns-minidumpapiset-minidump_thread
// https://learn.microsoft.com/windows/win32/api/minidumpapiset/ns-minidumpapiset-minidump_exception_stream
// https://learn.microsoft.com/windows/win32/api/winnt/ns-winnt-wow64_context
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptPath = fileURLToPath(import.meta.url);
const project = fs.realpathSync(path.resolve(path.dirname(scriptPath), '..'));
const hex = value => `0x${BigInt(value).toString(16).toUpperCase()}`;
const fail = message => { throw new Error(message); };
const maxU64 = (1n << 64n) - 1n;
function integer(value, label, maximum = maxU64) {
  if (typeof value === 'number' && (!Number.isSafeInteger(value) || value < 0)) fail(`${label}: expected a nonnegative safe integer`);
  if (typeof value === 'string' && !/^(?:0x[0-9a-f]+|[0-9]+)$/i.test(value)) fail(`${label}: expected decimal or 0x hexadecimal`);
  if (!['string', 'number', 'bigint'].includes(typeof value)) fail(`${label}: missing or invalid integer`);
  const result = BigInt(value);
  if (result < 0n || result > maximum) fail(`${label}: integer out of range`);
  return result;
}
const field = (object, ...names) => names.map(name => object?.[name]).find(value => value !== undefined && value !== null);

export function inspectMinidump(buffer, metadata = null) {
  if (!Buffer.isBuffer(buffer)) fail('Dump input must be a Buffer');
  const warnings = [];
  function bounds(offset, size, label) {
    if (!Number.isSafeInteger(offset) || !Number.isSafeInteger(size) || offset < 0 || size < 0 || offset > buffer.length || size > buffer.length - offset) {
      fail(`${label}: file range ${offset}+${size} exceeds ${buffer.length} captured bytes`);
    }
    return offset;
  }
  const u16 = offset => buffer.readUInt16LE(bounds(offset, 2, 'uint16'));
  const u32 = offset => buffer.readUInt32LE(bounds(offset, 4, 'uint32'));
  const u64 = offset => buffer.readBigUInt64LE(bounds(offset, 8, 'uint64'));
  function location(offset, label) {
    const size = u32(offset), rva = u32(offset + 4);
    if (size) bounds(rva, size, label);
    return { size, rva };
  }
  function array(stream, stride, label, header = 4) {
    if (stream.size < header) fail(`${label}: truncated list header`);
    const count = u32(stream.rva);
    if (count > 65536 || count > Math.floor((stream.size - header) / stride)) fail(`${label}: invalid count ${count} for ${stream.size} bytes`);
    return Array.from({ length: count }, (_, index) => stream.rva + header + index * stride);
  }
  function dumpString(rva) {
    const length = u32(rva);
    if (length % 2 || length > 65536) fail(`MINIDUMP_STRING at ${rva}: invalid UTF-16 byte length ${length}`);
    bounds(rva + 4, length, 'MINIDUMP_STRING');
    return buffer.toString('utf16le', rva + 4, rva + 4 + length).replace(/\0+$/, '');
  }
  bounds(0, 32, 'MINIDUMP_HEADER');
  if (u32(0) !== 0x504d444d) fail('Not a little-endian MINIDUMP: expected MDMP signature');
  if ((u32(4) & 0xffff) !== 0xa793) fail(`Unsupported MINIDUMP version ${hex(u32(4))}`);
  const streamCount = u32(8), directoryRva = u32(12);
  if (streamCount > 4096) fail(`Too many minidump streams: ${streamCount}`);
  bounds(directoryRva, streamCount * 12, 'MINIDUMP_DIRECTORY');
  const directories = [], streams = new Map();
  for (let index = 0; index < streamCount; index++) {
    const offset = directoryRva + index * 12;
    const type = u32(offset), entry = { type, ...location(offset + 4, `stream ${type}`) };
    directories.push(entry);
    if ([3, 4, 5, 6, 7, 9].includes(type) && streams.has(type)) fail(`Ambiguous duplicate standard stream ${type}`);
    streams.set(type, entry);
  }
  function required(type, name) { return streams.get(type) || fail(`Missing ${name} (${type})`); }

  const systemStream = required(7, 'SystemInfoStream');
  if (systemStream.size < 56) fail('SystemInfoStream: expected at least 56 bytes');
  const systemOffset = systemStream.rva, architecture = u16(systemOffset);
  const system = {
    architecture, architectureName: ({ 0: 'I386', 9: 'AMD64', 10: 'IA32_ON_WIN64', 12: 'ARM64' })[architecture] || 'unsupported',
    processorLevel: u16(systemOffset + 2), processorRevision: u16(systemOffset + 4), processors: buffer[systemOffset + 6],
    os: { major: u32(systemOffset + 8), minor: u32(systemOffset + 12), build: u32(systemOffset + 16), platformId: u32(systemOffset + 20) },
  };
  const moduleData = array(required(4, 'ModuleListStream'), 108, 'ModuleListStream').map(offset => {
    const base = u64(offset), size = u32(offset + 8), name = dumpString(u32(offset + 20));
    if (base + BigInt(size) > maxU64) fail('Module address range overflows uint64');
    location(offset + 76, 'module CvRecord'); location(offset + 84, 'module MiscRecord');
    return { base, size, path: name, name: path.win32.basename(name), checksum: u32(offset + 12), timestamp: u32(offset + 16) };
  });
  function mapped(address) {
    const match = moduleData.find(module => address >= module.base && address - module.base < BigInt(module.size));
    return { address: hex(address), module: match?.name || null, modulePath: match?.path || null,
      moduleBase: match ? hex(match.base) : null, rva: match ? hex(address - match.base) : null };
  }
  function memoryDescriptor(offset, source) {
    const start = u64(offset), captured = location(offset + 8, source);
    if (start + BigInt(captured.size) > maxU64) fail(`${source}: virtual address range overflows uint64`);
    return { start, ...captured, source };
  }
  const threadData = array(required(3, 'ThreadListStream'), 48, 'ThreadListStream').map(offset => ({
    id: u32(offset), suspendCount: u32(offset + 4), priorityClass: u32(offset + 8), priority: u32(offset + 12), teb: u64(offset + 16),
    stack: memoryDescriptor(offset + 24, `thread ${u32(offset)} Stack`), context: location(offset + 40, `thread ${u32(offset)} Context`),
  }));
  if (new Set(threadData.map(thread => thread.id)).size !== threadData.length) fail('ThreadListStream: duplicate thread identifiers');
  const memory = [];
  if (streams.has(5)) {
    for (const offset of array(streams.get(5), 16, 'MemoryListStream')) memory.push(memoryDescriptor(offset, 'MemoryListStream'));
  }
  if (streams.has(9)) {
    const stream = streams.get(9);
    if (stream.size < 16) fail('Memory64ListStream: truncated header');
    const count = u64(stream.rva);
    if (count > 65536n || count > BigInt(Math.floor((stream.size - 16) / 16))) fail('Memory64ListStream: invalid range count');
    let rva = u64(stream.rva + 8);
    for (let index = 0; index < Number(count); index++) {
      const offset = stream.rva + 16 + index * 16, start = u64(offset), size = u64(offset + 8);
      if (start + size > maxU64 || rva > BigInt(buffer.length) || size > BigInt(buffer.length) - rva) fail('Memory64ListStream: captured memory exceeds file or address range');
      memory.push({ start, size: Number(size), rva: Number(rva), source: 'Memory64ListStream' }); rva += size;
    }
  }

  let exception, exceptionContext;
  if (streams.has(6)) {
    const stream = streams.get(6);
    if (stream.size < 168) fail('ExceptionStream: expected 168 bytes');
    const offset = stream.rva, count = u32(offset + 32);
    if (count > 15) fail(`ExceptionStream: invalid parameter count ${count}`);
    exception = { source: 'ExceptionStream', threadId: u32(offset), code: hex(u32(offset + 8)), flags: hex(u32(offset + 12)),
      instruction: mapped(u64(offset + 24)), parameters: Array.from({ length: count }, (_, index) => hex(u64(offset + 40 + index * 8))) };
    exceptionContext = location(offset + 160, 'exception ThreadContext');
  } else {
    const value = metadata?.exception || metadata;
    const threadId = field(value, 'threadId', 'ThreadId'), address = field(value, 'address', 'Address', 'ExceptionAddress');
    if (threadId === undefined || address === undefined) fail('ExceptionStream is absent: --metadata must provide threadId and address');
    const code = field(value, 'code', 'Code', 'ExceptionCode');
    exception = { source: 'external metadata', threadId: Number(integer(threadId, 'metadata threadId', 0xffffffffn)),
      code: code === undefined ? null : hex(integer(code, 'metadata code', 0xffffffffn)),
      instruction: mapped(integer(address, 'metadata address')), parameters: [] };
    const parameters = field(value, 'parameters', 'Parameters');
    if (parameters !== undefined) {
      if (!Array.isArray(parameters) || parameters.length > 15) fail('metadata parameters must be an array of at most 15 integers');
      exception.parameters = parameters.map(value => hex(integer(value, 'metadata exception parameter')));
    }
    warnings.push('Dump has no ExceptionStream. External exception identity and ordinary thread context may have different capture times.');
  }
  if (exception.code === '0xC0000005' && exception.parameters.length >= 2) {
    exception.accessOperation = ({ '0x0': 'read', '0x1': 'write', '0x8': 'execute' })[exception.parameters[0]] || 'unknown';
    exception.faultAddress = exception.parameters[1];
  }
  const faultThread = threadData.find(thread => thread.id === exception.threadId);
  if (!faultThread) fail(`Fault thread ${exception.threadId} is not present in ThreadListStream`);

  // I386 and WOW64_CONTEXT: FLOATING_SAVE_AREA ends at 140, EBP/EIP/ESP
  // reside at 180/184/196. AMD64_CONTEXT has ContextFlags at 48 instead.
  function decodeContext(location, source) {
    if (!location.size) return { source, decoded: false, reason: 'No captured context bytes' };
    const flags = location.size >= 4 ? u32(location.rva) : 0;
    if ((flags & 0x00ff0000) !== 0x00010000 && location.size >= 52 && (u32(location.rva + 48) & 0x00ff0000) === 0x00100000) {
      return { source, decoded: false, reason: 'AMD64_CONTEXT is not an I386/WOW64_CONTEXT; provide captured wow64Context metadata', size: location.size };
    }
    if (location.size < 204 || (flags & 0x00ff0000) !== 0x00010000 || !(flags & 1)) {
      return { source, decoded: false, reason: 'Missing or unsupported I386/WOW64 control context', flags: hex(flags), size: location.size };
    }
    const registers = {};
    for (const [name, offset] of [['ebp', 180], ['eip', 184], ['eflags', 192], ['esp', 196], ['cs', 188], ['ss', 200]]) registers[name] = hex(u32(location.rva + offset));
    if (flags & 2) for (const [name, offset] of [['edi', 156], ['esi', 160], ['ebx', 164], ['edx', 168], ['ecx', 172], ['eax', 176]]) registers[name] = hex(u32(location.rva + offset));
    return { source, decoded: true, architecture: 'I386/WOW64', flags: hex(flags), size: location.size, registers };
  }
  const dumpContext = decodeContext(exceptionContext?.size ? exceptionContext : faultThread.context, exceptionContext?.size ? 'ExceptionStream.ThreadContext' : 'ThreadList.ThreadContext');
  let context = dumpContext;
  const wow = metadata?.wow64Context;
  if (exception.source === 'external metadata' && wow && !wow.error) {
    const registers = {};
    for (const name of ['eip', 'esp', 'ebp']) registers[name] = hex(integer(field(wow, name, name.toUpperCase()), `metadata wow64Context.${name}`, 0xffffffffn));
    context = { source: 'external metadata wow64Context', decoded: true, architecture: 'I386/WOW64', registers };
  } else if (wow?.error) warnings.push(`Captured WOW64 context unavailable: ${String(wow.error)}`);
  if (!context.decoded) warnings.push(context.reason);
  const stackCandidates = [faultThread.stack, ...memory];
  if (context.source === 'external metadata wow64Context' && wow.stackHex !== undefined) {
    if (typeof wow.stackHex !== 'string' || !/^(?:[0-9a-f]{2})*$/i.test(wow.stackHex) || wow.stackHex.length > 524288) fail('metadata wow64Context.stackHex: expected at most 256 KiB of hex bytes');
    const captured = Buffer.from(wow.stackHex, 'hex'), start = integer(wow.stackAddress, 'metadata stackAddress', 0xffffffffn);
    if (start + BigInt(captured.length) > 0x100000000n) fail('metadata WOW64 stack range overflows uint32');
    stackCandidates.unshift({ start, size: captured.length, bytes: captured, source: 'external metadata captured WOW64 stack' });
  }
  const frameChain = { method: 'bounded EBP links only; no stack scanning or symbol/unwind validation', maxFrames: 32, frames: [], stopReason: null };
  if (context.decoded) {
    const eip = integer(context.registers.eip, 'EIP'), esp = integer(context.registers.esp, 'ESP');
    context.instruction = mapped(eip);
    if (context.registers.eip !== exception.instruction.address) warnings.push('Captured EIP differs from the exception instruction address. Do not treat them as the same execution point.');
    const region = stackCandidates.find(range => esp >= range.start && esp - range.start < BigInt(range.size));
    if (!region) frameChain.stopReason = 'ESP is outside captured stack memory; no frame-pointer reads attempted';
    else {
      frameChain.stack = { source: region.source, start: hex(region.start), size: region.size };
      let frame = integer(context.registers.ebp, 'EBP');
      const visited = new Set();
      for (let depth = 0; depth < 32; depth++) {
        if (!frame) { frameChain.stopReason = 'Null frame pointer'; break; }
        if (frame % 4n || frame < esp || frame < region.start || frame - region.start + 8n > BigInt(region.size)) { frameChain.stopReason = 'Frame pointer is unaligned or outside this captured stack range'; break; }
        if (visited.has(frame.toString())) { frameChain.stopReason = 'Cyclic frame pointer'; break; }
        visited.add(frame.toString());
        const offset = Number(frame - region.start);
        const next = BigInt(region.bytes ? region.bytes.readUInt32LE(offset) : u32(region.rva + offset));
        const address = BigInt(region.bytes ? region.bytes.readUInt32LE(offset + 4) : u32(region.rva + offset + 4));
        if (!address) { frameChain.stopReason = 'Null linked return address'; break; }
        const returnAddress = mapped(address);
        frameChain.frames.push({ index: depth, framePointer: hex(frame), nextFramePointer: hex(next), returnAddress });
        if (!returnAddress.module) { frameChain.stopReason = 'Linked return address is outside recorded modules; chain not trusted further'; break; }
        if (next && next <= frame) { frameChain.stopReason = 'Non-increasing or cyclic frame pointer'; break; }
        frame = next;
      }
      frameChain.stopReason ||= 'Frame limit reached (32)';
    }
  } else frameChain.stopReason = 'No supported captured I386/WOW64 context';
  warnings.push('EBP links are raw captured values, not an authoritative call stack. Frame-pointer omission, stale data or corruption can truncate or invalidate them.');
  return {
    format: 'MINIDUMP', status: context.decoded ? 'parsed' : 'partial', version: hex(u32(4)), flags: hex(u64(24)),
    timestamp: new Date(u32(20) * 1000).toISOString(), streams: directories, system, exception,
    faultThread: { threadId: faultThread.id, teb: hex(faultThread.teb), stack: { start: hex(faultThread.stack.start), size: faultThread.stack.size }, context, dumpContext, frameChain },
    modules: moduleData.map(module => ({ name: module.name, path: module.path, baseAddress: hex(module.base), size: module.size, checksum: hex(module.checksum), timestamp: module.timestamp })),
    threads: threadData.map(thread => ({ threadId: thread.id, suspendCount: thread.suspendCount, priorityClass: thread.priorityClass, priority: thread.priority, teb: hex(thread.teb), stackStart: hex(thread.stack.start), stackSize: thread.stack.size, contextSize: thread.context.size })), warnings,
  };
}

function insideProject(candidate) {
  const relative = path.relative(project, candidate);
  return relative !== '' && !relative.startsWith(`..${path.sep}`) && relative !== '..' && !path.isAbsolute(relative);
}
function inputPath(value, extensions, label) {
  if (!value) fail(`Provide an explicit ${label} path`);
  const real = fs.realpathSync(path.resolve(value));
  if (!insideProject(real) || !extensions.includes(path.extname(real).toLowerCase()) || !fs.statSync(real).isFile()) fail(`${label} must be a regular ${extensions.join('/')} file inside ${project}`);
  return real;
}
function main() {
  try {
    const args = process.argv.slice(2);
    if (args.length === 1 && args[0] === '--help') {
      process.stdout.write('Usage: node tools/inspect-native-dump.mjs <project-local .dump/.dmp> [--metadata <project-local .json>] [--output <project-local .json>]\n'); return;
    }
    const dump = inputPath(args.shift(), ['.dump', '.dmp'], 'minidump');
    let metadataFile, output;
    while (args.length) {
      const flag = args.shift(), value = args.shift();
      if (!value) fail(`Missing value for ${flag}`);
      if (flag === '--metadata' && !metadataFile) metadataFile = inputPath(value, ['.json'], 'metadata');
      else if (flag === '--output' && !output) {
        output = path.resolve(value);
        const checked = fs.existsSync(output) ? fs.realpathSync(output) : path.join(fs.realpathSync(path.dirname(output)), path.basename(output));
        if (!insideProject(checked) || path.extname(checked).toLowerCase() !== '.json') fail('Output must be a .json file inside the project with an existing parent directory');
        output = checked;
      } else fail(`Unknown or duplicate argument: ${flag}`);
    }
    if ([metadataFile, dump].some(input => input && output && path.resolve(input).toLowerCase() === path.resolve(output).toLowerCase())) fail('Output cannot overwrite either input');
    if (metadataFile && fs.statSync(metadataFile).size > 1048576) fail('Metadata exceeds 1 MiB');
    const metadata = metadataFile ? JSON.parse(fs.readFileSync(metadataFile, 'utf8').replace(/^\uFEFF/, '')) : null;
    if (metadata !== null && (typeof metadata !== 'object' || Array.isArray(metadata))) fail('Metadata must contain a JSON object');
    const result = { dump, metadataFile: metadataFile || null, ...inspectMinidump(fs.readFileSync(dump), metadata) };
    const json = `${JSON.stringify(result, null, 2)}\n`;
    if (output) fs.writeFileSync(output, json, 'utf8');
    process.stdout.write(json);
  } catch (error) {
    process.stdout.write(`${JSON.stringify({ status: 'error', error: error.message })}\n`);
    process.exitCode = 1;
  }
}
if (process.argv[1] && path.resolve(process.argv[1]).toLowerCase() === scriptPath.toLowerCase()) main();
