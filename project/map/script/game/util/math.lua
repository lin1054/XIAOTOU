
local math = math
local jass = require("jass.common")
local deg = math.deg(1)
local rad = math.rad(1)
local sin = jass.Sin

function math.sin(r)
  return sin(r * rad)
end

local cos = jass.Cos

function math.cos(r)
  return cos(r * rad)
end

local tan = jass.Tan

function math.tan(r)
  return tan(r * rad)
end

local asin = jass.Asin

function math.asin(v)
  return asin(v) * deg
end

local acos = jass.Acos

function math.acos(v)
  return acos(v) * deg
end

local atan = jass.Atan2

function math.atan(v1, v2)
  return atan(v1, v2) * deg
end

function math.angle(r1, r2)
  local r = (r1 - r2) % 360
  if 180 <= r then
    return 360 - r, 1
  else
    return r, -1
  end
end

function math.range(m, min, max)
  return math.min(math.max(m, min or m), max or m)
end

local sp = string.pack
local sup = string.unpack

function math.n2i(v)
  return (sup("I8", sp("n", v)))
end

function math.i2n(v)
  return (sup("n", sp("I8", v)))
end

function math.round(v)
  return math.floor(v + 0.5)
end

function math.f1(v)
  return math.floor(v * 10 + 0.5) / 10
end

function math.f2(v)
  return math.floor(v * 100 + 0.5) / 100
end

function math.f3(v)
  return math.floor(v * 1000 + 0.5) / 1000
end

function math.f4(v)
  return math.floor(v * 10000 + 0.5) / 10000
end

function math.get_bit(int, loc)
  int = math.tointeger(int)
  if not int then
    return 0
  end
  return int >> loc - 1 & 1
end

-- 线性插值
function math.lerp(v1, v2, t)
	return v1 + t * (v2 - v1)
end


--求A朝向B的角度 使用场景 空中A求地面B角度
function table.AaskB(point,point2)
  local A = point
  local B = point2
  local px = B[2] - A[2]
  local py = B[1] - A[1]
  local pz = B[3] - A[3]
  return math.atan(pz, math.sqrt(px * px + py * py))
end

--返回一个数的符号（正数返回 1，负数返回 -1，零返回 0）
function table.sign(x)
  if x > 0 then
      return 1
  elseif x < 0 then
      return -1
  else
      return 0
  end
end

--返回一个数的符号（正数返回 1，负数返回 -1，零返回 0）
function table.atan2(x,y)
  local pi = 3.14159
  if x > 0 then
      return math.atan(y / x) -- 第一和第四象限
  elseif x < 0 then
      if y >= 0 then
          return math.atan(y / x) + pi -- 第二象限
      else
          return math.atan(y / x) - pi -- 第三象限
      end
  else -- dx == 0
      if y > 0 then
          return pi / 2 -- 正北方向
      elseif y < 0 then
          return -pi / 2 -- 正南方向
      else
          return 0 -- 同一点，方向为 0
      end
  end
end

-- 定义贝塞尔曲线函数（支持三维） 插值（0~1） 起点 控制点 终点
function table.bezier_curve(t, p0, p1, p2)
  -- 二次贝塞尔曲线公式
  local x = (1 - t)^2 * p0[1] + 2 * (1 - t) * t * p1[1] + t^2 * p2[1]
  local y = (1 - t)^2 * p0[2] + 2 * (1 - t) * t * p1[2] + t^2 * p2[2]
  local z = (1 - t)^2 * p0[3] + 2 * (1 - t) * t * p1[3] + t^2 * p2[3]
  return game.point(x, y, z)
end