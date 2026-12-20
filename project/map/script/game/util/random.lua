--权重相关的随机抽取函数
function GetElementProbability(element, tableWithWeights)
    local elementWeight = element[2] -- 假设元素的权重是子列表的第二个元素
    local totalWeight = 0

    -- 计算表中所有元素的权重总和
    for _, item in ipairs(tableWithWeights) do
        totalWeight = totalWeight + item[2]
    end

    -- 计算并返回该元素的概率
    local probability = elementWeight / totalWeight
    return probability
end
function GetRandomTypeByRatio(list)
    if #list == 0 then
        return nil
    end
    local totalWeight = 0
    for _, item in ipairs(list) do
        totalWeight = totalWeight + item[2]
    end

    local randomNum = math.random(1, totalWeight)
    local currentWeight = 0

    for _, item in ipairs(list) do
        currentWeight = currentWeight + item[2]
        if currentWeight >= randomNum then
            return item[1]
        end
    end

    return nil -- 如果没有合适的项返回nil
end
local num_list = {}
local max_cache = 100000
local index = {global = 1}
local rnd = {}
rnd.__index = rnd
rnd.type = "random"
rnd.name = "global"
rnd._called_count = 0
local crc32_tab = {
  0,
  1996959894,
  3993919788,
  2567524794,
  124634137,
  1886057615,
  3915621685,
  2657392035,
  249268274,
  2044508324,
  3772115230,
  2547177864,
  162941995,
  2125561021,
  3887607047,
  2428444049,
  498536548,
  1789927666,
  4089016648,
  2227061214,
  450548861,
  1843258603,
  4107580753,
  2211677639,
  325883990,
  1684777152,
  4251122042,
  2321926636,
  335633487,
  1661365465,
  4195302755,
  2366115317,
  997073096,
  1281953886,
  3579855332,
  2724688242,
  1006888145,
  1258607687,
  3524101629,
  2768942443,
  901097722,
  1119000684,
  3686517206,
  2898065728,
  853044451,
  1172266101,
  3705015759,
  2882616665,
  651767980,
  1373503546,
  3369554304,
  3218104598,
  565507253,
  1454621731,
  3485111705,
  3099436303,
  671266974,
  1594198024,
  3322730930,
  2970347812,
  795835527,
  1483230225,
  3244367275,
  3060149565,
  1994146192,
  31158534,
  2563907772,
  4023717930,
  1907459465,
  112637215,
  2680153253,
  3904427059,
  2013776290,
  251722036,
  2517215374,
  3775830040,
  2137656763,
  141376813,
  2439277719,
  3865271297,
  1802195444,
  476864866,
  2238001368,
  4066508878,
  1812370925,
  453092731,
  2181625025,
  4111451223,
  1706088902,
  314042704,
  2344532202,
  4240017532,
  1658658271,
  366619977,
  2362670323,
  4224994405,
  1303535960,
  984961486,
  2747007092,
  3569037538,
  1256170817,
  1037604311,
  2765210733,
  3554079995,
  1131014506,
  879679996,
  2909243462,
  3663771856,
  1141124467,
  855842277,
  2852801631,
  3708648649,
  1342533948,
  654459306,
  3188396048,
  3373015174,
  1466479909,
  544179635,
  3110523913,
  3462522015,
  1591671054,
  702138776,
  2966460450,
  3352799412,
  1504918807,
  783551873,
  3082640443,
  3233442989,
  3988292384,
  2596254646,
  62317068,
  1957810842,
  3939845945,
  2647816111,
  81470997,
  1943803523,
  3814918930,
  2489596804,
  225274430,
  2053790376,
  3826175755,
  2466906013,
  167816743,
  2097651377,
  4027552580,
  2265490386,
  503444072,
  1762050814,
  4150417245,
  2154129355,
  426522225,
  1852507879,
  4275313526,
  2312317920,
  282753626,
  1742555852,
  4189708143,
  2394877945,
  397917763,
  1622183637,
  3604390888,
  2714866558,
  953729732,
  1340076626,
  3518719985,
  2797360999,
  1068828381,
  1219638859,
  3624741850,
  2936675148,
  906185462,
  1090812512,
  3747672003,
  2825379669,
  829329135,
  1181335161,
  3412177804,
  3160834842,
  628085408,
  1382605366,
  3423369109,
  3138078467,
  570562233,
  1426400815,
  3317316542,
  2998733608,
  733239954,
  1555261956,
  3268935591,
  3050360625,
  752459403,
  1541320221,
  2607071920,
  3965973030,
  1969922972,
  40735498,
  2617837225,
  3943577151,
  1913087877,
  83908371,
  2512341634,
  3803740692,
  2075208622,
  213261112,
  2463272603,
  3855990285,
  2094854071,
  198958881,
  2262029012,
  4057260610,
  1759359992,
  534414190,
  2176718541,
  4139329115,
  1873836001,
  414664567,
  2282248934,
  4279200368,
  1711684554,
  285281116,
  2405801727,
  4167216745,
  1634467795,
  376229701,
  2685067896,
  3608007406,
  1308918612,
  956543938,
  2808555105,
  3495958263,
  1231636301,
  1047427035,
  2932959818,
  3654703836,
  1088359270,
  936918000,
  2847714899,
  3736837829,
  1202900863,
  817233897,
  3183342108,
  3401237130,
  1404277552,
  615818150,
  3134207493,
  3453421203,
  1423857449,
  601450431,
  3009837614,
  3294710456,
  1567103746,
  711928724,
  3020668471,
  3272380065,
  1510334235,
  755167117
}
local math_random = math.random
local math_floor = math.floor
local only_test = false
if only_test then
  math.randomseed(os.time())
  local mt = {
    kv = {__mode = "kv"},
    k = {__mode = "k"},
    v = {__mode = "v"}
  }

  function table.auto_free_table(mode)
    return setmetatable({}, mt[mode or "kv"])
  end

  game = {}
