
local SafeVar = {
  __metatable = false,
  __version = "1.1.5",
  __update = "2022年9月22日21:00:55 UTC+8",
  __author = "竹子菌"
}
local is_enable = true
local sp = string.pack
local sup = string.unpack
local n2i = function(v)
  return (sup("I8", sp("n", v)))
end
local i2n = function(v)
  return (sup("n", sp("I8", v)))
end
local ret, code = pcall(require, "jass.code")
if not ret then
  code = nil
end

function SafeVar:__ipairs()
  return function()
  end
end

function SafeVar:__pairs()
  return function()
  end
end

local dec = {}
local enc = {}
local key = {}
setmetatable(dec, {__mode = "k"})
setmetatable(enc, {__mode = "k"})
setmetatable(key, {__mode = "k"})

function SafeVar:__index(k)
  local enc = enc[self]
  local dec = dec[self]
  if type(enc[k]) ~= "number" then
    return enc[k]
  end
  if not dec[k] then
    return nil
  end
  local real = i2n(enc[k] ~ key[self])
  if dec[k] ~= real and n2i(dec[k]) ~ key[self] ~= enc[k] then
    ;(log and log.warn or print)(string.format("发现CE作弊:元素%s的数值%s被修改为%s", tostring(k), tostring(real), tostring(dec[k])))
    dec[k] = math.type(dec[k]) == "integer" and math.tointeger(real) or real
    if code and code.EventLocalPlayerCheating then
      code.EventLocalPlayerCheating()
    end
    if game and game.instance then
      game.instance:event_notify("本地玩家作弊")
    end
    if ac and ac.instance then
      ac.instance:event_notify("本地玩家作弊")
    end
  end
  return dec[k]
end

function SafeVar:__newindex(k, v)
  local enc = enc[self]
  local dec = dec[self]
  if v == nil then
    enc[k] = nil
    dec[k] = nil
  end
  if type(v) ~= "number" then
    enc[k] = v
    return
  end
  enc[k] = n2i(v) ~ key[self]
  dec[k] = v
end

function SafeVar.create(base, seed)
  if not rnd_func then
    rnd_func = game
  end
  local rnd = seed
  if game and game.rnd then
    local rndf = game.rnd.create("safevar", true)
    rnd = rnd or math.floor(rndf() * math.maxinteger)
  else
    rnd = rnd or math.random(0, math.maxinteger)
  end
  local data = {}
  key[data] = rnd
  enc[data] = {}
  dec[data] = {}
  setmetatable(data, SafeVar)
  if not is_enable then
    data = {}
  end
  if base then
    for key, value in pairs(base) do
      data[key] = value
    end
  end
  return data
end

if code then
  local instances = {}
  
  function code.GetSafeI(name, key)
    if not instances[name] then
      instances[name] = SafeVar.create({
        [key] = 0
      })
      return 0
    else
      return instances[name][key] or 0
    end
  end
  
  function code.GetSafeF(name, key)
    if not instances[name] then
      instances[name] = SafeVar.create({
        [key] = 0
      })
      return 0
    else
      return instances[name][key] or 0
    end
  end
  
  function code.SetSafeI(name, key, value)
    if not instances[name] then
      instances[name] = SafeVar.create({
        [key] = value
      })
    else
      instances[name][key] = value
    end
  end
  
  function code.SetSafeF(name, key, value)
    if not instances[name] then
      instances[name] = SafeVar.create({
        [key] = value
      })
    else
      instances[name][key] = value
    end
  end
end
do return SafeVar end
local data = SafeVar.create({
  key1 = 532,
  key2 = 5.432E53,
  key3 = 9.223372036854776E18,
  key4 = math.tointeger(-4.294967296E9 + 5) or 0,
  key5 = 2552.3523,
  tbl1 = SafeVar.create({
    5,
    6,
    7,
    8
  }),
  tbl2 = {
    "普通数据"
  },
  str1 = "字符串",
  func1 = function()
    return 666
  end
})
print(data.tbl1[3])
print(data.tbl2[1])
print(data.str1)
print(data.func1())
data.key6 = 74290069707236696
for i = 1, 6 do
  local k = "key" .. i
  local v = data[k]
  data[k] = v + 1
  print(k, "初始数值", v, math.type(v), "正常修改为:", data[k], math.type(data[k]))
end
do return SafeVar end
print("========================")
dec[data].key1 = 999999999
print("CE修改完成")
print("CE修改key1数值后读取", data.key1)
do return SafeVar end
local t
local data2 = {
  key1 = 532,
  key2 = 5.432E53,
  key3 = 9.223372036854776E18,
  key4 = -4.294967296E9 + 5,
  key5 = 2552.3523
}
print("读取耗时测试->>>原生")
t = os.clock()
for i = 1, 1.0E7 do
  for idx = 1, 5 do
    local a = data2["key" .. idx]
  end
end
print("耗时->", os.clock() - t)
print("读取耗时测试->>>加密")
t = os.clock()
for i = 1, 1.0E7 do
  for idx = 1, 5 do
    local a = data["key" .. idx]
  end
end
print("耗时->", os.clock() - t)
print("写入耗时测试->>>原生")
t = os.clock()
for i = 1, 1.0E7 do
  for idx = 1, 5 do
    data2["key" .. idx] = i
  end
end
print("耗时->", os.clock() - t)
print("写入耗时测试->>>加密")
t = os.clock()
for i = 1, 1.0E7 do
  for idx = 1, 5 do
    data["key" .. idx] = i
  end
end
print("耗时->", os.clock() - t)
