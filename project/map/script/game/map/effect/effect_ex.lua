
local effect_class = require("game.map.effect.base")
local rect = require("game.core.rect")
local dbg = require("jass.debug")
local jass = require("jass.common")
local japi = require("jass.japi")
local math_floor = math.floor
local math_abs = math.abs
local rnd = game.rnd.create("特效")
local mt = {}
setmetatable(mt, mt)
mt.__index = effect_class
local gc_handles = {}
local _gc = function(self)
  if not self.removed and not self.remove_timer then
    log.warn("特效泄露:", self.name, " | ", self.real_model or self.model)
    game.instance:event_notify("客户端-主动上报信息", "特效泄露:" .. tostring(self.name) .. " | " .. (self.real_model or self.model), true)
    self:hide()
    gc_handles[#gc_handles + 1] = self.handle
  end
end
game.instance:event_path("script\\game\\map\\effect\\effect_ex.lua:23")("游戏-内存GC")(function(trg)
  if 0 < #gc_handles then
    for i = 1, #gc_handles do
      local handle = gc_handles[i]
      if handle then
        jass.DestroyEffect(handle)
      end
    end
    gc_handles = {}
  end
end)
game.handle2modle_info = {}
effect_class.__gc = _gc
local effect_ex = mt
effect_ex.__gc = _gc

function mt:__tostring()
  return "特效" .. tostring(self.handle) .. " model:" .. (self.real_model or self.model)
end

function mt:get_name()
  return "特效" .. tostring(self.handle)
end

function mt:set_point(loc, not_update, high)
  self.point = loc
  japi.EXSetEffectXY(self.handle, loc[1], loc[2])
  japi.EXSetEffectZ(self.handle, (high or loc[3] or 0) + loc:getZ())
end
--该方法不会修改特效的Z轴位置
function mt:set_point2(loc, not_update, high)
  self.point = loc
  japi.EXSetEffectXY(self.handle, loc[1], loc[2])
end

function mt:get_point()
  if self.removed then
    return self.last_point
  end
  local x = japi.EXGetEffectX(self.handle)
  local y = japi.EXGetEffectY(self.handle)
  local z = self.high
  return game.point(x, y, z)
end

function mt:set_high(h)
  self:set_height(h)
end

function mt:get_high()
  return self:get_height()
end

function mt:add_high(h)
  self:set_high(self:get_high() + h)
end

function mt:set_height(h)
  self.high = h or 0
  japi.EXSetEffectZ(self.handle, self.point:getZ() + self.high)
end

function mt:get_height()
  return self.high
end

function mt:set_rotate(x, y, z)
  japi.EXEffectMatRotateX(self.handle, x - self.rotate[1])
  japi.EXEffectMatRotateY(self.handle, y - self.rotate[2])
  japi.EXEffectMatRotateZ(self.handle, z - self.rotate[3])
  self.rotate[1] = x
  self.rotate[2] = y
  self.rotate[3] = z
end

function mt:set_rotate_world(x, y, z)
  japi.EXEffectMatRotateZ(self.handle, -self.rotate[3])
  japi.EXEffectMatRotateY(self.handle, -self.rotate[2])
  japi.EXEffectMatRotateX(self.handle, -self.rotate[1])
  self.rotate[1] = x or self.rotate[1]
  self.rotate[2] = y or self.rotate[2]
  self.rotate[3] = z or self.rotate[3]
  japi.EXEffectMatRotateX(self.handle, self.rotate[1])
  japi.EXEffectMatRotateY(self.handle, self.rotate[2])
  japi.EXEffectMatRotateZ(self.handle, self.rotate[3])
end


mt.red = 100
mt.green = 100
mt.blue = 100
mt.alpha = 100
local to_argb = function(a, r, g, b)
  return math.floor(0.5 + a * 2.55) * 16777216 + math.floor(0.5 + r * 2.55) * 65536 + math.floor(0.5 + g * 2.55) * 256 + math.floor(0.5 + b * 2.55)
end
--设置特效rgb透明
function mt:setColor(red, green, blue, alpha)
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
--设置特效已有RGB
function mt:set_color_2(red, green, blue, alpha)
  self.red = self.red * (red or 1)
  self.green = self.green * (green or 1)
  self.blue = self.blue * (blue or 1)
  self.alpha = self.alpha * (alpha or 1)
  japi.EXSetEffectColor(self.handle, to_argb(self.alpha, self.red, self.green, self.blue))
end
--设置特效透明度
function mt:setAlpha(alpha)
  self.alpha = alpha
  japi.EXSetEffectColor(self.handle, to_argb(self.alpha, self.red, self.green, self.blue))
end
--获取特效透明度
function mt:getAlpha()
  return self.alpha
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
--原有xyz角度基础上增加xyz
function mt:add_rotate(x, y, z)
  self.rotate[1] = self.rotate[1] + x
  self.rotate[2] = self.rotate[2] + y
  self.rotate[3] = self.rotate[3] + z
  japi.EXEffectMatRotateX(self.handle, x)
  japi.EXEffectMatRotateY(self.handle, y)
  japi.EXEffectMatRotateZ(self.handle, z)
end
--设置xyz角度
function mt:set_rotate_ex(x, y, z)
  japi.EXEffectMatRotateX(self.handle, x)
  japi.EXEffectMatRotateY(self.handle, y)
  japi.EXEffectMatRotateZ(self.handle, z)
end
--设置特效大小
function mt:set_size(size)
  self.size = size
  japi.EXSetEffectSize(self.handle, size)
end
--设置特效粒子大小
function mt:set_pariticle_size(size)
  if self.model == "" then
    return
  end
  japi.SetPariticle2Size(self.handle, size)
end
--设置特效朝向
function mt:set_facing(facing)
  if self.offest_facing then
    facing = facing + self.offest_facing
  end
  japi.EXEffectMatRotateZ(self.handle, facing - self.rotate[3])
  self.rotate[3] = facing
end
--获取特效朝向
function mt:get_facing()
  return self.rotate[3]
end
--设置特效播放速度
function mt:set_speed(spd)
  japi.EXSetEffectSpeed(self.handle, spd)
end

--设置特效的动作播放 ani含字符串或数字索引  link_name为动画附加名
function mt:set_animation(ani, link_name)
  if type(ani) == "string" then
    japi.EXPlayEffectAnimation(self.handle,ani,link_name or "")
  else
    japi.EXSetEffectAnimation(self.handle, ani)
  end
end
function mt:add_size(scale)
  if type(scale) == "table" then
    japi.EXEffectMatScale(self.handle, self.scale[1], self.scale[2], self.scale[3])
  else
    self.scale = {
      tonumber((self.scale[1] or 0) + scale) or 1,
      tonumber((self.scale[2] or 0) +scale) or 1,
      tonumber((self.scale[3] or 0) +scale) or 1
    }
    japi.EXEffectMatScale(self.handle, self.scale[1], self.scale[2], self.scale[3])
  end
end
--对特效进行相关比例缩放
function mt:add_scale(scale)
  if type(scale) == "table" then
    japi.EXEffectMatScale(self.handle, self.scale[1], self.scale[2], self.scale[3])
  else
    self.scale = {
      tonumber(scale) or 1,
      tonumber(scale) or 1,
      tonumber(scale) or 1
    }
    japi.EXEffectMatScale(self.handle, self.scale[1], self.scale[2], self.scale[3])
  end
end
--设置特效缩放比例
function mt:set_scale(scale)
  self.scale = self.scale or {
    1,
    1,
    1
  }
  if type(scale) == "table" then
    japi.EXEffectMatScale(self.handle, scale[1] / self.scale[1], scale[2] / self.scale[2], scale[3] / self.scale[3])
  end
  self.scale = {
    scale[1],
    scale[2],
    scale[3]
  }
end
--重置特效的缩放与旋转
function mt:reset_mat()
  japi.EXEffectMatReset(self.handle)
  self.scale = {
    1,
    1,
    1
  }
  self.rotate = {
    0,
    0,
    0
  }
end
--设置特效的持续时间
function mt:set_time(time)
  game.wait_path("script\\game\\map\\effect\\effect_ex.lua:225")(time * 1000, function()
    self:remove()
  end)
end
--强制删除特效
function mt:kill(time)
  self:remove()
end
--设置特效的位置
function mt:set_position(where, path, super)
  if where:get_point():is_block(path, super) and not self.no_path then
    return false
  end
  local x, y = where:get_point():get()
  local x1, y1, x2, y2 = rect.map:get()
  if x < x1 then
    x = x1
  elseif x2 < x then
    x = x2
  end
  if y < y1 then
    y = y1
  elseif y2 < y then
    y = y2
  end
  self:set_point(game.point(x, y, rawget(where, 3) or self.high))
  return true
end

function mt:removeAllEffects()
end
--检查特效是否还存在
function mt:is_alive()
  if self.removed then
    return false
  end
  return true
end
--表示特效是否暂停移动
function mt:is_pause_mover()
  return false
end
--移除特效并清理相关资源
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
  self.last_point = self:get_point()
  game.instance:event_notify("特效-移除", self)
  if self.immediate_remove and self.socket then
    japi.UnBindEffect(self.handle)
  end
  if self.immediate_remove then
    japi.EXSetEffectZ(self.handle, -5000)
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
  local u = self.follow or self.unit
  if u and u._effect_list then
    for i, v in ipairs(u._effect_list) do
      if v == self then
        table.remove(u._effect_list, i)
        break
      end
    end
  end
end
--初始化设置特效的各种属性，如缩放、旋转、高度、朝向
function mt:model_init()
  if self.scale and (self.scale[1] ~= 1 or self.scale[2] ~= 1 or self.scale[3] ~= 1) then
    self:add_scale(self.scale)
  end
  if self.size and self.size ~= 1 then
    self:set_size(self.size)
  else
    self.size = 1
  end
  if self.red or self.green or self.blue or self.alpha then
    self:setColor(self.red,self.green,self.blue,self.alpha)
  end
  -- if self.high ~= 0 then
    
  -- end
  self:set_height(self.high or 0)
  if self.rotate and (self.rotate[1] ~= 1 or self.rotate[2] ~= 1 or self.rotate[3] ~= 1) then
    self:set_rotate_ex(self.rotate[1], self.rotate[2], self.rotate[3])
  else
    self.rotate = {
      0,
      0,
      0
    }
  end
  if self.angle then
    self:set_facing(self.angle)
  end
  if self.speed and self.speed ~= 1 then
  else
    self.speed = 1
  end
  game.wait_path("script\\game\\map\\effect\\effect_ex.lua:342")(0, function()
    if self.removed then
      return
    end
    self:set_speed(self.speed)
  end)
  if self.pariticle_size and self.pariticle_size ~= 1 and self.model ~= "" then
    self:set_pariticle_size(self.pariticle_size)
  end
end

mt._is_show = true
--返回特效是否可见
function mt:is_show()
  return self._is_show
end
--隐藏特效可见
function mt:hide()
  self._is_show = false
  japi.EXSetEffectVisible(self.handle, false)
end
--显示特效
function mt:show()
  self._is_show = true
  japi.EXSetEffectVisible(self.handle, true)
end
--
local point_effect_simple = function(self, point)
  self.point = point
  local x, y = point:get()
  if game.config["隐藏所有特效"] == 1 then
    self.handle = jass.AddSpecialEffect("", x, y)
  else
    self.handle = jass.AddSpecialEffect(self.model, x, y)
  end
  setmetatable(self, {
    __index = effect_ex,
    __tostring = mt.__tostring,
    __gc = _gc
  })
  self.start_point = self.point
  self:model_init()
  return self
end
game.instance:event_path("script\\game\\map\\effect\\effect_ex.lua:379")("游戏-选择难度")(function(trg)
  local list = {}
  local count = 800
  for i = 1, count do
    list[i] = jass.AddSpecialEffect("", 0, 0)
    game.handle2modle_info[list[i]] = {}
  end
  for i = 1, count do
    jass.DestroyEffect(list[i])
  end
end)

function game.effect_ex(data)
  if data.name == false then
    return
  end
  if data.name and not data._loaded_data then
    if game.data.effect[data.name] then
      for k, v in pairs(game.data.effect[data.name]) do
        if data[k] == nil then
          data[k] = type(v) == "table" and table.clone(v) or v
        end
      end
      data._loaded_data = true
    else
      log.warn("特效物编不存在:" .. data.name)
      data.model = data.model or ""
      data.time = 1
    end
  end
  if data.enable == false then
    return
  end
  if data.eff_list then
    return game.multi_effect(data)
  end
  if not data.model then
    log.warn("特效物编未配置模型:" .. tostring(data.name))
    data.model = ""
  end
  data.model_info = util.model_info(data.real_model or data.model)
  if data.follow and data.follow.type == "unit" and data.auto_facing and not data.angle then
    data.angle = data.follow:get_facing()
  end
  if data.ignore_follow then
    if data.follow and not data.point then
      data.point = data.follow:get_point()
    end
    data.follow = nil
  end
  if data.follow and data.follow.type ~= "unit" then
    data.point = data.follow:get_point()
    data.follow = nil
  end
  if data.socket and data.follow then
    local eff
    if data.weapon_effect_key then
      log.warn("接口弃用weapon_effect_key", data.weapon_effect_key)
      eff = data.follow:add_weapon_eff(data)
    else
      eff = data.follow:add_effect(data.socket, data.model, nil, data)
    end
    game.handle2modle_info[eff.handle] = data.model_info
    if data.time == -1 then
      data.time = 0
      if data.model_info.birth then
        data.time = data.time + data.model_info.birth.time / 1000
      end
    end
    if data.immediate_remove == nil then
      if data.model_info.death then
        data.immediate_remove = false
      else
        data.immediate_remove = true
      end
    end
    if data.immediate_remove then
      eff.immediate_remove = true
    end
    if eff and data.time and data.time >= 0 then
      if data.time == 0 then
        game.wait_path("script\\game\\map\\effect\\effect_ex.lua:459")(0, function()
          eff:remove()
        end)
      else
        eff.remove_timer = game.wait_path("script\\game\\map\\effect\\effect_ex.lua:463")(data.time * 1000, function()
          eff:remove()
          eff.remove_timer = nil
        end)
      end
    end
    eff.name = data.name
    game.instance:event_notify("特效-创建", eff, data)
    return eff
  end
  -- 模型选择会影响共享特效池及原生句柄；不能由各客户端不同的FPS决定。
  if game.low_effect_mode and not data.static then
    data.real_model = data.model
    data.model = ""
  end
  data.high = data.high or data.height
  if data.point == nil then
    if data.follow then
      data.point = data.follow:get_point()
    else
      log.error("点为空")
      return
    end
  end
  if not data.high then
    data.high = data.point[3]
  end
  if data.offset then
    for index, v in ipairs(data.offset) do
      if type(v) == "table" then
        data.offset[index] = rnd(table.unpack(v))
      end
    end
    if data.offset[3] ~= 0 then
      data.high = data.offset[3] + data.high
    end
    if data.offset[1] ~= 0 or data.offset[2] ~= 0 then
      data.point = data.point - {
        (data.angle or 0) + data.offset[1],
        data.offset[2]
      }
    end
  end
  if data.rotate then
    for index, v in ipairs(data.rotate) do
      if type(v) == "table" then
        data.rotate[index] = rnd(table.unpack(v))
      end
    end
  end
  if data.radius and data.area then
    if data.extra_radius then
      data.size = (data.area + data.extra_radius) / data.radius
    else
      data.size = data.area / data.radius
    end
  else
    if type(data.scale) == "number" then
      data.scale = {
        data.scale,
        data.scale,
        data.scale
      }
    end
    if data.scale and type(data.scale) ~= "table" then
      data.scale = {
        1,
        1,
        1
      }
    end
    if data.extra_radius then
      if data.m_length and data.length then
        data.scale[1] = data.scale[1] * ((data.length + data.extra_radius) / data.m_length)
      end
      if data.m_width and data.width then
        data.scale[2] = data.scale[2] * ((data.width + data.extra_radius) / data.m_width)
      end
      if data.m_tall and data.tall then
        data.scale[3] = data.scale[3] * (data.tall / data.m_tall)
      end
    else
      if data.m_length and data.length then
        data.scale[1] = data.scale[1] * (data.length / data.m_length)
      end
      if data.m_width and data.width then
        data.scale[2] = data.scale[2] * (data.width / data.m_width)
      end
      if data.m_tall and data.tall then
        data.scale[3] = data.scale[3] * (data.tall / data.m_tall)
      end
    end
    if data.follow and data.scale then
      local s = data.follow:get_real_size()
      data.scale[1] = data.scale[1] * s
      data.scale[2] = data.scale[2] * s
      data.scale[3] = data.scale[3] * s
      data.high = data.high * s
    end
  end
  local effect = point_effect_simple(data, data.point)
  game.handle2modle_info[effect.handle] = data.model_info
  if data.time == -1 then
    data.time = 0
    if data.model_info.birth then
      data.time = data.time + data.model_info.birth.time / 1000
    end
    if data.model_info.stand then
      data.time = data.time + data.model_info.stand.time / 1000
      if not data.model_info.birth then
      end
    end
    if data.time == 0 and not data.model_info.death and data.model ~= "" then
      log.warn("特效时间为0(自动识别,未打包?)", data.model)
    end
  end
  if data.immediate_remove == nil then
    if data.model_info.death then
      data.immediate_remove = false
    else
      data.immediate_remove = true
    end
  end
  if data.time and data.time >= 0 and effect then
    if data.time == 0 then
      game.wait_path("script\\game\\map\\effect\\effect_ex.lua:602")(0, function()
        effect:remove()
      end)
    else
      effect.remove_timer = game.wait_path("script\\game\\map\\effect\\effect_ex.lua:606")(data.time * 1000, function()
        effect:remove()
        effect.remove_timer = nil
      end)
    end
  end
  if data.follow and not data.ignore_follow then
    local t = 100
    if data.follow.type ~= "unit" then
      data.follow = nil
    else
      if data.follow:is_hero() then
        t = 16
      end
      if data.follow:is_alive() or data.follow:is_hero() then
        local h = data.follow.handle
        local x, y = jass.GetUnitX(h), jass.GetUnitY(h)
        if data.follow:has_restriction("隐藏") then
          if effect:is_show() then
            effect:hide()
          end
        elseif not effect:is_show() then
          effect:show()
        end
        effect.follow_timer = game.loop_path("script\\game\\map\\effect\\effect_ex.lua:631")(t, function(timer)
          if data.remove_when_follow_die and not data.follow:is_alive() then
            effect:remove()
            return
          end
          if data.follow.removed then
            effect:remove()
            return
          end
          if effect.removed then
            effect.follow_timer:remove()
            effect.follow_timer = nil
            return
          end
          if data.facing_follow then
            effect:set_facing(data.follow:get_facing())
          end
          local nx, ny = jass.GetUnitX(h), jass.GetUnitY(h)
          if data.follow:has_restriction("隐藏") then
            if effect:is_show() then
              effect:hide()
            end
          elseif not effect:is_show() then
            effect:show()
          end
          if nx == x and ny == y then
            return
          end
          x = nx
          y = ny
          effect:set_point(game.point(x, y), nil, effect.high)
        end)
      end
    end
  end
  game.instance:event_notify("特效-创建", effect, data)
  return effect
end

local old_unit_effect = game.unit_effect

function game.unit_effect(unit, data)
  if data.socket then
    local eff = old_unit_effect(unit, data)
    return eff
  end
  if not unit._effect_list then
    unit._effect_list = {}
  end
  local d = table.clone(data)
  if d.immediate_remove == nil then
    d.immediate_remove = true
  end
  d.point = unit:get_point()
  d.follow = unit
  local effect = game.effect_ex(d)
  if effect then
    table.insert(unit._effect_list, effect)
  end
  return effect
end

return effect_class