end
local CRC32 = function(str)
  local count = string.len(str)
  local crc = 4294967295
  for i = 1, count do
    local byte = string.byte(str, i)
    local a = crc >> 8 & 16777215
    local b = crc32_tab[((crc ~ byte) & 255) + 1]
    crc = a ~ b
  end
  crc = crc ~ 4294967295
  crc = crc | -(crc & 2147483648)
  crc = crc & 4294967295
  return crc
end
local fix_seed = function(self, value)
  value = value or 1
  if type(value) == "number" then
    value = math_floor(0.5 + value)
    value = value % 2.147483648E9
    self.pref = value
  elseif type(value) == "string" then
    self.pref = CRC32(value) >> 1
  else
    error("无法识别的种子类型")
  end
  if self.pref < 0 then
    self.pref = -self.pref
  end
  self.pref = math.tointeger(self.pref)
  return self.pref
end
local fix_rand = function(self, n, m)
  if n and m and m < n then
    return self:rand(m, n)
  end
  self.ppref = self.pref
  self.pref = self.pref * 1103515245 + 12345 & 2147483647
  local randValue = self.pref / 2147483648
  if not n then
    return randValue
  end
  if not m then
    return randValue * n
  end
  if n == math_floor(n) and m == math_floor(m) then
    return n + math_floor(randValue * (m - n + 1))
  else
    return n + randValue * (m - n)
  end
end

function math.random(n, m)
  if not n and not m then
    return math_random(0, 99999999) / 100000000
  end
  return math_random(n, m)
end

function math.inRange(value, min, max)
  return value >= min and value <= max
