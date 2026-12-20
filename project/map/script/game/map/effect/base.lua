
local jass = require("jass.common")
local japi = require("jass.japi")
local dbg = require("jass.debug")
local point = require("game.core.point")
local math = math
local effect = {}
setmetatable(effect, effect)
local mt = {}
effect.__index = mt
mt.type = "effect"
mt.handle = jass.ConvertUnitState(0)
mt.model = ""
mt.unit = nil
mt.socket = "origin"
mt.point = nil

function effect:__tostring()
  return "特效" .. tostring(self.handle) .. " model:" .. (self.real_model or self.model)
end

--设置特效持续时间
function mt:set_time(time, immediately)
  if self.life_timer then
    self.life_timer:remove()
    self.life_timer = nil
  end
  self.life_timer = game.wait_path("script\\game\\map\\effect\\base.lua:53")(time * 1000, function()
    self:remove(immediately)
  end)
end

--基于目标点位置创建特效 并控制他们的xyz
local point_effect_simple = function(self, point)
  self.point = point
  self.handle = jass.AddSpecialEffect(self.model, point:get())
  --设置xyz角度
  function self:set_rotate(x, y, z)
    japi.EXEffectMatRotateX(self.handle, x)
    japi.EXEffectMatRotateY(self.handle, y)
    japi.EXEffectMatRotateZ(self.handle, z)
  end

  --原有xyz角度基础上添加xyz角度
  function self:add_rotate(x, y, z)
    self.rotate[1] = self.rotate[1] + x
    self.rotate[2] = self.rotate[2] + y
    self.rotate[3] = self.rotate[3] + z
    japi.EXEffectMatRotateX(self.handle, self.rotate[1])
    japi.EXEffectMatRotateY(self.handle, self.rotate[2])
    japi.EXEffectMatRotateZ(self.handle, self.rotate[3])
  end

  --设置大小
  function self:set_size(size)
    japi.EXSetEffectSize(self.handle, size)
  end

  --设置高度
  function self:set_height(h)
    self.high = h
    japi.EXSetEffectZ(self.handle, h + self.point:getZ())
  end

  --设置特效坐标
  function self:set_point(loc)
    japi.EXSetEffectXY(self.handle, loc[1], loc[2])
    if loc[3] then
      self:set_height(loc[3])
    end
  end

  local to_argb = function(a, r, g, b)
    return math.floor(0.5 + a * 2.55) * 16777216 + math.floor(0.5 + r * 2.55) * 65536 + math.floor(0.5 + g * 2.55) * 256 + math.floor(0.5 + b * 2.55)
  end
  --设置特效rgb透明[采用百数]
  function self:setColor(red, green, blue, alpha)
    self.red, self.green, self.blue = red, green, blue
    self.alpha = alpha or self.alpha
    if not self.red then
      self.red =100
    end
    if not self.green then
      self.green =100
    end
    if not self.blue then
      self.blue =100
    end
    if not self.alpha then
      self.alpha =100
    end
    japi.EXSetEffectColor(self.handle, to_argb(self.alpha, self.red, self.green, self.blue))
  end

--最后一秒会强制锁定至RGB2的颜色和透明
--调透明/颜色时会单独获取到当前特效的颜色/透明 若需要自定义进行设置请先预设好颜色/透明在进行过渡
--RGB颜色过渡[采用百数]结束时间 间隔 mode为模式(1=全部 2=颜色 3=透明)
function mt:tranformColor(overtime,interval,r,g,b,alpha,r2,g2,b2,alpha2,mode)
  local steps =math.floor(overtime/interval)
  local step = 0
  local time = (interval*1000)
  if not overtime or not interval then
    print("特效颜色过渡没有传入结束时间或者没有传入间隔")
    return
  end
  local rDiff = (r2 - r) / steps
  local gDiff = (g2 - g) / steps
  local bDiff = (b2 - b) / steps
  local alphaDiff = (alpha2 - alpha) / steps

  --确保不会超100和0
  local clamp = function(value, min, max)
    return math.max(min, math.min(value, max))
  end

  game.loop(time,function (ti)
    if step < steps then
      step = step + 1

      -- 根据模式调整颜色或透明度
      local newR, newG, newB, newAlpha = r, g, b, alpha

      if mode == 1 or mode == 2 then
        newR = clamp(r + rDiff * step, 0, 100)
        newG = clamp(g + gDiff * step, 0, 100)
        newB = clamp(b + bDiff * step, 0, 100)
      else
        newR = self.red
        newG = self.green
        newB = self.blue
      end

      if mode == 1 or mode == 3 then
        newAlpha = clamp(alpha + alphaDiff * step, 0, 100)
      else
        newAlpha = self.alpha
      end
      --更新颜色
      self:setColor(newR, newG, newB,newAlpha)
    else
      -- 最后一帧设置最终颜色
      self:setColor(r2, g2, b2,alpha2)
      ti:remove()
    end
  end)
