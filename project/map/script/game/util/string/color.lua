
local color_str = function(r, g, b)
  return "FF" .. string.format("%02X%02X%02X", r, g, b)
end
local colors = {
  red = "FFFF0000",
  green = "FF00FF00",
  blue = "FF0000FF",
  ["红"] = "FFFF0000",
  ["黄"] = "FF00FF00",
  ["蓝"] = "FF0000FF"
}
colors.LightPink = color_str(255, 182, 193)
colors.Pink = color_str(255, 192, 203)
colors.Crimson = color_str(220, 20, 60)
colors.LavenderBlush = color_str(255, 240, 245)
colors.PaleVioletRed = color_str(219, 112, 147)
colors.HotPink = color_str(255, 105, 180)
colors.DeepPink = color_str(255, 20, 147)
colors.MediumVioletRed = color_str(199, 21, 133)
colors.Orchid = color_str(218, 112, 214)
colors.Thistle = color_str(216, 191, 216)
colors.Plum = color_str(221, 160, 221)
colors.Violet = color_str(238, 130, 238)
colors.Magenta = color_str(255, 0, 255)
colors.Fuchsia = color_str(255, 0, 255)
colors.DarkMagenta = color_str(139, 0, 139)
colors.Purple = color_str(128, 0, 128)
colors.MediumOrchid = color_str(186, 85, 211)
colors.DarkVoilet = color_str(148, 0, 211)
colors.DarkOrchid = color_str(153, 50, 204)
colors.Indigo = color_str(75, 0, 130)
colors.BlueViolet = color_str(138, 43, 226)
colors.MediumPurple = color_str(147, 112, 219)
colors.MediumSlateBlue = color_str(123, 104, 238)
colors.SlateBlue = color_str(106, 90, 205)
colors.DarkSlateBlue = color_str(72, 61, 139)
colors.Lavender = color_str(230, 230, 250)
colors.GhostWhite = color_str(248, 248, 255)
colors.Blue = color_str(0, 0, 255)
colors.MediumBlue = color_str(0, 0, 205)
colors.MidnightBlue = color_str(25, 25, 112)
colors.DarkBlue = color_str(0, 0, 139)
colors.Navy = color_str(0, 0, 128)
colors.RoyalBlue = color_str(65, 105, 225)
colors.CornflowerBlue = color_str(100, 149, 237)
colors.LightSteelBlue = color_str(176, 196, 222)
colors.LightSlateGray = color_str(119, 136, 153)
colors.SlateGray = color_str(112, 128, 144)
colors.DoderBlue = color_str(30, 144, 255)
colors.AliceBlue = color_str(240, 248, 255)
colors.SteelBlue = color_str(70, 130, 180)
colors.LightSkyBlue = color_str(135, 206, 250)
colors.SkyBlue = color_str(135, 206, 235)
colors.DeepSkyBlue = color_str(0, 191, 255)
colors.LightBLue = color_str(173, 216, 230)
colors.PowDerBlue = color_str(176, 224, 230)
colors.CadetBlue = color_str(95, 158, 160)
colors.Azure = color_str(240, 255, 255)
colors.LightCyan = color_str(225, 255, 255)
colors.PaleTurquoise = color_str(175, 238, 238)
colors.Cyan = color_str(0, 255, 255)
colors.Aqua = color_str(0, 255, 255)
colors.DarkTurquoise = color_str(0, 206, 209)
colors.DarkSlateGray = color_str(47, 79, 79)
colors.DarkCyan = color_str(0, 139, 139)
colors.Teal = color_str(0, 128, 128)
colors.MediumTurquoise = color_str(72, 209, 204)
colors.LightSeaGreen = color_str(32, 178, 170)
colors.Turquoise = color_str(64, 224, 208)
colors.Auqamarin = color_str(127, 255, 170)
colors.MediumAquamarine = color_str(0, 250, 154)
colors.MediumSpringGreen = color_str(245, 255, 250)
colors.MintCream = color_str(0, 255, 127)
colors.SpringGreen = color_str(60, 179, 113)
colors.SeaGreen = color_str(46, 139, 87)
colors.Honeydew = color_str(240, 255, 240)
colors.LightGreen = color_str(144, 238, 144)
colors.PaleGreen = color_str(152, 251, 152)
colors.DarkSeaGreen = color_str(143, 188, 143)
colors.LimeGreen = color_str(50, 205, 50)
colors.Lime = color_str(0, 255, 0)
colors.ForestGreen = color_str(34, 139, 34)
colors.Green = color_str(0, 128, 0)
colors.DarkGreen = color_str(0, 100, 0)
colors.Chartreuse = color_str(127, 255, 0)
colors.LawnGreen = color_str(124, 252, 0)
colors.GreenYellow = color_str(173, 255, 47)
colors.OliveDrab = color_str(85, 107, 47)
colors.Beige = color_str(107, 142, 35)
colors.LightGoldenrodYellow = color_str(250, 250, 210)
colors.Ivory = color_str(255, 255, 240)
colors.LightYellow = color_str(255, 255, 224)
colors.Yellow = color_str(255, 255, 0)
colors.Olive = color_str(128, 128, 0)
colors.DarkKhaki = color_str(189, 183, 107)
colors.LemonChiffon = color_str(255, 250, 205)
colors.PaleGodenrod = color_str(238, 232, 170)
colors.Khaki = color_str(240, 230, 140)
colors.Gold = color_str(255, 215, 0)
colors.Cornislk = color_str(255, 248, 220)
colors.GoldEnrod = color_str(218, 165, 32)
colors.FloralWhite = color_str(255, 250, 240)
colors.OldLace = color_str(253, 245, 230)
colors.Wheat = color_str(245, 222, 179)
colors.Moccasin = color_str(255, 228, 181)
colors.Orange = color_str(255, 165, 0)
colors.PapayaWhip = color_str(255, 239, 213)
colors.BlanchedAlmond = color_str(255, 235, 205)
colors.NavajoWhite = color_str(255, 222, 173)
colors.AntiqueWhite = color_str(250, 235, 215)
colors.Tan = color_str(210, 180, 140)
colors.BrulyWood = color_str(222, 184, 135)
colors.Bisque = color_str(255, 228, 196)
colors.DarkOrange = color_str(255, 140, 0)
colors.Linen = color_str(250, 240, 230)
colors.Peru = color_str(205, 133, 63)
colors.PeachPuff = color_str(255, 218, 185)
colors.SandyBrown = color_str(244, 164, 96)
colors.Chocolate = color_str(210, 105, 30)
colors.SaddleBrown = color_str(139, 69, 19)
colors.SeaShell = color_str(255, 245, 238)
colors.Sienna = color_str(160, 82, 45)
colors.LightSalmon = color_str(255, 160, 122)
colors.Coral = color_str(255, 127, 80)
colors.OrangeRed = color_str(255, 69, 0)
colors.DarkSalmon = color_str(233, 150, 122)
colors.Tomato = color_str(255, 99, 71)
colors.MistyRose = color_str(255, 228, 225)
colors.Salmon = color_str(250, 128, 114)
colors.Snow = color_str(255, 250, 250)
colors.LightCoral = color_str(240, 128, 128)
colors.RosyBrown = color_str(188, 143, 143)
colors.IndianRed = color_str(205, 92, 92)
colors.Red = color_str(255, 0, 0)
colors.Brown = color_str(165, 42, 42)
colors.FireBrick = color_str(178, 34, 34)
colors.DarkRed = color_str(139, 0, 0)
colors.Maroon = color_str(128, 0, 0)
colors.White = color_str(255, 255, 255)
colors.WhiteSmoke = color_str(245, 245, 245)
colors.Gainsboro = color_str(220, 220, 220)
colors.LightGrey = color_str(211, 211, 211)
colors.Silver = color_str(192, 192, 192)
colors.DarkGray = color_str(169, 169, 169)
colors.Gray = color_str(128, 128, 128)
colors.DimGray = color_str(105, 105, 105)
colors.Black = color_str(0, 0, 0)
local concat = function(t)
  local s = ""
  for _, v in ipairs(t) do
    if type(v) == "function" then
      s = s .. v()
    else
      s = s .. tostring(v)
    end
  end
  return s
