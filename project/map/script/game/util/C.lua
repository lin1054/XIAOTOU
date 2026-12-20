
local ffi = require("ffi")
ffi.cdef([[
    int system(const char *command);
    void SetConsoleOutputCP(int num);
    char * GetCommandLineA();
    //struct PROCESS_MEMORY_COUNTERS {
    //    unsigned int cb;
    //    unsigned int PageFaultCount;
    //    unsigned long PeakWorkingSetSize;
    //    unsigned long WorkingSetSize;
    //    unsigned long QuotaPeakPagedPoolUsage;
    //    unsigned long QuotaPagedPoolUsage;
    //    unsigned long QuotaPeakNonPagedPoolUsage;
    //    unsigned long QuotaNonPagedPoolUsage;
    //    unsigned long PagefileUsage;
    //    unsigned long PeakPagefileUsage; 
    //};
    //int GetProcessMemoryInfo(int hProcess, struct PROCESS_MEMORY_COUNTERS* pmc, unsigned int cb);
    //int GetCurrentProcess();
    int GetModuleHandleA(const char *lpModuleName);
    int IsZoomed(int hWnd);
    int IsIconic(int hWnd);


    typedef long LONG;
    typedef struct { LONG left; LONG top; LONG right; LONG bottom; } RECT;
    typedef void* HWND;
    typedef int INT;
    typedef unsigned UINT;
    typedef bool BOOL;
    BOOL ShowWindow(HWND hWnd, INT nCmdShow);

    BOOL GetWindowRect(HWND hWnd, RECT *lpRect);
    int GetSystemMetrics(int nIndex);
    BOOL SetWindowPos(HWND hWnd, HWND hWndInsertAfter, int X, int Y, int cx, int cy, UINT uFlags);

    typedef struct {
        int left;
        int top;
        int right;
        int bottom;
    } WORKRECT;
    
    int SystemParametersInfoA(uint32_t uiAction, uint32_t uiParam, void *pvParam, uint32_t fWinIni);
    
]])
local msvcrt = ffi.load("msvcrt.dll")
local user32 = ffi.load("user32")

function OpenUrl(url)
  xpcall(function()
    msvcrt.system("start \"\" \"" .. url .. "\"")
  end, error_handle)
end

function Shell(cmd)
  xpcall(function()
    msvcrt.system(cmd)
  end, error_handle)
end

function setClipboard(str)
  game.player.self:sendMsg("已复制:" .. str)
  if japi.set_copy_str then
    japi.set_copy_str(str)
    return
  end
  storm.save("clipboard.txt", str)
  Shell(("clip < %s"):format("clipboard.txt"))
  Shell(("del %s"):format("clipboard.txt"))
end

function get_war3_commandline()
  local cl
  pcall(function()
    cl = ffi.string(ffi.C.GetCommandLineA())
  end)
  return cl or ""
end

local war3_hwnd = 0

function is_load_dll(name)
  local f, dll_base = pcall(ffi.C.GetModuleHandleA, name)
  return f and dll_base and dll_base ~= 0
end

function isWindowZoomed()
  if war3_hwnd == 0 then
    local _, game_base = xpcall(ffi.C.GetModuleHandleA, error_handle, "Game.dll")
    if game_base then
      _, war3_hwnd = xpcall(ffi.cast, error_handle, "int *", game_base + 12429772)
      if war3_hwnd then
        war3_hwnd = war3_hwnd[0]
      else
        war3_hwnd = 0
      end
    end
  end
  if war3_hwnd == 0 then
    return nil
  end
  return ffi.C.IsZoomed(war3_hwnd) ~= 0
end

function isWindowIconic()
  if war3_hwnd == 0 then
    local _, game_base = xpcall(ffi.C.GetModuleHandleA, error_handle, "Game.dll")
    if game_base then
      _, war3_hwnd = xpcall(ffi.cast, error_handle, "int *", game_base + 12429772)
      if war3_hwnd then
        war3_hwnd = war3_hwnd[0]
      else
        war3_hwnd = 0
      end
    end
  end
  if war3_hwnd == 0 then
    return nil
  end
  return ffi.C.IsIconic(war3_hwnd) ~= 0
end

local SM_CXSCREEN = 0
local SM_CYSCREEN = 1
local SWP_NOSIZE = 1
local SWP_NOZORDER = 4

function getScreenSize()
  local screenWidth = user32.GetSystemMetrics(SM_CXSCREEN)
  local screenHeight = user32.GetSystemMetrics(SM_CYSCREEN)
  return screenWidth, screenHeight
end

local SPI_GETWORKAREA = 48

function calculateWindowPosition(w, h)
  local workArea = ffi.new("WORKRECT[1]")
  ffi.C.SystemParametersInfoA(SPI_GETWORKAREA, 0, workArea, 0)
  local screenWidth = workArea[0].right - workArea[0].left
  local screenHeight = workArea[0].bottom - workArea[0].top
  local aspectRatio = w / h
  if w > screenWidth or h > screenHeight then
    if aspectRatio < screenWidth / screenHeight then
      h = screenHeight
      w = h * aspectRatio
    else
      w = screenWidth
      h = w / aspectRatio
    end
  end
  local x = workArea[0].left + (screenWidth - w) / 2
  local y = workArea[0].top + (screenHeight - h) / 2
  return x, y, w, h
end

local SW_MAXIMIZE = 3

function maximizeWindow()
  if war3_hwnd == 0 then
    local _, game_base = xpcall(ffi.C.GetModuleHandleA, error_handle, "Game.dll")
    if game_base then
      _, war3_hwnd = xpcall(ffi.cast, error_handle, "int *", game_base + 12429772)
      if war3_hwnd then
        war3_hwnd = war3_hwnd[0]
      else
        war3_hwnd = 0
      end
    end
  end
  if war3_hwnd == 0 then
    return nil
  end
  ffi.C.ShowWindow(war3_hwnd, SW_MAXIMIZE)
end

local SW_RESTORE = 9

function unmaximizeWindow()
  if war3_hwnd == 0 then
    local _, game_base = xpcall(ffi.C.GetModuleHandleA, error_handle, "Game.dll")
    if game_base then
      _, war3_hwnd = xpcall(ffi.cast, error_handle, "int *", game_base + 12429772)
      if war3_hwnd then
        war3_hwnd = war3_hwnd[0]
      else
        war3_hwnd = 0
      end
    end
  end
  if war3_hwnd == 0 then
    return nil
  end
  ffi.C.ShowWindow(war3_hwnd, SW_RESTORE)
end

ffi.C.SetConsoleOutputCP(65001)
