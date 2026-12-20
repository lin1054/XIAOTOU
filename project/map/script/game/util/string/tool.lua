

function string.split(str, p)
  local rt = {}
  str:gsub("[^" .. p .. "]+", function(w)
    table.insert(rt, w)
  end)
  return rt
end

function string.n2s(num)
  num = tonumber(num) or 0
  local s = tostring(num)
  local ret = ""
  if 8 < #s then
    ret = ret .. math.floor(num / 100000000) .. "亿"
    if 10 < #s then
      return ret
    end
    num = num % 100000000
    s = tostring(num)
    if 4 < #s then
      ret = ret .. math.floor(num / 10000) .. "万"
    end
    return ret
  end
  if 5 < #s then
    ret = ret .. math.floor(num / 10000) .. "万"
    return ret
  end
  return s
end

function string.thumb(title, utf8len, rep_str)
  rep_str = rep_str or "..."
  utf8len = utf8len or 8
  local len = 0
  local result = ""
  local added = false
  local l = 0
  local _ = string.gsub(title, utf8.charpattern, function(c)
    if 1 < #c then
      l = l + 1
    end
    return ""
  end)
  if l <= utf8len + 1 then
    return title
  end
  return (string.gsub(title, utf8.charpattern, function(c)
    if #c == 1 then
      return c
    end
    if len >= utf8len then
      if added then
        return ""
      else
        added = true
        return rep_str
      end
    else
      len = len + 1
      return c
    end
  end))
end

function string.utf8_split(szFullString, szSeparator)
  local nFindStartIndex = 1
  local nSplitIndex = 1
  local nSplitArray = {}
  while true do
    local nFindLastIndex = string.find(szFullString, szSeparator, nFindStartIndex)
    if not nFindLastIndex then
      nSplitArray[nSplitIndex] = string.sub(szFullString, nFindStartIndex, string.len(szFullString))
      break
    end
    nSplitArray[nSplitIndex] = string.sub(szFullString, nFindStartIndex, nFindLastIndex - 1)
    nFindStartIndex = nFindLastIndex + string.len(szSeparator)
    nSplitIndex = nSplitIndex + 1
  end
  return nSplitArray
end

function string.removeIncompleteUtf8Chars(str)
  local isValidUtf8Char = function(byteArray)
    local byteCount = #byteArray
    if byteCount == 1 then
      return byteArray[1] >= 0 and byteArray[1] <= 127
    elseif byteCount == 2 then
      return byteArray[1] >= 192 and byteArray[1] <= 223 and byteArray[2] >= 128 and byteArray[2] <= 191
    elseif byteCount == 3 then
      return byteArray[1] >= 224 and byteArray[1] <= 239 and byteArray[2] >= 128 and byteArray[2] <= 191 and 128 <= byteArray[3] and 191 >= byteArray[3]
    elseif byteCount == 4 then
      return byteArray[1] >= 240 and byteArray[1] <= 247 and byteArray[2] >= 128 and byteArray[2] <= 191 and 128 <= byteArray[3] and 191 >= byteArray[3] and 128 <= byteArray[4] and 191 >= byteArray[4]
    end
    return false
  end
  local s = ""
  local i = 1
  local len = #str
  while i <= len do
    local bytes = {}
    local b = str:byte(i)
    if b < 128 then
      bytes = {b}
    elseif b < 224 then
      bytes = {
        b,
        str:byte(i + 1)
      }
    elseif b < 240 then
      bytes = {
        b,
        str:byte(i + 1),
        str:byte(i + 2)
      }
    elseif b < 248 then
      bytes = {
        b,
        str:byte(i + 1),
        str:byte(i + 2),
        str:byte(i + 3)
      }
    end
    if isValidUtf8Char(bytes) then
      for _, byte in ipairs(bytes) do
        s = s .. string.char(byte)
      end
      i = i + #bytes
    else
      i = i + 1
    end
  end
  return s
end

function string.remove_color(str)
  return str:gsub("%|c%x%x%x%x%x%x%x%x", ""):gsub("%|r", "")
end

