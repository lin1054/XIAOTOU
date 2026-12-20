
local b64chars = {
  117,
  46,
  40,
  97,
  44,
  115,
  99,
  85,
  103,
  66,
  126,
  120,
  123,
  95,
  88,
  121,
  106,
  118,
  107,
  47,
  37,
  100,
  105,
  125,
  43,
  41,
  86,
  60,
  62,
  89,
  39,
  34,
  87,
  108,
  33,
  83,
  114,
  102,
  65,
  122,
  63,
  119,
  90,
  45,
  109,
  91,
  116,
  113,
  93,
  84,
  96,
  110,
  101,
  111,
  42,
  35,
  58,
  64,
  94,
  98,
  104,
  124,
  92,
  112
}
for i = 1, 64 do
  b64chars[i] = string.char(b64chars[i])
end

function string.encodeBase64(source_str)
  local s64 = ""
  local str = source_str
  while 0 < #str do
    local bytes_num = 0
    local buf = 0
    for byte_cnt = 1, 3 do
      buf = buf * 256
      if 0 < #str then
        buf = buf + string.byte(str, 1, 1)
        str = string.sub(str, 2)
        bytes_num = bytes_num + 1
      end
    end
    for group_cnt = 1, bytes_num + 1 do
      local b64char = math.fmod(math.floor(buf / 262144), 64) + 1
      s64 = s64 .. b64chars[b64char]
      buf = buf * 64
    end
    for fill_cnt = 1, 3 - bytes_num do
      s64 = s64 .. "="
    end
  end
  return s64
end

function string.decodeBase64(str64)
  local temp = {}
  for i = 1, 64 do
    temp[b64chars[i]] = i
  end
  temp["="] = 0
  local str = ""
  for i = 1, #str64, 4 do
    if i > #str64 then
      break
    end
    local data = 0
    local str_count = 0
    for j = 0, 3 do
      local str1 = string.sub(str64, i + j, i + j)
      if not temp[str1] then
        return
      end
      if temp[str1] < 1 then
        data = data * 64
      else
        data = data * 64 + temp[str1] - 1
        str_count = str_count + 1
      end
    end
    for j = 16, 0, -8 do
      if 0 < str_count then
        str = str .. string.char(math.floor(data / 2 ^ j))
        data = data % 2 ^ j
        str_count = str_count - 1
      end
    end
  end
  local last = tonumber(string.byte(str, string.len(str), string.len(str)))
  if last == 0 then
    str = string.sub(str, 1, string.len(str) - 1)
  end
  return str
end

local base64 = {}
local extract = function(v, from, width)
  return v >> from & (1 << width) - 1
end

function base64.makeencoder(list)
  local encoder = {}
  for b64code, char in pairs(list or {
    [0] = 117,
    46,
    40,
    97,
    44,
    115,
    99,
    85,
    103,
    66,
    126,
    120,
    123,
    95,
    88,
    121,
    106,
    118,
    107,
    47,
    37,
    100,
    105,
    125,
    43,
    41,
    86,
    60,
    62,
    89,
    39,
    34,
    87,
    108,
    33,
    83,
    114,
    102,
    65,
    122,
    63,
    119,
    90,
    45,
    109,
    91,
    116,
    113,
    93,
    84,
    96,
    110,
    101,
    111,
    42,
    35,
    58,
    64,
    94,
    98,
    104,
    124,
    92,
    112,
    "="
  }) do
    if type(char) == "number" then
      encoder[b64code] = char
    elseif type(char) == "string" then
      encoder[b64code] = char:byte()
    end
  end
  return encoder
end

function base64.makedecoder(list)
  local decoder = {}
  for b64code, charcode in pairs(base64.makeencoder(list)) do
    decoder[charcode] = b64code
  end
  return decoder
end

local DEFAULT_ENCODER = base64.makeencoder()
local DEFAULT_DECODER = base64.makedecoder()
string.base64_DEFAULT_ENCODER = base64.makeencoder({
  [0] = "A",
  "B",
  "C",
  "D",
  "E",
  "F",
  "G",
  "H",
  "I",
  "J",
  "K",
  "L",
  "M",
  "N",
  "O",
  "P",
  "Q",
  "R",
  "S",
  "T",
  "U",
  "V",
  "W",
  "X",
  "Y",
  "Z",
  "a",
  "b",
  "c",
  "d",
  "e",
  "f",
  "g",
  "h",
  "i",
  "j",
  "k",
  "l",
  "m",
  "n",
  "o",
  "p",
  "q",
  "r",
  "s",
  "t",
  "u",
  "v",
  "w",
  "x",
  "y",
  "z",
  "0",
  "1",
  "2",
  "3",
  "4",
  "5",
  "6",
  "7",
  "8",
  "9",
  "+",
  "/",
  "="
})
local char, concat = string.char, table.concat

