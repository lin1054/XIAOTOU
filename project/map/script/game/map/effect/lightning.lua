
local jass = require("jass.common")
local dbg = require("jass.debug")
local math = math
local lightning = {}
setmetatable(lightning, lightning)

local group = {}
local mt = {}
lightning.__index = mt
--闪电效果模块
mt.type = "lightning"
mt.handle = jass.ConvertUnitState(0)
--开始
--过程
--目标
mt.start = nil
mt.present = nil
mt.target = nil
mt.oz1 = 0
mt.oz2 = 0
mt.follow_oz1 = false
mt.follow_oz2 = false
--Z轴偏移
mt.offset_z = true
mt.red = 100
mt.green = 100
mt.blue = 100
mt.alpha = 100
--可见
mt.is_visible = true
--保持可见
mt.keep_visible = false
mt.speed = 0
--是否删除
mt.isremove = 1
--移动时间速度
mt.movetimesspeed = 1
--加速度
mt.movetimesAcceleration = 0.1
--移动时间
mt.movetimes = 0
mt.on_move = nil
--设置颜色
function mt:setColor(red, green, blue)
  if self.handle == 0 then
    return
  end
  self.red, self.green, self.blue = red, green, blue
  if self.is_visible then
    jass.SetLightningColor(self.handle, math.min(self.red / 100, 1), math.min(self.green / 100, 1), math.min(self.blue / 100, 1), math.min(self.alpha / 100, 1))
  end
end
--设置透明度
function mt:setAlpha(alpha)
  if self.handle == 0 then
    return
  end
  self.alpha = math.max(alpha, 0)
  if self.is_visible then
    jass.SetLightningColor(self.handle, math.min(self.red / 100, 1), math.min(self.green / 100, 1), math.min(self.blue / 100, 1), math.min(self.alpha / 100, 1))
  end
end
--获取透明度
function mt:getAlpha()
  return self.alpha
end
--设置Z轴偏移
function mt:setOffZ(oz1, oz2)
  self.oz1 = oz1
  self.oz2 = oz2
  self:move()
end
--设置移动时间和加速度
function mt:setMoveTimes(movetimes, movetimesAcceleration)
  self.movetimesspeed = 1
  self.movetimesAcceleration = 0.1
  if movetimes then
    self.movetimes = movetimes
  end
  if movetimesAcceleration then
    self.movetimesAcceleration = movetimesAcceleration
  end
end
--检查可见性
function mt:check_visible()
  local visible = self.keep_visible or game.player.self:is_visible(self.start) or game.player.self:is_visible(self.target)
  if self.is_visible then
    if not visible then
      self.is_visible = false
      jass.SetLightningColor(self.handle, 0, 0, 0, 0)
    end
  elseif visible then
    self.is_visible = true
    jass.SetLightningColor(self.handle, math.min(self.red / 100, 1), math.min(self.green / 100, 1), math.min(self.blue / 100, 1), math.min(self.alpha / 100, 1))
  end
end
--闪电效果移动函数
function mt:move(start, target, oz1, oz2)
  if self.handle == 0 then
    return
  end
  if start then
    self.start = start
  end
  if target then
    self.target = target
  end
  if oz1 then
    self.oz1 = oz1
  end
  if oz2 then
    self.oz2 = oz2
  end
  if self.follow_oz1 then
    self.oz1 = self.follow_oz1 + self.start:get_high()
  end
  if self.follow_oz2 then
    self.oz2 = self.follow_oz2 + self.target:get_high()
  end
  if not self.present or 0 >= self:getAlpha() then
    self.present = self.target:get_point()
  end
  if self.movetimes > 1 then
    local d = self.present * self.target:get_point()
    self.movespeed = d / (self.movetimes * 1.0)
    self.present = self.present - {
      self.present / self.target:get_point(),
      self.movespeed
    }
    self.movetimes = self.movetimes - self.movetimesspeed
    self.movetimesspeed = self.movetimesspeed + self.movetimesAcceleration
  else
    self.present = self.target:get_point()
  end
  local data = {
    start = self.start:get_point(),
    target = self.present:get_point()
  }
  if self.on_move then
    self:on_move(data)
  end
  local x1, y1, z1 = data.start:get(self.offset_z)
  local x2, y2, z2 = data.target:get(self.offset_z)
  jass.MoveLightningEx(self.handle, false, x1, y1, z1 + self.oz1, x2, y2, z2 + self.oz2)
  self:check_visible()
