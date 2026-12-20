
local jass = require("jass.common")
local math = math
local setmetatable = setmetatable
local table_insert = table.insert
local table_remove = table.remove
local ipairs = ipairs
local point = {}
setmetatable(point, point)
game.point_class = point
--对xyz坐标进行小数点后4位处理
function point:__tostring()
  return ("{%.4f, %.4f, %.4f}"):format(self:get())
end
local mt = {}
point.__index = mt
mt.type = "point"
mt[1] = 0
mt[2] = 0
mt[3] = 0
local height_loc = jass.Location(0, 0)

local function get_loc_z(x, y)
  if _G.GetLocZ then
    return _G.GetLocZ(x, y)
  end
  jass.MoveLocation(height_loc, x, y)
  return jass.GetLocationZ(height_loc)
end

--返回xyz坐标
function mt:get(getz)
  return self[1], self[2], getz and self:getZ() or self[3]
end
--返回xy坐标
function mt:getXY()
  return self[1], self[2]
end
--返回z坐标
function mt:getZ()
  return get_loc_z(self[1], self[2])
end
--获取点高度
function mt:get_high()
  return self:getZ()
end
--生成目标xyz坐标的点
function mt:copy()
  return game.point(self[1], self[2], self[3])
end
--转换点
function mt:get_point()
  return self
end
--移动点
function mt:move(dest)
  self[1], self[2], self[3] = dest:get()
end
--距离/角度
    --与单位的距离
function mt:distance(u)
  local x1, y1 = self:get()
  local x2, y2 = u:get_point():get()
  local x = x1 - x2
  local y = y1 - y2
  return math.sqrt(x * x + y * y)
end

    --与单位的角度
function mt:angle(u)
  local x1, y1 = self:get()
  local x2, y2 = u:get_point():get()
  return math.atan(y2 - y1, x2 - x1)
end
--获得一条直线上的一点
--	直线终点
--	直线长度
--	是否不超过终点
function mt:getLineDest(target, rng, flag)
  if flag and rng > self * target then
    return target
  end
  local angle = self / target
  return self - {angle, rng}
end
--获得地层高度
function mt:get_level()
  return jass.GetTerrainCliffLevel(self:get())
end
--动态阻挡(地面，空中)
local block_ground, block_air
--动态阻挡单元点列表
local block_points = {}

--添加阻挡
-- 边长x
-- 边长y
-- 是否阻挡空中
function mt:add_block(x, y, air)
  if not self.block_points then
    self.block_points = {}
    table_insert(block_points, self.block_points)
    block_points.new = true
  end
  if x == nil or x < 32 then
    x = 32
  end
  if y == nil or y < 32 then
    y = 32
  end
  local x0, y0 = self[1], self[2]
  for dx = -x / 2, x / 2, 32 do
    for dy = -y / 2, y / 2, 32 do
      local p = game.point(x0 + dx, y0 + dy)
      p.block_air = air
      table_insert(self.block_points, p)
    end
  end
end

function mt:is_alive()
  return false
end
--移除阻挡
function mt:remove_block()
  if self.block_points then
    for i, points in ipairs(block_points) do
      if self.block_points == points then
        table_remove(block_points, i)
        block_points.new = true
        return
      end
    end
    self.block_points = nil
  end
end

--获取阻挡
local get_block = function(path)
  if block_points.new then
    block_points.new = false
    if block_ground then
      block_ground:remove()
      block_ground = nil
    end
    if block_air then
      block_air:remove()
      block_air = nil
    end
    for _, points in ipairs(block_points) do
      for _, p in ipairs(points) do
        if p.block_air then
          if not block_air then
            block_air = game.region()
          end
          block_air = block_air + p
        end
        if not block_ground then
          block_ground = game.region()
        end
        block_ground = block_ground + p
      end
    end
  end
  if path then
    return block_air
  else
    return block_ground
  end
end
--阻挡

point.path_region = nil
local s1, s2 = jass.ConvertUnitState(1), jass.ConvertUnitState(2)

