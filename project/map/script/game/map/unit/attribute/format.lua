local KEY_FORMAT_DEFAULT = {"%s", "%s"}
local VALUE_FORMAT_DEFAULT = {"%s", "%s"}
local SIGN_DEFAULT = {"+", "-"}
local SIGN_CHINESE_1 = {"提高", "降低"}
local SIGN_CHINESE_2 = {"增加", "减少"}
--定义默认格式化规则
local formater = {
    default = {
      key = false,
      sign = SIGN_DEFAULT,
      key_fmt = KEY_FORMAT_DEFAULT,  --格式化属性名
      value_fmt = VALUE_FORMAT_DEFAULT,  --格式化属性值
      extra_fmt = VALUE_FORMAT_DEFAULT,  --格式化附加属性值
      force_per = nil,  --表示没有强制的百分比格式化
      fmt = "%s %s"
    },
}

--遍历 XLS["属性格式化"] 中的配置，初始化每个属性的格式化规则
for index, value in ipairs(XLS and XLS["属性格式化"] or {}) do
    local data = formater[value["属性名"]]
    if not data then
      data = {}
      formater[value["属性名"]] = data
    end
    if value["显示名"] ~= "" then
      data.key = value["显示名"]
    end
    data.key = data.key or value["属性名"]
    if #value["符号前缀"] > 0 then
      data.sign = value["符号前缀"]
    end
    if #value["强制添加后缀"] > 0 then
      data.on_last = value["强制添加后缀"]
    end
    if value["格式化时乘数"] ~= 0 then
      data.mul_value = value["格式化时乘数"]
    end
end
game.attrData = formater
local mt = {
  __index = formater.default
}
for key, value in pairs(formater) do
  if key ~= "default" then
    setmetatable(value, mt)
  end
end
local game = game or {}
local cn = string.conver_number
if not cn then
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

  function cn(num, sim)
    sim = sim or 3
    local fmt = "%." .. sim + 1 .. "e"
    num = tonumber(num)
    local anum = math.abs(num)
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
end
--格式化属性值 带附加值
function game.get_attr_add_fmt(key, base, extra)
  local is_per = key:find("%%")
  local base_key = key
  if is_per then
    base_key = base_key:sub(1, -2)
  end
  local base2 = ""
  local fmter = formater[key] or formater[base_key] or formater.default
  if type(base) == "string" and base:find("~") then
    local min, max = base:match("(%-?%d+%.?%d*)~(%-?%d+%.?%d*)")
    min = tonumber(min) or 0
    max = tonumber(max) or 0
    if not is_per and fmter.mul_value and fmter.mul_value ~= 1 then
      min = min * fmter.mul_value
      max = max * fmter.mul_value
    end
    base2 = "~" .. (max < 0 and "-" or "") .. cn(max)
    base = min
  elseif not is_per and fmter.mul_value and fmter.mul_value ~= 1 then
    base = base * fmter.mul_value
  end
  if not is_per and fmter.mul_value and fmter.mul_value ~= 1 and extra then
    extra = extra * fmter.mul_value
  end
  local base_abs = 0 <= base and 1 or 2
  local extra_abs, key_fmt, base_fmt, extra_fmt, extra_sign
  key_fmt = fmter.key or base_key
  base_fmt = fmter.sign[base_abs] .. cn(base) .. base2 .. (is_per and "%" or "") .. (fmter.on_last and fmter.on_last or "")
  if extra and math.abs(extra) > 0.001 then
    extra_abs = 0 < extra and 1 or 2
    extra_fmt = " (赫菲斯托斯" .. SIGN_DEFAULT[extra_abs] .. cn(extra) .. (is_per and "%" or "") .. ")"
  else
    extra_fmt = ""
  end
  return fmter.fmt:format(key_fmt, base_fmt .. extra_fmt)
end

--格式化属性值 不带附加值
function game.get_attr_val_fmt(key, val)
  local is_per = key:find("%%")
  local base_key = key
  if is_per then
    base_key = base_key:sub(1, -2)
  end
  local fmter = formater[key] or formater[base_key] or formater.default
  if not val then
    return (fmter.key or key) .. (is_per and "%" or ""), is_per
  else
    local val2 = ""
    if type(val) == "string" and val:find("~") then
      local min, max = val:match("(%-?%d+%.?%d*)~(%-?%d+%.?%d*)")
      min = tonumber(min) or 0
      max = tonumber(max) or 0
      if not is_per and fmter.mul_value and fmter.mul_value ~= 1 then
        min = min * fmter.mul_value
        max = max * fmter.mul_value
      end
      val2 = "~" .. (max < 0 and "-" or "") .. cn(max)
      val = min
    elseif not is_per and fmter.mul_value and fmter.mul_value ~= 1 then
      val = val * fmter.mul_value
    end
    local base_abs = 0 <= val and 1 or 2
    return fmter.key or key, (base_abs == 2 and "-" or "") .. cn(val) .. val2 .. (is_per and "%" or "") .. (fmter.on_last and fmter.on_last or "")
  end
end