end
local safe_word = "==WDNMD=="
local a = function(...)
  local t = {
    ...
  }
  if #t == 1 and type(t[1]) == "string" then
    if colors[t[1]] then
      return function(...)
        local s = {
          ...
        }
        return function()
          if #s == 0 then
            return ""
          end
          local cons = {}
          s = concat(s)
          s = s:gsub("|C........", "")
          s = s:gsub("|R", "")
          local b = string.gsub(s, "|C.-|R", function(code)
            table.insert(cons, (code:gsub("|R", "")))
            return safe_word
          end)
          if #cons == 0 then
            return "|C" .. colors[t[1]] .. b .. "|R"
          end
          local c = string.split(b, safe_word)
          local str = "|C" .. colors[t[1]] .. (c[1] or "error")
          if #c == 1 then
            return str .. cons[1]
          end
          for i = 2, #c do
            str = str .. cons[i - 1] .. "|C" .. colors[t[1]] .. c[i]
          end
          return str .. "|R"
        end
      end
    elseif t[1] == "none" then
      return function(...)
        local s = {
          ...
        }
        return function()
          return concat(s)
        end
      end
    else
      log.error("未注册的颜色", t[1])
      return function(str)
        return function()
          return "|C" .. t[1] .. str .. "|R"
        end
      end
    end
  else
    return concat(t)
  end
