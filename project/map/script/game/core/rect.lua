local jass = require("jass.common")
local rect = {}
setmetatable(rect, rect)
game.rect = rect
local mt = {}
mt.type = "rect"
mt.minx = 0
mt.miny = 0
mt.maxx = 0
mt.maxy = 0
--对xyz坐标进行小数点后4位处理
function rect:__tostring()
  return ("Rect(%.1f,%.1f,%.1f,%.1f)"):format(self.minx, self.miny, self.maxx, self.maxy)
end
--获取左下xy和右上xy坐标
function mt:get()
  return self.minx, self.miny, self.maxx, self.maxy
end
--返回矩形区域的中心点
function mt:get_point()
  return game.point((self.minx + self.maxx) / 2, (self.miny + self.maxy) / 2)
end
--随机返回一个矩形内的随机点坐标 可传入随机数对象
function mt:rand_point(rnd)
  rnd = rnd or game.rnd.create("rect")
  return game.point(rnd() * (self.maxx - self.minx) + self.minx, rnd() * (self.maxy - self.miny) + self.miny)
end
function mt:rand_point_2()
  local p
  while true do
    p = self:rand_point()
    if not p:is_block() then
      break
    end
  end
  
  return p
end
--计算并返回矩形的面积
function mt:get_area()
  return (self.maxx - self.minx) * (self.maxy - self.miny)
end
local math_abs = math.abs
function mt:is_contain_in_rect(xy,angle,len,width,pos)
  local start = xy
    local target = start - {
      angle,
      len
    }
    local x1, y1 = start()
    local x2, y2 = target()
    local a, b = y1 - y2, x2 - x1
    local c = -a * x1 - b * y1
    local l = (a * a + b * b) ^ 0.5
    local w = width / 2
    local r = len / 2
    local x, y = (x1 + x2) / 2, (y1 + y2) / 2
    local p = game.point(x, y)
    local ux, uy = pos:get()
    local col = 0
    if math.sqrt((ux - x) * (ux - x) + (uy - y) * (uy - y)) <= r + col then
      local d = math_abs(a * ux + b * uy + c) / l
      if d <= w + col then
        return true
      end
    end
end
--检查目标xy坐标是否在某个矩形内
function mt:is_contain(p)
  return self.minx < p[1] and self.miny < p[2] and self.maxx > p[1] and self.maxy > p[2]
end

rect.__index = mt
--创建矩形在目标坐标
function rect.create(minx, miny, maxx, maxy)
  if maxx < minx then
    minx, maxx = maxx, minx
  end
  if maxy < miny then
    miny, maxy = maxy, miny
  end
  return setmetatable({
    minx = minx,
    miny = miny,
    maxx = maxx,
    maxy = maxy
  }, rect)
end
--通过中心点 宽度 高度创建矩形区域
function rect.from(center_point, width, height)
  local x, y = center_point:get_point():get()
  local minx = x - width / 2
  local miny = y - height / 2
  local maxx = x + width / 2
  local maxy = y + height / 2
  return rect.create(minx, miny, maxx, maxy)
end
--实现矩形的平移效果 即将矩形的每个边界值与另一个矩形的对应边界值相加
function rect:__add(dest)
  local minx0, miny0, maxx0, maxy0 = self:get()
  local minx1, miny1, maxx1, maxy1 = table.unpack(dest)
  return rect.create(minx0 + minx1, miny0 + miny1, maxx0 + maxx1, maxy0 + maxy1)
end

rect.j_rects = {}
--将全局变量中的矩形区域保存在表中？
function rect.j_rect(name)
  if type(name) ~= "string" then
    return name
  end
  if not rect.j_rects[name] then
    local jRect = jass["gg_rct_" .. name]
    rect.j_rects[name] = rect.create(jass.GetRectMinX(jRect), jass.GetRectMinY(jRect), jass.GetRectMaxX(jRect), jass.GetRectMaxY(jRect))
  end
  return rect.j_rects[name]
end