local dw = {
  "万",
  "亿",
  "兆",
  "京",
  "垓",
  "秭",
  "穰",
  "沟",
  "涧",
  "正",
  "载",
  "极",
  [0] = ""
}
local list = {
  "单",
  "双",
  "三",
  "四",
  "五",
  "六",
  "七",
  "八",
  "九",
  "十",
}
local list2 = {
  "一",
  "二",
  "三",
  "四",
  "五",
  "六",
  "七",
  "八",
  "九",
  "十",
}
local list3 = {
  "上",
  "中",
  "下",
  "极",
  "仙",
}
function string.golden_elixir_name(num)
  return list3[num]
end
-- 获取1-9大写文字
function string.get_number_name2(num)
  return list2[num]
end
-- 获取1-9大写文字 1为单 2为双
function string.get_number_name(num)
  return list[num]
end
function string.conver_number(num, sim)
  sim = sim or 3
  local fmt = "%." .. sim + 1 .. "e"
  num = tonumber(num)
  local anum = math.abs(num)
  if anum < 1.0E-4 then
    return "0"
  end
  local en = string.format(fmt, anum)
  if en:find("%-") then
    return string.sub(tostring(anum), 1, 2 + sim)
  end
  local base, exp = string.match(en, "(%d-%.-%d*)e%+0*(%d*)")
  base, exp = tonumber(base) or 0, tonumber(exp) or 0
  local mod = exp % 4
  base = base * 10 ^ mod
  exp = exp - mod
  local pr = dw[exp / 4]
  if not pr then
    return "?????"
  end
  return tostring(base):sub(1, 1 + sim):gsub("%.0*$", "") .. pr
end

function string.get_vaild_number(num, sim)
  if type(num) == "number" then
    num = string.format("%.10f", num)
  end
  local s = {}
  local has_pos = false
  local begin = false
  for i = 1, #num do
    local ss = num:sub(i, i)
    s[#s + 1] = ss
    if ss == "." then
      has_pos = true
    end
    local is_num = not not ss:match("%d")
    if ss ~= "0" and is_num or begin then
      begin = true
      if is_num then
        sim = sim - 1
        if sim <= 0 then
          break
        end
      end
    end
  end
  if not has_pos and sim > #s then
    s[#s + 1] = string.rep("0", #num:gsub("%..*$", "") - #s)
  end
  return table.concat(s)
end

function string.ltrim(s, p)
  s = s or ""
  p = p or "%s"
  return (string.gsub(s, "^" .. p .. "*", ""))
end

function string.rtrim(s, p)
  s = s or ""
  p = p or "%s"
  return (string.gsub(s, p .. "*$", ""))
end

function string.trim(s, p)
  return string.rtrim(string.ltrim(s, p), p)
end

function string.count(str, substr)
  local count = 0
  for _ in string.gmatch(str, substr) do
    count = count + 1
  end
  return count
end

function string.has(s, s2)
  return type(string.find(s, s2)) == "number"
end

function string.isalpha(str)
  local len = string.len(str)
  for i = 1, len do
    local ch = string.sub(str, i, i)
    if (not ("a" <= ch) or not (ch <= "z")) and (not ("A" <= ch) or not (ch <= "Z")) then
      return false
    end
  end
  return true
end

function string.isdigit(str)
  local len = string.len(str)
  for i = 1, len do
    local ch = string.sub(str, i, i)
    if ch < "0" or "9" < ch then
      return false
    end
  end
  return true
end

function string.RndChr(rnd)
  return utf8.char(rnd(19968, 40869))
end

function string.RndChrL(l, rnd)
  local s = ""
  for i = 1, l do
    local r = rnd()
    if r < 0.1 then
      s = s .. utf8.char(rnd(48, 57))
    elseif r < 0.2 then
      s = s .. utf8.char(rnd(65, 90))
    elseif r < 0.3 then
      s = s .. utf8.char(rnd(97, 122))
    elseif r < 0.32 then
      s = s .. "/"
    elseif r < 0.34 then
      s = s .. "="
    elseif r < 0.38 then
      s = s .. " "
    else
      s = s .. utf8.char(rnd(19968, 40869))
    end
  end
  return s
end