end

  --设置特效动画播放速度
  function self:set_speed(spd)
    japi.EXSetEffectSpeed(self.handle, spd)
  end

--设置特效的动作播放 ani含字符串或数字索引  link_name为动画附加名
function self:set_animation(ani, link_name)
  if type(ani) == "string" then
    japi.EXPlayEffectAnimation(self.handle,ani,link_name or "")
  else
    japi.EXSetEffectAnimation(self.handle, ani)
  end
end

  --添加特效缩放
  function self:add_scale(scale)
    self.scale = scale
    japi.EXEffectMatScale(self.handle, self.scale[1], self.scale[2], self.scale[3])
  end

  --初始化相关设置
  if self.scale then
    self:add_scale(self.scale)
  end
  if self.rotate then
    self:set_rotate(self.rotate[1], self.rotate[2], self.rotate[3])
  else
    self.rotate = {
      0,
      0,
      0
    }
  end
  if self.angle then
    self:set_rotate(0, 0, self.angle)
  else
    self.rotate = {
      0,
      0,
      0
    }
  end
  if self.size and self.size ~= 1 then
    self:set_size(self.size)
  else
    self.size = 1
  end
  if self.high then
    self:set_height(self.high)
  else
    self.high = 0
  end
  if self.red or self.green or self.blue or self.alpha then
    self:setColor(self.red,self.green,self.blue,self.alpha)
  end
  if self.speed and self.speed ~= 0 then
    self:set_speed(self.speed)
  else
    self.speed = 1
  end
  return setmetatable(self, effect)
end
--创建绑定特效到单位[简单]
local unit_effect_simple = function(self, unit)
  self.unit = unit
  self.handle = jass.AddSpecialEffectTarget(self.model, unit.handle, self.socket or "origin")
  return setmetatable(self, effect)
end
--创建特效到目标点[复杂]
local point_effect_ex = function(self, point)
  self.point = point
  japi.EXSetUnitString(war3.string2id(effect.UNIT_ID), 13, self.model)
  self.dummy = game.player[16]:create_dummy(effect.UNIT_ID, point, self.angle or 270)
  self.dummy.model = self.model
  if self.size then
    self.dummy:set_size(self.size)
  end
  if self.height then
    self.dummy:set_high(self.height)
  end
  if self.speed then
    self.dummy:set_animation_speed(self.speed)
  end
  if self.alpha then
    self.dummy:setAlpha(self.alpha)
  end
  if self.animation then
    self._has_animation = true
    self.dummy:set_animation(self.animation)
  else
    self.dummy:set_animation("birth")
  end

  function self:kill()
    if not self._has_animation then
      self.dummy:set_animation("death")
    end
    self.dummy:kill()
    self.removed = true
    if self.unit and self.unit._effect_list then
      for i, v in ipairs(self.unit._effect_list) do
        if v == self then
          table.remove(self.unit._effect_list, i)
          break
        end
      end
    end
  end

  --删除特效相关关联
  function self:remove()
    if self.remove_timer then
      self.remove_timer:remove()
      self.remove_timer = nil
    end
    self.dummy:remove()
    self.removed = true
    if self.unit and self.unit._effect_list then
      for i, v in ipairs(self.unit._effect_list) do
        if v == self then
          table.remove(self.unit._effect_list, i)
          break
        end
      end
    end
  end

  if self.time then
    self.remove_timer = game.timer_path("script\\game\\map\\effect\\base.lua:207")(self.time * 1000, 1, function()
      if self then
        self:remove()
      end
    end)
  end
  return setmetatable(self, effect)
end
--创建绑定特效到单位[复杂]
local unit_effect_ex = function(self, unit)
  self.unit = unit
  point_effect_ex(self, unit:get_point())
  local mover = unit:follow({
    mover = self.dummy,
    skill = false
  })
  self.mover = mover
  return self