end
function rnd:choose(list)
  if #list == 0 then
    return
  end
  return list[self(1, #list)]
end

function rnd:choose_and_remove(list)
  if #list == 0 then
    return
  end
  return table.remove(list, self(1, #list))
end

function rnd:by_weight_list(list)
  local keys = {}
  for k, _ in pairs(list) do
    table.insert(keys, k)
  end
  table.sort(keys, function(a, b)
    local w1 = tonumber(list[a]) or type(list[a]) == "table" and list[a].weight or 0 or 0
    local w2 = tonumber(list[b]) or type(list[b]) == "table" and list[b].weight or 0 or 0
    if w1 == w2 then
      return tostring(a) > tostring(b)
    end
    return w1 > w2
  end)
  if #keys == 0 then
    return nil
  end
  if #keys == 1 then
    return keys[1]
  end
  local total = 0
  local type_ = 1
  for _, name in ipairs(keys) do
    total = total + (tonumber(list[name]) or type(list[name]) == "table" and list[name].weight or 0 or 0)
  end
  local num = self() * total
  for _, name in ipairs(keys) do
    num = num - (tonumber(list[name]) or type(list[name]) == "table" and list[name].weight or 0 or 0)
    if num <= 0 then
      return name
    end
  end
end

local weight_cache = setmetatable({}, {__mode = "k"})

function rnd:by_weight_list_cache(list)
  if list.fresh_flag then
    weight_cache[list] = nil
    list.fresh_flag = nil
  end
  local keys = weight_cache[list]
  if not keys then
    keys = {}
    for k, _ in pairs(list) do
      table.insert(keys, k)
    end
    table.sort(keys, function(a, b)
      local w1 = tonumber(list[a]) or type(list[a]) == "table" and list[a].weight or 0 or 0
      local w2 = tonumber(list[b]) or type(list[b]) == "table" and list[b].weight or 0 or 0
      if w1 == w2 then
        return tostring(a) > tostring(b)
      end
      return w1 > w2
    end)
    weight_cache[list] = keys
  end
  if #keys == 0 then
    return nil
  end
  if #keys == 1 then
    return keys[1]
  end
  local total = 0
  local type_ = 1
  for _, name in ipairs(keys) do
    total = total + (tonumber(list[name]) or type(list[name]) == "table" and list[name].weight or 0 or 0)
  end
  local num = self() * total
  for _, name in ipairs(keys) do
    num = num - (tonumber(list[name]) or type(list[name]) == "table" and list[name].weight or 0 or 0)
    if num <= 0 then
      return name
    end
  end
end

local cache_cp = {}
local p_from_c = function(c)
  local po, pb = 0, 0
  local sumN = 0
  local maxTries = math.ceil(1 / c)
  for n = 1, maxTries do
    po = math.min(1, c * n) * (1 - pb)
    pb = pb + po
    sumN = sumN + n * po
  end
  return 1 / sumN
end
local c_from_p = function(p)
  if cache_cp[tostring(p)] then
    return cache_cp[tostring(p)]
  end
  local cu = p
  local cl = 0.0
  local cm
  local p1, p2 = 0, 1
  while true do
    cm = (cu + cl) / 2
    p1 = p_from_c(cm)
    if math.abs(p1 - p2) <= 1.0E-9 then
      break
    end
    if p < p1 then
      cu = cm
    else
      cl = cm
    end
    p2 = p1
  end
  cache_cp[tostring(p)] = cm
  return cm
end

function rnd:determine(base_rate, unit)
  if unit then
    unit = unit.ai_master or unit
    base_rate = (base_rate or 0) * (100 + unit:get("效果命中")) / 100
  end
  if 100 <= base_rate then
    return true
  end
  return base_rate > self:rand() * 100
end

local cache_key = table.auto_free_table("k")

function rnd:PRD(base_rate, key, unit)
  if unit then
    base_rate = (base_rate or 0) * (100 + unit:get("效果命中")) / 100
  end
  if base_rate < 0.9 then
    return false
  end
  base_rate = c_from_p(math.max(base_rate / 100, 0.01)) * 100
  if type(key) == "table" and key.parent_skill then
    key = key.parent_skill
  end
  cache_key[key] = (cache_key[key] or 0) + 1
  base_rate = base_rate * cache_key[key]
  if 100 <= base_rate or base_rate > self:rand() * 100 then
    cache_key[key] = 0
    return true
  end
  return false
end

function rnd:__tostring()
  return string.format("R:%s|%d|%d", self.name, index[self.name], self._called_count)
end

function rnd:print()
  if only_test then
    print(string.format("R:%s|%d|%d", self.name, index[self.name], self._called_count))
  else
    log.info(string.format("R:%s|%d|%d", self.name, index[self.name], self._called_count))
  end
end

function rnd:rand_one()
  if self:rand() > 0.5 then
    return 1
  else
    return -1
  end
end

function rnd:rand_bool()
  return self:rand() > 0.5
end

function rnd:get_called_count()
  return self._called_count
end

function rnd:reset_index(i)
  i = i or 1
  i = math.max(1, i)
  index[self.name] = i % max_cache
end

function rnd:rand(n, m)
  if n and m and m < n then
    return self:rand(m, n)
  end
  local idx = index[self.name]
  index[self.name] = (idx + 1) % max_cache
  self._called_count = self._called_count + 1
  local randValue = num_list[idx]
  if not n then
    return randValue
  end
  if not m then
    return randValue * n
  end
  if n == math_floor(n) and m == math_floor(m) then
    return n + math_floor(randValue * (m - n + 1))
  else
    return n + randValue * (m - n)
  end
end

local pi = math.pi
local pi2 = pi * 2
local crand_l = 7

function rnd:zrand(min, max, avg)
  min = min or 0
  max = max or 1
  avg = avg or (min + max) / 2
  assert(min <= max)
  local u = self:rand()
  local v = self:rand()
  if u % 1 == 0 then
    u = 0.5
  end
  if v % 1 == 0 then
    v = 0.5
  end
  local z = math.sqrt(-2 * math.log(u)) * math.cos(pi2 * v)
  z = (z + crand_l / 2) / crand_l
  avg = (avg - min) / (max - min)
  if z < 0 or 1 < z then
    z = u
  end
  if 0.5 <= z then
    z = 1 - (1 - z) * ((1 - avg) / 0.5)
  elseif z < 0.5 then
    z = z * (avg / 0.5)
  end
  z = z * (max - min) + min
  return z
end

function rnd:brand(min, max, avg)
  local u = self:rand()
  avg = (avg - min) / (max - min)
  if 0.5 <= u then
    u = 1 - (1 - u) * ((1 - avg) / 0.5)
  elseif u < 0.5 then
    u = u * (avg / 0.5)
  end
  u = u * (max - min) + min
  return u
end

function rnd:max_random(num, ...)
  local max = math.mininteger
  num = num or 1
  for i = 1, num do
    local cur = self(...)
    if max < cur then
      max = cur
    end
  end
  return max
end

function rnd:min_random(num, ...)
  local min = math.maxinteger
  num = num or 1
  for i = 1, num do
    local cur = self(...)
    if min > cur then
      min = cur
    end
  end
  return min
end

function rnd:random_in_circle(r)
  return {
    self() * 360,
    r * math.sqrt(self())
  }
end

function rnd:split(n, m)
  assert(not (n <= 0) and not (m <= 0) and not (n < m), "数字分割参数无效")
  local randomPoints = {}
  for i = 1, m - 1 do
    local rand = self(1, n - 1)
    table.insert(randomPoints, rand)
  end
  table.insert(randomPoints, 0)
  table.insert(randomPoints, n)
  table.sort(randomPoints)
  local randomNumbers = {}
  for i = 1, #randomPoints - 1 do
    table.insert(randomNumbers, randomPoints[i + 1] - randomPoints[i])
  end
  return randomNumbers
end

local rnd_pools = {}

function rnd.get_all_pools()
  local list = {}
  for key, value in util.sortPairs(rnd_pools) do
    table.insert(list, value)
  end
  return list
end

function rnd.create(name, is_async)
  if rnd_pools[name] then
    return rnd_pools[name]
  end
  index[name] = index[name] or 1
  rnd_pools[name] = setmetatable({name = name, is_async = is_async}, rnd)
  return rnd_pools[name]
end

function rnd.create_by_seed(name, seed, is_async)
  if rnd_pools[name] then
    return rnd_pools[name]
  end
  index[name] = index[name] or 1
  rnd_pools[name] = setmetatable({
    name = name,
    is_async = false,
    pref = 1,
    ppref = 1,
    seed = fix_seed,
    rand = fix_rand
  }, rnd)
  rnd_pools[name]:seed(seed or 114514)
  return rnd_pools[name]
end

math.getrandomseed = math.getrandomseed

function rnd.init(seed)
  if math.getrandomseed then
    log("随机种子", math.getrandomseed())
  end
  if seed then
    math.randomseed(seed)
  end
  for i = 1, max_cache do
    table.insert(num_list, math.random())
  end
  num_list[0] = num_list[max_cache]
end

function rnd:__call(...)
  return self:rand(...)
end

game.rnd = rnd
game.rnd.async = rnd.create("异步", true)
if not only_test then
  index["异步"] = 1 + math_floor(jass.GetPlayerId(jass.GetLocalPlayer()) * max_cache / 12)
end
game.rnd.damage = rnd.create("伤害")
game.rnd.task = rnd.create("任务")
game.rnd.reward = rnd.create("奖励")
game.rnd.skill = rnd.create("技能")
game.rnd.drop = rnd.create("掉落")
game.rnd.state = rnd.create("关卡")
game.rnd.equip = rnd.create("装备")
game.rnd.game = rnd.create("游戏")
game.rnd.ect = rnd.create("特效")--特效表现专用随机数
game.rnd.talent = rnd.create("天赋")--天赋技能效果功能专用随机数
game.rnd.selector = rnd.create("选择器")
game.rnd.other = rnd.create("其他")
game.rnd.mover = rnd.create("移动器")
game.rnd.unit = rnd.create("单位")
game.rnd.gift = rnd.create("天赋")
game.rnd.zone = rnd.create("关卡")
game.rnd.aes = rnd.create("加密", true)
game.rnd.ai = rnd.create("ai")
game.rnd.fix1 = rnd.create_by_seed("特殊1", 0, true)
game.rnd.fix2 = rnd.create_by_seed("特殊2", 0, true)
game.rnd.fix3 = rnd.create_by_seed("特殊3", 0, true)
if only_test then
  rnd.init()
  local b = {
    0,
    0,
    0
  }
  for i = 1, 10000 do
    local r = game.rnd.damage(1, 3)
    b[r] = b[r] + 1
  end
  for i = 1, 3 do
    print(1, b[i])
  end
end