--是否无法通行
--	是否无视地面阻挡(飞行)
--	是否无视地图边界
local max_range = 10
function mt:is_block(path, super)
  local x, y = self:get()
  if not path then
    local p = game.point(x,y)
    local g = {}
    local r = game.rect.from(game.point(0,0),128,128)
    for index, it in game.selector():in_rect(r):add_filter(function (wp)
      return not wp.not_select
    end):of_item():ipairs() do
      table.insert(g,it)
      it:set_visible(false)
    end
    game.t_item:set_point(p)
    game.t_item:set_visible(false)
    local x1,y1 = game.t_item:get_point():get()
    local b = ( x1 - x ) * ( x1 - x ) + ( y1 - y ) * ( y1 - y ) <= (max_range * max_range) and not jass.IsTerrainPathable(x, y, s1)
    for i = 1, #g, 1 do
      local it = table.remove(g,1)
      if it then
        it:set_visible(true)
      end
    end
    if not b then
      return true
    end
    if point.path_region and self > point.path_region then
      return true
    end
  end
  if not super then
    if jass.IsTerrainPathable(x, y, s2) then
      return true
    end
    local block = get_block(path)
    if block and self > block then
      return true
    end
  end
  return false
end
--附近是否有阻挡
--	[采样范围]
--	[初始角度]
function mt:find_path(r, angle)
  local r = r or 0
  local angle = angle or 0
  local x0, y0 = self:get()
  if self:is_block() then
    return self
  end
  for r = 32, r, 32 do
    for angle = angle, angle + 315, 45 do
      local p = self - {angle, r}
      if p:is_block() then
        return p
      end
    end
  end
end
--在附近寻找一个可通行的点
--	[采样范围]
--	[初始角度]
--	[不包含当前位置]
function mt:findMoveablePoint(r, angle, other)
  local r = r or 512
  local angle = angle or 0
  local x0, y0 = self:get()
  if not other and not self:is_block() then
    return self
  end
  for r = math.min(r, 32), r, 32 do
    for angle = angle, angle + 315, 45 do
      local p = self - {angle, r}
      if not p:is_block() then
        return p
      end
    end
  end
end
function mt:getLineLastMoveablePoint(target, step)
  step = step or 16

  local total_distance = self * target
  local angle = self / target

  local last_point = self

  for dist = 0, total_distance, step do
    local p = self - {angle, dist}
    if p:is_block() then
      return last_point
    end
    last_point = p
  end

  return target
end
--创建特效在目标点
function mt:effect(data)
  local eff = game.point_effect(self, data)
  if data.time then
    game.wait_path("script\\game\\core\\point.lua:270")(data.time * 1000, function()
      if eff then
        eff:remove()
      end
    end)
  end
  return eff
end

--创建点特效ex版
function mt:effect_ex(data)
  data.point = self
  return game.effect_ex(data)
end

-- 生成从当前点到目标点的路径
function mt:to_point(data)
  local dest = data.type == "point" and data or data.dest
  if not dest then
    return function()
    end
  end
  local result = {}
  local dtx = dest[1] - self[1]
  local dty = dest[2] - self[2]
  local dtz = dest[3] - self[3]
  local distance = math.sqrt(dtx * dtx + dty * dty + dtz * dtz)
  local step_len, step
  if data.step_len then
    step = math.ceil(distance / data.step_len) + 1
    step_len = distance / (step - 1)
  elseif data.step then
    step = data.step
    step_len = distance / (data.step - 1)
  else
    step = 5
    step_len = distance / 4
  end
  dtx = dtx / step
  dty = dty / step
  dtz = dtz / step
  for i = 1, step do
    table.insert(result, game.point(self[1] + (i - 1) * dtx, self[2] + (i - 1) * dty, self[3] + (i - 1) * dtz))
  end
  local n = 0
  return function(t, v)
    n = n + 1
    return t[n]
  end, result
end
--移动点
    --按照直角坐标系移动(point + {x, y})
    --	@新点
function point:__add(data)
  return game.point(self[1] + data[1], self[2] + data[2], self[3] + (data[3] or 0))
end

    --按照极坐标系移动(point - {angle, distance})
    --	@新点
function point:__sub(data)
  local x, y, z = self:get()
  local angle, distance = data[1], data[2]
  return game.point(x + distance * math.cos(angle), y + distance * math.sin(angle), data[3] and data[3] + z or 0)
end

--求2个点的距离/方向
    --求距离(point * point)
function point:__mul(dest)
  local x1, y1 = self:get()
  local x2, y2 = dest:get()
  local x0, y0 = x1 - x2, y1 - y2
  return math.sqrt(x0 * x0 + y0 * y0)
end

    --求方向(point / point)
function point:__div(dest)
  local x1, y1 = self:get()
  local x2, y2 = dest:get()
  return math.atan(y2 - y1, x2 - x1)
end
--获取点
point.__call = mt.get


--创建一个点
--	game.point(x, y, z)
function game.point(x, y, z)
  return setmetatable({
    x,
    y,
    z
  }, point)
end
--公共点
point.dummy = jass.Location(0, 0)
return point