end
--角度
--大小
--高度
--特效速度
--特效RGB
--单位混合时间？
--创建绑定特效到点[中等-自带立刻删除]
local point_effect_elevation = function(self, point)
  self.point = point
  local angle, elevation
  if type(self.angle) == "table" then
    angle, elevation = self.angle[1], self.angle[2]
  else
    angle = self.angle
  end
  self.dummy = game.player[16]:create_dummy(effect.UNIT_ID1, point, angle or 270)
  if self.size then
    self.dummy:set_size(self.size)
  end
  if self.height then
    self.dummy:set_high(self.height)
  end
  if self.speed then
    self.dummy:set_animation_speed(self.speed)
  end
  if self.alpha then
    self.dummy:setAlpha(self.alpha)
  end
  if elevation then
    jass.SetUnitBlendTime(self.dummy.handle, 0)
    local r = math.floor(elevation % 360 / 3.6)
    self.dummy:set_animation(r)
  end
  self.effect = self.dummy:add_effect("origin", self.model)
  --新建后快速杀死
  function self:kill()
    self.effect:remove()
    self.dummy:kill()
    self.removed = true
    if self.unit and self.unit._effect_list then
      for i, v in ipairs(self.unit._effect_list) do
        if v == self then
          table.remove(self.unit._effect_list, i)
          break
        end
      end
    end
  end
--移除相关代码关联
  function self:remove()
    if self.remove_timer then
      self.remove_timer:remove()
      self.remove_timer = nil
    end
    self.dummy:remove()
    self.removed = true
    if self.unit and self.unit._effect_list then
      for i, v in ipairs(self.unit._effect_list) do
        if v == self then
          table.remove(self.unit._effect_list, i)
          break
        end
      end
    end
  end

  if self.time then
    self.remove_timer = game.timer_path("script\\game\\map\\effect\\base.lua:291")(self.time * 1000, 1, function()
      if self then
        self:remove()
      end
    end)
  end
  return self
end

--创建绑定特效到单位[中等-自带立刻删除]
local unit_effect_elevation = function(self, unit)
  self.unit = unit
  point_effect_elevation(self, unit:get_point())
  self.mover = unit:follow({
    mover = self.dummy,
    skill = false
  })
  return self
end
--函数创建特效到目标点
function game.point_effect(point, data)
  if not data then
    data = point
    if not data.point then
      log.error("特效没有指定位置")
      return
    end
    point = data.point
  end
  if not data.point then
    data.point = point
  end
  do return game.effect_ex(data) end
  local new_data = setmetatable({}, {__index = data})
  if data.speed or data.size or data.height or data.angle or data.alpha or data.animation then
    if data.angle and type(data.angle) == "table" then
      return point_effect_elevation(new_data, point)
    else
      return point_effect_ex(new_data, point)
    end
  else
    new_data.point = point
    local effect = game.effect_ex(new_data)
    return effect
  end
end

function game.effect_ex(data)
  local new_data = setmetatable({}, {__index = data})
  local effect = point_effect_simple(new_data, data.point)
  if data.time then
    data.remove_timer = game.timer_path("script\\game\\map\\effect\\base.lua:350")(data.time * 1000, 1, function()
      if effect then
        effect:remove()
      end
    end)
  end
  return effect
end

function game.unit_effect(unit, data)
  local effect
  local new_data = setmetatable({}, {__index = data})
  if data.speed or data.size or data.height or data.angle or data.alpha or data.animation then
    if not new_data.origin_size then
      new_data.size = (new_data.size or 1) * (tonumber(unit:get_slk("modelScale")) or 1)
    end
    if data.angle and type(data.angle) == "table" then
      effect = unit_effect_elevation(new_data, unit)
    else
      effect = unit_effect_ex(new_data, unit)
    end
  else
    effect = unit_effect_simple(new_data, unit)
  end
  if not unit._effect_list then
    unit._effect_list = {}
  end
  table.insert(unit._effect_list, effect)
  if data.time then
    data.remove_timer = game.timer_path("script\\game\\map\\effect\\base.lua:381")(data.time * 1000, 1, function()
      if effect then
        effect:remove()
      end
    end)
  end
  return effect
end

function point.__index:add_effect(model,b)
  local j_eff = jass.AddSpecialEffect(model, self:get())
  local eff = setmetatable({handle = j_eff}, effect)
  eff.model = model
  eff.point = self
  return eff
end

