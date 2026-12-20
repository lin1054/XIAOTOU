
local mt = table

function table.indexOf(t, v)
  for k, value in ipairs(t) do
    if v == value then
      return k
    end
  end
  return -1
end
function table.get_len(tb,max)
  local c = 0
  for i = 1, max, 1 do
      local a = tb[i]
      if a then
          c=c+1
      end
  end
  return c
end
function table.random(self,n)
  if #self<=0 then
    return n
  end
  local c= math.random(1,#self)
  return self[c],c
end
function table.removeValue(t, v)
  local keys = {}
  for k, value in ipairs(t) do
    if v == value then
      table.insert(keys, k)
    end
  end
  for i = #keys, 1, -1 do
    table.remove(t, keys[i])
  end
  return #keys
end

function table.keyOf(t, v)
  for k, value in pairs(t) do
    if v == value then
      return k
    end
  end
  return nil
end

function table.reverse(t)
  local r = {}
  for i = #t, 1, -1 do
    r[#r + 1] = t[i]
  end
  return r
end

function table.createReadOnlyTable(t)
  return setmetatable({}, {
    __index = t,
    __newindex = function()
    end,
    __metatable = false
  })
end

function table.intersect(t1, t2)
  local t = {}
  for i = 1, #t2 do
    t[t2[i]] = true
  end
  local r = {}
  for i = 1, #t1 do
    if t[t1[i]] then
      table.insert(r, t1[i])
    end
  end
  return r
end

function table.simpleCopy(tbl)
  local newtbl = {}
  for k, v in pairs(tbl) do
    if type(v) == "table" then
      newtbl[k] = table.simpleCopy(v)
    else
      newtbl[k] = v
    end
  end
  return newtbl
end

function table.shuffle(tbl, rnd)
  assert(rnd, "需要传入一个随机函数,比如math.random")
  tbl = table.simpleCopy(tbl)
  local newtbl = {}
  local num = #tbl
  local num2 = num
  for i = 1, num do
    table.insert(newtbl, table.remove(tbl, rnd(1, num2)))
    num2 = num2 - 1
  end
  return newtbl
end

function table.shuffle_o(tbl, rnd)
  assert(rnd, "需要传入一个随机函数,比如math.random")
  local newtbl = {}
  local num = #tbl
  local num2 = num
  for i = 1, num do
    table.insert(newtbl, table.remove(tbl, rnd(1, num2)))
    num2 = num2 - 1
  end
  return newtbl
end

function table.deepCopy(obj)
  local lookup_table = {}
  
  local function _copy(object)
    if type(object) ~= "table" then
      return object
    elseif lookup_table[object] then
      return lookup_table[object]
    end
    local new_table = {}
    lookup_table[object] = new_table
    for index, value in pairs(object) do
      new_table[_copy(index)] = _copy(value)
    end
    return setmetatable(new_table, getmetatable(object))
  end
  
  return _copy(obj)
end

local rawConcat = table.concat

function table.concat(t, s)
  local tt = {}
  for i = 1, #t do
    tt[i] = tostring(t[i])
  end
  return rawConcat(tt, s)
end

function table.is_empty(t)
  for _, _ in pairs(t) do
    return false
  end
  return true
end

function table.size(t)
  local i = 0
  for _, _ in pairs(t) do
    i = i + 1
  end
  return i
end

local mt = {
  kv = {__mode = "kv"},
  k = {__mode = "k"},
  v = {__mode = "v"}
}

function table.auto_free_table(mode)
  return setmetatable({}, mt[mode or "kv"])
end

function table.clone(source)
  local new = {}
  for k, v in pairs(source) do
    if type(v) == "table" then
      if v.type then
        new[k] = v
      else
        new[k] = table.clone(v)
      end
    else
      new[k] = v
    end
  end
  return new
end


function table.inheritance(index)
  if type(index) ~= "table" and type(index) ~= "userdata" then
    return {}
  end
  return setmetatable({}, {__index = index})
end
