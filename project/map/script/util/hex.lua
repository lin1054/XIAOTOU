
local type = type
local setmetatable = setmetatable
local load = load
local assert = assert
local error = error
local stringSub = string.sub
local stringMatch = string.match
local stringFind = string.find
local stringUnpack = string.unpack
local m = {}
local mt = {}
mt.__index = mt
local splitDefine = function(def, i)
  local k, fmt = stringMatch(def, "^(.-)%:(.+)$")
  local index
  local a, b = stringFind(fmt, "%[.-%]")
  if a then
    index = stringSub(fmt, a + 1, b - 1)
    fmt = stringSub(fmt, 1, a - 1)
  end
  if k == nil or #k == 0 then
    k = i
  end
  return k, fmt, index
end
local execute = function(self, code, index)
  local cache = self._cache[code]
  if cache then
    cache.mt.__index = index
  else
    cache = {}
    cache.mt = {__index = index}
    cache.func = assert(load("return " .. code, code, "t", setmetatable({}, cache.mt)))
    self._cache[code] = cache
  end
  local res = cache.func()
  return res
end

function mt:decode(hex)
  local define = self._define
  local idx = 1
  local root = {
    _BufferSize = #hex
  }
  setmetatable(root, {
    __index = _G
  })
  local buildExp, buildChunk, buildCase
  local curSize = {}
  
  function buildExp(ct, exp, i, stack)
    local k, fmt, index = splitDefine(exp, i)
    local fmtDef = define[fmt]
    fmt = define[fmt] or fmt
    if fmtDef then
      if index then
        local cal = stringMatch(index, "^%??(.*)")
        if cal then
          cal = execute(self, cal, ct)
        else
          error("格式错误:" .. index)
        end
        ct[k] = setmetatable({}, ct)
        ct[k].__index = ct[k]
        if stringSub(index, 1, 1) == "?" then
          curSize[stack] = cal
          local idx2 = 1
          while 0 < curSize[stack] do
            ct[k][idx2] = setmetatable({}, ct[k])
            buildChunk(ct[k][idx2], fmtDef, stack)
            idx2 = idx2 + 1
          end
          curSize[stack] = nil
        elseif type(fmtDef) == "table" then
          for x = 1, cal do
            ct[k][x] = setmetatable({}, ct[k])
            buildChunk(ct[k][x], fmtDef, stack)
          end
        else
          for x = 1, cal do
            buildExp(ct[k], fmtDef, x, ct)
          end
        end
        ct[k].__index = nil
      else
        ct[k] = setmetatable({}, ct)
        buildChunk(ct[k], fmtDef, stack)
      end
    else
      local curidx = idx
      ct[k], idx = stringUnpack(fmt, hex, idx)
      local size = idx - curidx
      for key, value in next, curSize, nil do
        curSize[key] = value - size
      end
    end
  end
  
  function buildCase(ct, case, i, stack)
    local caseResult = execute(self, case.case, ct)
    if caseResult then
      buildExp(ct, case.exp, i, stack)
    elseif case.other then
      buildExp(ct, case.other, i, stack)
    end
  end
  
  function buildChunk(ct, cdef, stack)
    ct.__index = ct
    if type(cdef) == "string" then
      buildExp(ct, cdef, 1, stack + 1)
    else
      for i = 1, #cdef do
        local child = cdef[i]
        if type(child) == "string" then
          buildExp(ct, child, i, stack + 1)
        elseif child.type == "case" then
          buildCase(ct, child, i, stack + 1)
        end
      end
    end
    ct[""] = nil
    ct.__index = nil
  end
  
  buildChunk(root, define, 0)
  root._BufferSize = nil
  return root
end

function mt:encode(data)
  local define = self._define
  local buf = {}
  local buildChunk, buildExp, buildCase
  local map = {}
  
  function buildExp(ct, exp, i, stack)
    local k, fmt, index = splitDefine(exp, i)
    local fmtDef = define[fmt]
    if fmtDef then
      if index then
        local l = #ct[k]
        for x = 1, l do
          buildChunk(ct[k][x], fmtDef, stack)
        end
      else
        buildChunk(ct[k], fmtDef, stack)
      end
    elseif type(ct) ~= "table" then
      buf[#buf + 1] = fmt:pack(ct)
    else
      local v = ct[k]
      if v then
        buf[#buf + 1] = fmt:pack(v)
      elseif fmt == "z" then
        buf[#buf + 1] = "\000"
      else
        local size = fmt:packsize()
        buf[#buf + 1] = ("\000"):rep(size)
      end
    end
  end
  
  function buildCase(ct, case, i, stack)
    local caseResult = execute(self, case.case, ct)
    if caseResult then
      buildExp(ct, case.exp, i, stack)
    elseif case.other then
      buildExp(ct, case.other, i, stack)
    end
  end
  
  function buildChunk(ct, cdef, stack)
    map[stack] = ct
    for i = 1, #cdef do
      if type(cdef) == "string" then
        buildExp(ct, cdef, i, stack + 1)
        break
      elseif type(cdef[i]) == "string" then
        buildExp(ct, cdef[i], i, stack + 1)
      elseif cdef[i].type == "case" then
        buildCase(ct, cdef[i], i, stack + 1)
      end
    end
  end
  
  local function init_obj(obj)
    for key, value in pairs(obj) do
      if type(value) == "table" then
        setmetatable(value, {__index = obj})
        init_obj(value)
      end
    end
  end
  
  init_obj(data)
  buildChunk(data, define, 0)
  return table.concat(buf)
end

function m.case(case, exp, other)
  return {
    type = "case",
    case = case,
    exp = exp,
    other = other
  }
end

function m.define(t)
  return setmetatable({
    _define = t,
    _encode = nil,
    _decode = nil,
    _cache = {}
  }, mt)
end

return m
