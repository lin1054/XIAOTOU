
local ffi = require("ffi")
ffi.cdef([[
    int MultiByteToWideChar(unsigned int CodePage, unsigned long dwFlags, const char* lpMultiByteStr, int cbMultiByte, wchar_t* lpWideCharStr, int cchWideChar);
    int WideCharToMultiByte(unsigned int CodePage, unsigned long dwFlags, const wchar_t* lpWideCharStr, int cchWideChar, char* lpMultiByteStr, int cchMultiByte, const char* lpDefaultChar, int* pfUsedDefaultChar);
]])
local CP_UTF8 = 65001
local CP_ACP = 0
local u2w = function(input)
  local wlen = ffi.C.MultiByteToWideChar(CP_UTF8, 0, input, #input, nil, 0)
  local wstr = ffi.new("wchar_t[?]", wlen + 1)
  ffi.C.MultiByteToWideChar(CP_UTF8, 0, input, #input, wstr, wlen)
  return wstr, wlen
end
local a2w = function(input)
  local wlen = ffi.C.MultiByteToWideChar(CP_ACP, 0, input, #input, nil, 0)
  local wstr = ffi.new("wchar_t[?]", wlen + 1)
  ffi.C.MultiByteToWideChar(CP_ACP, 0, input, #input, wstr, wlen)
  return wstr, wlen
end
local w2u = function(wstr, wlen)
  local len = ffi.C.WideCharToMultiByte(CP_UTF8, 0, wstr, wlen, nil, 0, nil, nil)
  local str = ffi.new("char[?]", len + 1)
  ffi.C.WideCharToMultiByte(CP_UTF8, 0, wstr, wlen, str, len, nil, nil)
  return ffi.string(str)
end
local w2a = function(wstr, wlen)
  local len = ffi.C.WideCharToMultiByte(CP_ACP, 0, wstr, wlen, nil, 0, nil, nil)
  local str = ffi.new("char[?]", len)
  ffi.C.WideCharToMultiByte(CP_ACP, 0, wstr, wlen, str, len, nil, nil)
  return ffi.string(str)
end
return function(l)
  l.unicode = {
    u2w = function(input)
      return ffi.string((u2w(input)))
    end,
    u2w_native = function(input)
      return u2w(input)
    end,
    a2w = function(input)
      return ffi.string((a2w(input)))
    end,
    w2u = w2u,
    w2a = w2a,
    u2a = function(input)
      return w2a(u2w(input))
    end,
    a2u = function(input)
      return w2u(a2w(input))
    end
  }
  return true
end