end
--移动至目标点
function mt:move_point(start, target, oz1, oz2)
  local x1, y1, z1 = start:get(self.offset_z)
  local x2, y2, z2 = target:get(self.offset_z)
  jass.MoveLightningEx(self.handle, false, x1, y1, z1 + self.oz1, x2, y2, z2 + self.oz2)
end
--变换颜色
function mt:color()
  if self.speed ~= 0 then
    if self.alpha >= 100 then
      if self.speed > 0 then
        self.speed = 0
      end
      self:setAlpha(self.alpha + self.speed * 0.5)
    else
      self:setAlpha(self.alpha + self.speed)
    end
    if 0 >= self.alpha and self.isremove == 1 then
      self:remove()
    end
  end
end
--变换透明度
function mt:fade(speed, dont_remove)
  self.isremove = 1
  if dont_remove or 0 < speed then
    self.isremove = 0
  else
  end
  self.speed = speed
end
--删除闪电效果
function mt:remove()
  if self.removed then
    return
  end
  self.removed = true
  jass.DestroyLightning(self.handle)
  dbg.handle_unref(self.handle)
  self.handle = nil
  table.removeValue(group, self)
end
--名字
--开始点
--结束点
--起始高度
--结束高度
--创建闪电的方法
function game.lightning(name, start, target, oz1, oz2)
  local ln = setmetatable({}, lightning)
  ln.start = start
  ln.target = target
  if not oz1 and start.type == "unit" then
    oz1 = start:get_impactZ(0) + start:get_high()
    ln.follow_oz1 = start:get_impactZ(0)
  elseif not oz1 and (start.type == "effect" or start.type == "mover") then
    oz1 = 0 + start:get_high()
    ln.follow_oz1 = 0
  end
  if not oz2 and target.type == "unit" then
    oz2 = target:get_impactZ(0) + target:get_high()
    ln.follow_oz2 = target:get_impactZ(0)
  elseif not oz2 and (target.type == "effect" or target.type == "mover") then
    oz2 = 0 + target:get_high()
    ln.follow_oz2 = 0
  end
  ln.oz1 = oz1
  ln.oz2 = oz2
  local x1, y1, z1 = start:get_point():get()
  local x2, y2, z2 = target:get_point():get()
  ln.handle = jass.AddLightningEx(name, false, x1, y1, z1 + ln.oz1 + 3000, x2, y2, z2 + ln.oz2 + 3000)
  dbg.handle_ref(ln.handle)
  group[#group + 1] = ln
  ln:check_visible()
  return ln
end
--创建闪电的方法[高级版]
function game.lightning_ex(name, start, target, oz1, oz2)
  local ln = setmetatable({}, lightning)
  local x1, y1, z1, x2, y2, z2
  ln.start = start
  ln.target = target
  ln.oz1 = oz1
  ln.oz2 = oz2
  if type(start) == "unit" then
    x1, y1, z1 = start:get_point(true):get()
  else
    x1, y1, z1 = start:get()
  end
  if type(target) == "unit" then
    x2, y2, z2 = target:get_point(true):get()
  else
    x2, y2, z2 = target:get()
  end
  ln.handle = jass.AddLightningEx(name, false, x1, y1, z1 + ln.oz1 + 3000, x2, y2, z2 + ln.oz2 + 3000)
  dbg.handle_ref(ln.handle)
  return ln
end
--初始化模块
function lightning.init()
  lightning.group = group
end
--更新所有闪电对象状态
function lightning.update()
  for _, ln in ipairs(group) do
    ln:move()
    ln:color()
  end
end

return lightning