--在指定的矩形区域 (rect) 中寻找最大的可生成区域
function mt.get_spawnable_rect(rect)
  local step = 16
  local x1, y1, x2, y2 = rect.minx, rect.miny, rect.maxx, rect.maxy
  if step > x2 - x1 or step > y2 - y1 then
    return
  end
  x1, y1, x2, y2 = x1 // step, y1 // step, x2 // step, y2 // step
  local bx, by = x1, y1
  x2 = x2 - x1
  x1 = 0
  y2 = y2 - y1
  y1 = 0
  --判断该位置是否有阻挡
  local is_block = function(x, y)
    return game.point((x + bx) * step + step / 2, (y + by) * step + step / 2):is_block(false, false)
  end
  --根据坐标生成new矩形区域
  local showrect = function(x1, y1, x2, y2)
    return game.rect.create((x1 + bx) * step + step / 2, (y1 + by) * step + step / 2, (x2 + bx) * step + step / 2, (y2 + by) * step + step / 2)
  end
  local maxarea = 0
  local cols = x2 + 1
  local left_less_min = {}
  local right_less_min = {}
  for i = 0, cols - 1 do
    left_less_min[i] = -1
  end
  for i = 0, cols - 1 do
    right_less_min[i] = cols
  end
  local heights = {}
  for i = 0, cols - 1 do
    heights[i] = 0
  end
  local mincol, maxcol, minrow, maxrow = cols - 1, 0, y2 - 1, 0
  local rect
  for row = 0, y2 - 1 do
    for col = 0, cols - 1 do
      if not is_block(col, row) then
        heights[col] = heights[col] + 1
      else
        heights[col] = 0
      end
    end
    local boundary = -1
    for col = 0, cols - 1 do
      if not is_block(col, row) then
        left_less_min[col] = math.max(left_less_min[col], boundary)
      else
        left_less_min[col] = -1
        boundary = col
      end
    end
    boundary = cols
    for col = cols - 1, 0, -1 do
      if not is_block(col, row) then
        right_less_min[col] = math.min(right_less_min[col], boundary)
      else
        right_less_min[col] = cols
        boundary = col
      end
    end
    for col = cols - 1, 0, -1 do
      local area = (right_less_min[col] - left_less_min[col] - 1) * heights[col]
      local l = maxarea
      maxarea = math.max(maxarea, area)
      if l ~= maxarea then
        rect = {
          left_less_min[col],
          row - heights[col] + 1,
          right_less_min[col],
          row + 1
        }
      end
    end
  end
  if not rect then
    return
  end
  return showrect(table.unpack(rect))
end

rect.j_points = {}

function rect.j_point(name)
  if not rect.j_points[name] then
    local jRect = jass["gg_rct_" .. name]
    rect.j_points[name] = game.point(jass.GetRectCenterX(jRect), jass.GetRectCenterY(jRect))
  end
  return rect.j_points[name]
end

function rect.j_temp(rct)
  jass.SetRect(rect.dummy, rct:get())
  return rect.dummy
end
--初始化相关设置
function rect.init()
  --创建完整地图最大矩形
  local mr = GetWorldBounds()
  rect.map = rect.create(jass.GetRectMinX(mr), jass.GetRectMinY(mr), jass.GetRectMaxX(mr), jass.GetRectMaxY(mr))
  log("自动注册地图范围", rect.map)
  RemoveRect(mr)
  --调整摄像机边界
  rect.reset_camera()
  --初始化一个默认的矩形区域
  rect.dummy = jass.Rect(0, 0, 0, 0)
end
--根据地图的边界和相机的边距设置摄像机的边界。确保摄像机的视野包含地图范围，并留出边距
function rect.reset_camera()
  jass.SetCameraBounds(rect.map.minx + jass.GetCameraMargin(CAMERA_MARGIN_LEFT), rect.map.miny + jass.GetCameraMargin(CAMERA_MARGIN_BOTTOM), rect.map.maxx - jass.GetCameraMargin(CAMERA_MARGIN_RIGHT), rect.map.maxy - jass.GetCameraMargin(CAMERA_MARGIN_TOP), rect.map.minx + jass.GetCameraMargin(CAMERA_MARGIN_LEFT), rect.map.maxy - jass.GetCameraMargin(CAMERA_MARGIN_TOP), rect.map.maxx - jass.GetCameraMargin(CAMERA_MARGIN_RIGHT), rect.map.miny + jass.GetCameraMargin(CAMERA_MARGIN_BOTTOM))
end

return rect
