
local ffi = require("ffi")
ffi.cdef([[
	int MessageBoxW(unsigned int hWnd, const wchar_t* lpText, const wchar_t* lpCaption, unsigned int uType);

]])
local MB_ICONQUESTION = 32
local MB_OK = 0
local MB_YESNO = 4
local IDYES = 6
local MF_STRING = 0
local MF_POPUP = 16
local WM_COMMAND = 273
local WM_SETTEXT = 12
local messagebox = function(text, caption, type)
  local wtext = Plugins.unicode.u2w_native(text)
  local wcaption = Plugins.unicode.u2w_native(caption)
  return ffi.C.MessageBoxW(0, wtext, wcaption, type)
end
return function(Plugins)
  function Plugins.msgbox(text, title)
    title = title or "提示"
    
    messagebox(text, title, MB_ICONQUESTION | MB_OK)
  end
  
  return true
end