end
CS = setmetatable({}, {
  __call = function(self, ...)
    return a(...)
  end,
  __index = function(self, k)
    return a(k)
  end
})

function color(r, g, b, a)
  a = a or 255
  return a * 16777216 + r * 65536 + g * 256 + b
end

function RGBtoHSV(R, G, B)
  local r1, g1, b1 = R / 255, G / 255, B / 255
  local H, S, V
  local max = math.max(r1, g1, b1)
  local min = math.min(r1, g1, b1)
  local delta = max - min
  if max == min then
    H = 0
  else
    if r1 == max then
      H = (g1 - b1) / delta % 6
    end
    if g1 == max then
      H = 2 + (b1 - r1) / delta
    end
    if b1 == max then
      H = 4 + (r1 - g1) / delta
    end
  end
  H = math.floor(0.5 + H * 60)
  if H < 0 then
    H = H + 360
  end
  V = math.floor(0.5 + max * 100)
  if max == 0 then
    S = 0
  else
    S = math.floor(0.5 + delta / max * 100)
  end
  return H, S, V
end

local func = {
  [0] = function(p, q, t, v)
    return v, t, p
  end,
  [1] = function(p, q, t, v)
    return q, v, p
  end,
  [2] = function(p, q, t, v)
    return p, v, t
  end,
  [3] = function(p, q, t, v)
    return p, q, v
  end,
  [4] = function(p, q, t, v)
    return t, p, v
  end,
  [5] = function(p, q, t, v)
    return v, p, q
  end
}

function RGBfromHSV(h, s, v)
  h = (h % 360 + 360) % 360
  s = s / 100
  v = v / 100
  local hi = math.floor(h / 60)
  local f = h / 60 - hi
  local p = v * (1 - s) * 255
  local q = v * (1 - f * s) * 255
  local t = v * (1 - s * (1 - f)) * 255
  local r, g, b = func[hi](p, q, t, v * 255)
  return math.floor(r + 0.5), math.floor(g + 0.5), math.floor(b + 0.5)
end