function base64.encode(str, encoder, usecaching)
  encoder = encoder or DEFAULT_ENCODER
  local t, k, n = {}, 1, #str
  local lastn = n % 3
  local cache = {}
  for i = 1, n - lastn, 3 do
    local a, b, c = str:byte(i, i + 2)
    local v = a * 65536 + b * 256 + c
    local s
    if usecaching then
      s = cache[v]
      if not s then
        s = char(encoder[extract(v, 18, 6)], encoder[extract(v, 12, 6)], encoder[extract(v, 6, 6)], encoder[extract(v, 0, 6)])
        cache[v] = s
      end
    else
      s = char(encoder[extract(v, 18, 6)], encoder[extract(v, 12, 6)], encoder[extract(v, 6, 6)], encoder[extract(v, 0, 6)])
    end
    t[k] = s
    k = k + 1
  end
  if lastn == 2 then
    local a, b = str:byte(n - 1, n)
    local v = a * 65536 + b * 256
    t[k] = char(encoder[extract(v, 18, 6)], encoder[extract(v, 12, 6)], encoder[extract(v, 6, 6)], encoder[64])
  elseif lastn == 1 then
    local v = str:byte(n) * 65536
    t[k] = char(encoder[extract(v, 18, 6)], encoder[extract(v, 12, 6)], encoder[64], encoder[64])
  end
  return concat(t)
end

function base64.decode(b64, decoder, usecaching)
  decoder = decoder or DEFAULT_DECODER
  local pattern = "[^%w%+%/%=]"
  if decoder then
    local s62, s63
    for charcode, b64code in pairs(decoder) do
      if b64code == 62 then
        s62 = charcode
      elseif b64code == 63 then
        s63 = charcode
      end
    end
    pattern = ("[^%%w%%%s%%%s%%=]"):format(char(s62), char(s63))
  end
  b64 = b64:gsub(pattern, "")
  local cache = usecaching and {}
  local t, k = {}, 1
  local n = #b64
  local padding = b64:sub(-2) == "==" and 2 or b64:sub(-1) == "=" and 1 or 0
  for i = 1, 0 < padding and n - 4 or n, 4 do
    local a, b, c, d = b64:byte(i, i + 3)
    local s
    if usecaching then
      local v0 = a * 16777216 + b * 65536 + c * 256 + d
      s = cache[v0]
      if not s then
        local v = decoder[a] * 262144 + decoder[b] * 4096 + decoder[c] * 64 + decoder[d]
        s = char(extract(v, 16, 8), extract(v, 8, 8), extract(v, 0, 8))
        cache[v0] = s
      end
    else
      local v = decoder[a] * 262144 + decoder[b] * 4096 + decoder[c] * 64 + decoder[d]
      s = char(extract(v, 16, 8), extract(v, 8, 8), extract(v, 0, 8))
    end
    t[k] = s
    k = k + 1
  end
  if padding == 1 then
    local a, b, c = b64:byte(n - 3, n - 1)
    local v = decoder[a] * 262144 + decoder[b] * 4096 + decoder[c] * 64
    t[k] = char(extract(v, 16, 8), extract(v, 8, 8))
  elseif padding == 2 then
    local a, b = b64:byte(n - 3, n - 2)
    local v = decoder[a] * 262144 + decoder[b] * 4096
    t[k] = char(extract(v, 16, 8))
  end
  return concat(t)
end

string.encodeBase64 = base64.encode
string.decodeBase64 = base64.decode
if false then
  local data = "ceTo+d,uuuuuV$|z'pvc&ShuuuuuuuuuuXh.u.juu.ruuuuuuuuuuuuuuu{.u(]>ujuuuuuuuuuuuuu.uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu.`Z]vB]uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuua\\VoU}^T_Y.je&uuu?luuuuuuuuuu{uuuu(uuuuuuuuuuuuuuuuuu%uuuuuuuuu<Wuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuujuuuuuuuuuuuuuuuuu.uu?u(WuXu.{uulgUuuuuuuuXuu,cuuuuuuuuuuuuuug(uWg(uWjs.Wuuuuuuuuuuujguuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu%uuuuuuuuu.j%uuu%uuuusuuguu]%suuuuujgu.j%s.j%.uu%uuuuuuu.f<Aj="
  local sign = "@>h>WsT\"`ybkdujf_%!,`q{`Ahj="
  math.randomseed(os.time())
  for c = 1, 5000 do
    local data = {}
    for i = 1, math.random(0, 1000) do
      table.insert(data, string.char(math.random(0, 255)))
    end
    data = table.concat(data)
    local check_data = data
    data = string.encodeBase64(data)
    assert(check_data == string.decodeBase64(data), "解码结果不一致")
    local r = {}
    for i = 1, #data, 64 do
      table.insert(r, data:sub(i, i + 64 - 1))
    end
    assert(table.concat(r) == data, "分组结果不一致")
    if c % 50 == 0 then
      print("success", c)
    end
  end
  print("success!")
end