function mt:set_animation(name)
  if self.dummy then
    self._has_animation = true
    self.dummy:set_animation(name)
  end
end

function mt:set_size(size)
  if self.dummy then
    self.dummy:set_size(size)
  end
end

function mt:set_speed(speed)
  if self.dummy then
    self.dummy:set_animation_speed(speed)
  end
end

function mt:set_height(height)
  if self.dummy then
    self.dummy:set_high(height)
  end
end

function mt:set_alpha(alpha)
  if self.dummy then
    self.dummy:setAlpha(alpha)
  end
end
function mt:add_effect(v,m)
  local j_eff = jass.AddSpecialEffect(m, 0,0)
  japi.BindEffect(self.handle, v, j_eff)
  local eff = setmetatable({handle = j_eff}, effect)
  eff.model = m
  eff.point = self
  eff.immediate_remove=true
  return eff
end
function mt:remove()
  if self.remove_timer then
    self.remove_timer:remove()
    self.remove_timer = nil
  end
  if self.follow_timer then
    self.follow_timer:remove()
    self.follow_timer = nil
  end
  if self.removed then
    return
  end
  game.instance:event_notify("特效-移除", self)
  if self.immediate_remove and self.socket then
    japi.UnBindEffect(self.handle)
  end
  if self.immediate_remove then
    japi.EXSetEffectVisible(self.handle, false)
  end
  if self.UnitEffectData then
    if self.UnitEffectData[self.socket .. self.model].num > 1 then
      self.UnitEffectData[self.socket .. self.model].num = self.UnitEffectData[self.socket .. self.model].num - 1
    else
      self.UnitEffectData[self.socket .. self.model] = nil
      jass.DestroyEffect(self.handle)
      self.handle = nil
    end
  else
    jass.DestroyEffect(self.handle)
    self.handle = nil
  end
  self.removed = true
  if self.unit and self.unit._effect_list then
    for i, v in ipairs(self.unit._effect_list) do
      if v == self then
        table.remove(self.unit._effect_list, i)
        break
      end
    end
  end
end

function mt:kill()
  return self:remove()
end

mt._is_show = true
--特效是否可见
function mt:is_show()
  return self._is_show
end
--特效隐藏
function mt:hide()
  self._is_show = false
  japi.EXSetEffectVisible(self.handle, false)
end
--特效显示
function mt:show()
  self._is_show = true
  japi.EXSetEffectVisible(self.handle, true)
end

function game.effect(where, model, face, size, attachment, height)
  local angle
  if type(face) == "table" then
    angle = face[2]
    face = face[1]
  end
  local u
  if angle and angle ~= 0 then
    u = game.player[16]:create_dummy(effect.UNIT_ID1, where, face or 270)
  else
    u = game.player[16]:create_dummy(effect.UNIT_ID2, where, face or 270)
  end
  local self = u:add_effect(attachment or "chest", model)
  self.unit = u
  u:set_size(size or 1)
  if angle and angle ~= 0 then
    jass.SetUnitBlendTime(u.handle, 0)
    local r = math.floor(angle % 360 / 3.6)
    u:set_animation(r)
  end
  self.unit:set_high(height or 0)

  function self:remove()
    effect.remove(self)
    self.unit:kill()
  end

  return self
end

function game.effect_time(time, where, model, face, size, attachment)
  local angle
  if type(face) == "table" then
    angle = face[2]
    face = face[1]
  end
  local u
  if angle and angle ~= 0 then
    u = game.player[16]:create_dummy(effect.UNIT_ID1, where, face or 270)
  else
    u = game.player[16]:create_dummy(effect.UNIT_ID2, where, face or 270)
  end
  local self = u:add_effect(attachment or "chest", model)
  self.unit = u
  u:set_size(size or 1)
  if angle and angle ~= 0 then
    jass.SetUnitBlendTime(u.handle, 0)
    local r = math.floor(angle % 360 / 3.6)
    u:set_animation(r)
  end

  function self:remove()
    effect.remove(self)
    self.unit:kill()
  end

  u:wait_path("script\\game\\map\\effect\\base.lua:560")(time * 1000, function()
    if self then
      self:remove()
    end
  end)
  return self
end
--初始化
function effect.init()
  effect.UNIT_ID1 = "e001"
  effect.UNIT_ID2 = "e00P"
  effect.UNIT_ID = "e00R"
end

game.effect_class = effect
return effect
