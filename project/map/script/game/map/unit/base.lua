local jass = require("jass.common")
local japi = require("jass.japi")
local slk = require("jass.slk")
local dbg = require("jass.debug")
local player = game.player
local rect = require("game.core.rect")
local order2id = war3.order2id
local ignore_flag = false
local create_trace = require('game.map.unit.create_trace')
game.unit_create_trace = create_trace
local cur_uuid = 1
local uuid_list = setmetatable({}, { __mode = "kv" })
local unit = {}
setmetatable(unit, unit)
game.unit = unit

function unit:__tostring()
  local player = self:get_owner()
  return ("%s|%s|%s|%d"):format("u", self:get_name(), player.base_name, self.uuid)
end

local mt = {}
unit.__index = mt
unit.class = mt
mt.type = "unit"
mt.unit_type = {}
mt.handle = jass.ConvertUnitState(0)
mt.owner = nil
mt._is_alive = true
mt.selected_radius = 32
mt._timers = nil
mt.paused_clock = 0
mt.last_pause_clock = 0
mt.uuid = 0

function mt:get_owner()
  return self.owner
end

function mt:get_art()
  return self.art or self:get_slk("Art") or ""
end

function mt:event(name)
  return game.event_register(self, name)
end

--单位事件注册函数闭包  并绑定路径信息
function mt:event_path(path)
  return function(name)
    local func = game.event_register(self, name)
    return function(...)
      local trg = func(...)
      trg._extra_info = path
      return trg
    end
  end
end

local instance = game.instance

function mt:event_dispatch(name, ...)
  local res = game.event_dispatch(self, name, ...)
  if res ~= nil then
    return res
  end
  local player = self:get_owner()
  if player then
    local res = game.event_dispatch(player, name, ...)
    if res ~= nil then
      return res
    end
  end
  local res = game.event_dispatch(instance, name, ...)
  if res ~= nil then
    return res
  end
  return nil
end

function mt:event_notify(name, ...)
  game.event_notify(self, name, ...)
  local player = self:get_owner()
  if player then
    game.event_notify(player, name, ...)
  end
  game.event_notify(instance, name, ...)
end

mt.id = ""

function mt:get_slk_id()
  return self.id
end

local nt = type

function mt:is_type(type)
  if nt(type) == "table" then
    for index, value in ipairs(type) do
      if self.unit_type[value] then
        return true
      end
    end
    return false
  end
  return self.unit_type[type]
end

function mt:is_hero()
  return self:is_type("英雄")
end

function mt:get_hero()
  if self:is_hero() then
    return self
  end
  return self:get_controller().hero
end

function mt:add_type(type)
  self.unit_type[type] = true
end

function mt:remove_type(type)
  self.unit_type[type] = false
end

function mt:is_dummy()
  return self._is_dummy
end

function mt:get_show_name()
  return self.show_name or self.name or self:get_slk("Propernames") or self:get_slk("Name")
end

function mt:get_name()
  return self.name or self:get_slk("Name") or self:get_slk("Propernames")
end

function mt:get_xls_name()
  if not self.XLS_data then
    return ""
  end
  return self.XLS_data.name or self:get_name()
end

function mt:set_title(title)
  japi.EXSetUnitArrayString(war3.string2id(self.id), 61, 0, title)
  japi.EXSetUnitInteger(war3.string2id(self.id), 61, 1)
end

function mt:set_production(str)
  japi.EXSetUnitArrayString(war3.string2id(self.id), 10, 0, str)
  japi.EXSetUnitInteger(war3.string2id(self.id), 10, 1)
end

function mt:set_id(targetid, abilcode)
  if abilcode == nil then
    abilcode = "Abrf"
  end
  local u = self.handle
  abilcode = war3.string2id(abilcode)
  targetid = war3.string2id(targetid)
  jass.UnitAddAbility(u, abilcode)
  japi.EXSetAbilityDataInteger(japi.EXGetUnitAbility(u, abilcode), 1, 117, jass.GetUnitTypeId(u))
  japi.EXSetAbilityAEmeDataA(japi.EXGetUnitAbility(u, abilcode), jass.GetUnitTypeId(u))
  jass.UnitRemoveAbility(u, abilcode)
  jass.UnitAddAbility(u, abilcode)
  japi.EXSetAbilityAEmeDataA(japi.EXGetUnitAbility(u, abilcode), targetid)
  jass.UnitRemoveAbility(u, abilcode)
end

function mt:get_slk(name, default)
  local unit_data = slk.unit[self.id]
  if not unit_data then
    log.error("单位数据未找到", self, self.id)
    return default
  end
  local data = unit_data[name]
  if data == nil then
    return default
  end
  if type(default) == "number" then
    return tonumber(data) or default
  end
  return data
end

mt.user_data = nil

function mt:set_data(key, value)
  if not self.user_data then
    self.user_data = util.SafeVar.create()
  end
  self.user_data[key] = value
end

function mt:add_data(key, value)
  if not self.user_data then
    self.user_data = util.SafeVar.create()
  end
  self.user_data[key] = (self.user_data[key] or 0) + value
end

function mt:get_data(key, def)
  if not self.user_data then
    self.user_data = util.SafeVar.create()
  end
  if self.user_data[key] == nil then
    return def
  end
  return self.user_data[key]
end

function mt:kill(killer, data)
  if not self:is_alive() then
    return false
  end
  killer = killer or self
  self._is_alive = false
  self._dead = game.clock()
  self.death_point = self:get_point(true)
  self:set("生命", 0)
  if not self:is_dummy() then
    jass.KillUnit(self.handle)
    killer = killer.ai_master or killer
    if killer ~= self then
      killer:event_notify("单位-杀死单位", killer, self, data)
    end
    self:event_notify("单位-死亡", self, killer, data)
  end
  --self:forceInactive()
  self:cast_stop()
  if self.buffs then
    for bff in self:each_buff() do
      if not bff.keep then
        bff:remove()
      end
    end
  end
  -- if not self:is_hero() and not self:is_type("死亡不移除") then
  --   self:wait_to_remove()
  -- end
  return true
end

function mt:remove()
  if self.removed then
    return
  end
  local alive = self:is_alive()
  self._removed_time = game.clock()
  self.removed = true
  self._last_point = game.point(math.floor(0.5 + jass.GetUnitX(self.handle)),
    math.floor(0.5 + jass.GetUnitY(self.handle)))
  self:event_notify("单位-移除", self, alive)
  self:removeAllEffects()
  if self.buffs then
    for bff in self:each_buff() do
      bff:remove()
    end
  end
  for i = 1, 6 do
    local it = self:find_item(i)
    if it then
      it:remove()
    end
  end
  for skill in self:each_skill() do
    skill:remove()
  end
  if self._timers then
    for i, t in ipairs(self._timers) do
      t:remove()
    end
  end
  ignore_flag = true
  jass.RemoveUnit(self.handle)
  ignore_flag = false
  unit.all_units[self.handle] = nil
  table.removeValue(unit.all_units_list, self)
  unit.removed_units[self] = self
  dbg.handle_unref(self.handle)
end

--是否存活
function mt:is_alive()
  return not self.removed and self._is_alive
end

--是否是霸体型单位
function mt:is_superArmor()
  return ((self:get("护盾") or 0) > 0 and not self:get_owner():is_player())
end

function mt:get_team()
  return self:get_owner():get_team()
end

function mt:is_ally(dest)
  return self:get_team() == dest:get_team()
end

function mt:is_enemy(dest)
  return self:get_team() ~= dest:get_team()
end

mt._last_point = nil

function mt:get_point(flag)
  if self._dummy_point then
    return self._dummy_point
  end
  if self.removed then
    return self._last_point:copy()
  else
    return game.point(math.floor(0.5 + jass.GetUnitX(self.handle)), math.floor(0.5 + jass.GetUnitY(self.handle)),
      flag and self:get_high(true))
  end
end

function mt:setPoint(point)
  if self:has_restriction("禁锢") then
    return false
  end
  local x, y = point:get()
  jass.SetUnitX(self.handle, math.floor(x + 0.5))
  jass.SetUnitY(self.handle, math.floor(y + 0.5))
  if self._dummy_point then
    self._dummy_point[1] = x
    self._dummy_point[2] = y
  end
  return true
end

function mt:setPoint2(point)
  if self:has_restriction("禁锢") then
    return false
  end
  local x, y = point:get()
  jass.SetUnitPosition(self.handle, math.floor(x + 0.5), math.floor(y + 0.5))
  if self._dummy_point then
    self._dummy_point[1] = x
    self._dummy_point[2] = y
  end
  return true
end

function mt:set_position(where, path, super, stop)
  if self:has_restriction("禁锢") then
    return false
  end
  if where:get_point():is_block(path, super) then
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
  if stop then
    self:setPoint2(game.point(x, y))
  else
    self:setPoint(game.point(x, y))
  end
  return true
end

function mt:blink(target, path, not_stop, no_effect)
  if type(target) == "string" then
    target = game.data.point[target]
  end
  if self.disallow_blink and self.disallow_blink > 0 then
    self:get_owner():show_simple_message(S("现在禁止传送"))
    return false
  end
  if not target then
    log.error("没有传送目标")
    return
  end
  local data = { target = target, no_effect = no_effect }
  if self:event_dispatch("单位-即将传送", self, data) then
    return false
  end
  target = data.target
  no_effect = data.no_effect
  local source = self:get_point()
  if self:set_position(target, path, nil, not not_stop) then
    if not no_effect then
      game.effect_ex({
        model = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdx",
        point = source,
        size = 1.3,
        time = 2
      })
      game.effect_ex({
        model = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdx",
        point = self:get_point(),
        size = 1.3,
        time = 2
      })
      self:event_notify("单位-传送完成", self, source, target)
      if self == game.player.self.hero and not ui.locking_hero then
        self:get_owner():setCamera(self:get_point())
      end
    end
    if not not_stop then
      self:issue_order("stop")
      self:remove_ability("A00V")
    end
  else
    return false
  end
  return true
end

function mt:getBornPoint()
  return self.born_point
end

function mt:is_in_range(p, radius)
  local x1, y1 = jass.GetUnitX(self.handle), jass.GetUnitY(self.handle)
  local c = self:get_collision()
  local x2, y2
  if p.type == "unit" then
    x2, y2 = jass.GetUnitX(p.handle), jass.GetUnitY(p.handle)
    return (x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1) - c * c - p:get_collision() * p:get_collision() <=
    radius * radius
  else
    x2, y2 = p:get_point():get()
    return (x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1) - c * c - 1920 <= radius * radius
  end
end

function mt:is_in_rect(rect)
  if type(rect) == "string" then
    rect = game.data.rect[rect]
  end
  return rect:is_contain(self:get_point())
end

mt.high = 0
function mt:reset_high()
  self:set_high(self:get_slk("moveHeight", 0))
end

function mt:get_high(b)
  if b then
    if b == 1 then
      return GetUnitFlyHeight(self.handle)
    end
    return self:get_point():get_high() + self.high
  else
    return self.high
  end
end

--高度  是否减去地形高度 变换速率
function mt:set_high(high, b, change_time)
  if b then
    self.high = high - self:get_point():get_high()
  else
    self.high = high
  end
  if not self:has_restriction("阿卡林") then
    jass.SetUnitFlyHeight(self.handle, self.high, change_time or 0)
  end
end

function mt:add_high(high, b)
  self:set_high(self:get_high(b) + high)
end

function mt:get_facing()
  if self._dummy_angle then
    return self._dummy_angle
  end
  return jass.GetUnitFacing(self.handle)
end

function mt:set_facing(angle, instant)
  if instant then
    japi.EXSetUnitFacing(self.handle, angle)
    jass.SetUnitFacing(self.handle, angle)
  else
    jass.SetUnitFacing(self.handle, angle)
  end
  if self._dummy_angle then
    self._dummy_angle = angle
  end
end

mt.size = 1
mt.default_size = nil

function mt:set_size(size)
  size = size or self.size
  self.size = size
  if not self.default_size then
    self.default_size = tonumber(self:get_slk("modelScale")) or 1
  end
  size = size * self.default_size
  if game.enable_simple_mdl then
    if self:get_owner().id > 5 and not self.name:match("^%d级金币怪$") then
      if self:is_type("首领") then
        jass.SetUnitScale(self.handle, 3, 3, 3)
      elseif self:is_type("精英") then
        jass.SetUnitScale(self.handle, 2, 2, 2)
      else
        jass.SetUnitScale(self.handle, 1, 1, 1)
      end
    else
      jass.SetUnitScale(self.handle, size, size, size)
    end
  else
    jass.SetUnitScale(self.handle, size, size, size)
  end
end

function mt:get_size()
  return self.size
end

function mt:get_real_size()
  if not self.default_size then
    self.default_size = tonumber(self:get_slk("modelScale")) or 1
  end
  return self.size * self.default_size
end

function mt:add_size(size)
  size = size + self:get_size()
  self:set_size(size)
end

mt.melee = nil
mt.missile_art = nil
mt.missile_speed = nil

function mt:isMelee()
  return self:get_weapon():is_melee()
end

function mt:getSkillCool(cool)
  local cool = cool or 0
  cool = cool * self:get("技能冷却时间")
  return cool
end

function mt:fresh_cool()
  local t = {}
  for skl in self:each_skill() do
    local f = skl:fresh_cool()
    table.insert(t, f)
  end
  return function()
    for _, f in ipairs(t) do
      f()
    end
  end
end

function mt:fresh_cost()
  return function()
    for skl in self:each_skill() do
      skl:set_cost()
    end
  end
end

function mt:set_pathing(flag)
  SetUnitPathing(self.handle, flag)
end

function mt:set_level(lv)
  if lv > (self:get_data("level") or 0) then
    if self:is_hero() then
      self:_upgrade_to(lv)
      return
    else
      self:set_data("level", lv)
    end
    jass.SetHeroLevel(self.handle, lv, self:is_hero())
  end
end

function mt:get_level()
  return self:get_data("level")
end

function mt:add_ability(sid, lv)
  sid = sid or self.ability_id
  if not sid or sid == '' then
    return false
  end
  local id = war3.string2id(sid)
  if not jass.UnitAddAbility(self.handle, id) then
    return false
  end
  if lv then
    jass.SetUnitAbilityLevel(self.handle, id, lv)
  end
  return true
end

function mt:remove_ability(ability_id)
  if not ability_id then
    return false
  end
  local ability_id = war3.string2id(ability_id)
  return jass.UnitRemoveAbility(self.handle, ability_id)
end

function mt:enable_ability(ability_id)
  self:get_owner():enable_ability(ability_id)
end

function mt:disable_ability(ability_id)
  self:get_owner():disable_ability(ability_id)
end

function mt:getAbilityLevel(ability_id)
  local ability_id = war3.string2id(ability_id)
  return jass.GetUnitAbilityLevel(self.handle, ability_id)
end

function mt:setAbilityLevel(ability_id, lv)
  local ability_id = war3.string2id(ability_id)
  jass.SetUnitAbilityLevel(self.handle, ability_id, lv or 1)
end

function mt:castAbility(ability_id, target)
  local order = slk.ability[ability_id].Order
  if not target then
    return jass.IssueImmediateOrder(self.handle, order)
  elseif target.owner then
    return jass.IssueTargetOrder(self.handle, order, target.handle)
  else
    return jass.IssuePointOrder(self.handle, order, target:get_point():get())
  end
end

local to_argb = function(r, g, b, a)
  return math.floor(0.5 + r * 2.55), math.floor(0.5 + g * 2.55), math.floor(0.5 + b * 2.55), math.floor(0.5 + a * 2.55)
end
--调透明时建议Rgb和RGB2均为一致   反之亦然
--RGB颜色过渡[采用百数]结束时间 间隔 mode为模式(1=全部 2=颜色 3=透明)
function mt:set_alpha(r)
  SetUnitVertexColor(self.handle, to_argb(255, 255, 255, r))
end

function mt:tranformColor(overtime, interval, r, g, b, alpha, r2, g2, b2, alpha2, mode)
  local steps = math.floor(overtime / interval)
  local step = 0
  local time = (interval * 1000)
  if not overtime or not interval then
    print("没有传入结束时间或者没有传入间隔")
  end
  local rDiff = (r2 - r) / steps
  local gDiff = (g2 - g) / steps
  local bDiff = (b2 - b) / steps
  local alphaDiff = (alpha2 - alpha) / steps

  --确保不会超100和0
  local clamp = function(value, min, max)
    return math.max(min, math.min(value, max))
  end

  game.loop(time, function(ti)
    if step < steps then
      step = step + 1

      -- 根据模式调整颜色或透明度
      local newR, newG, newB, newAlpha = r, g, b, alpha

      if mode == 1 or mode == 2 then
        newR = clamp(r + rDiff * step, 0, 100)
        newG = clamp(g + gDiff * step, 0, 100)
        newB = clamp(b + bDiff * step, 0, 100)
      else
        newR = r2
        newG = g2
        newB = b2
      end

      if mode == 1 or mode == 3 then
        newAlpha = clamp(alpha + alphaDiff * step, 0, 100)
      else
        newAlpha = alpha2
      end
      -- 更新单位的颜色
      SetUnitVertexColor(self.handle, to_argb(newR, newG, newB, newAlpha))
    else
      -- 最后一帧设置最终颜色
      SetUnitVertexColor(self.handle, to_argb(r2, g2, b2, alpha2))
      ti:remove()
    end
  end)
end

function mt:set_color(newR, newG, newB, newAlpha)
  newAlpha = newAlpha or 100
  SetUnitVertexColor(self.handle, to_argb(newR, newG, newB, newAlpha))
end

function mt:makePermanent(ability_id)
  if not ability_id or ability_id == '' then
    return
  end
  local ability_id = war3.string2id(ability_id)
  jass.UnitMakeAbilityPermanent(self.handle, true, ability_id)
end

mt.script_order = false

function mt:issue_order(order, target)
  local res
  self.script_order = true
  if not target then
    res = jass.IssueImmediateOrder(self.handle, order)
  elseif target.owner then
    res = jass.IssueTargetOrder(self.handle, order, target.handle)
  else
    local x, y
    if target.type == "point" then
      x, y = target:get()
    else
      x, y = target:get_point():get()
    end
    res = jass.IssuePointOrder(self.handle, order, x, y)
  end
  self.script_order = false
  self.last_script_order_data = { order = order, target = target }
  if not self:get_owner():is_player() then
    self.lastest_order[1] = order
    self.lastest_order[2] = target
  end
  if order == "attack" and target.type == "unit" then
    self._last_acquired_target_handle = target.handle
  else
    self._last_acquired_target_handle = nil
  end
  return res
end

local id2order = setmetatable({}, {
  __index = function(self, k)
    local order = jass.OrderId2String(k)
    if order then
      log.error(("%s = 0x%X,"):format(order, k))
      self[k] = order
    else
      self[k] = ""
    end
    return order
  end
})
for k, v in pairs(order2id) do
  id2order[v] = k
end

function mt:getOrder()
  local order = jass.GetUnitCurrentOrder(self.handle)
  return id2order[order], order
end

function mt:get_current_attack_target()
  return unit.j_unit(self._last_acquired_target_handle or 0)
end

mt._collision = nil

function mt:get_collision()
  if self._collision then
    return self._collision
  end
  self._collision = self:get_slk("collision", 0)
  return self._collision
end

function mt:set_collision(size)
  size = size or self._collision
  japi.SetUnitCollisionSize(self.handle,size)
  self._collision = size
  if size == 0 then
    self:set_pathing(false)
  else
    self:set_pathing(true)
  end
end

function mt:get_impactZ()
  local mdl = self:get_model()
  return mdl and mdl:get_impactZ() or self:get_slk("impactZ", 0)
end

function mt:get_selected_radius()
  return self.selected_radius
end

function mt:clock()
  if self:has_restriction("时停") then
    return self.last_pause_clock - self.paused_clock
  else
    return game.clock() - self.paused_clock
  end
end

function mt:follow(data)
  data.target = self
  return game.follow(data)
end

mt.pause_timer_count = 0
--回复生命  百分比  固定值 治疗来源
function mt:heal(args)
  local heal = args.value or 0
  local heal2 = args.value2 or 0
  local source = args.source or self
  if args.point then
    heal = heal / 100
  end
  local h = (heal * 0.01) * self:get(args.atr .. "上限")
  h = h + heal2
  h = h * (1 + (source:get("治疗增幅") / 100))
  if args.skill then
    h = h + (h * args.skill:get_data("治疗加成", 0) * 0.01)
  end
  h = h * (1 + (self:get("受到治疗效果") / 100))
  args.heal = h
  self:event_notify("单位-即将受到治疗", args)
  self:add(args.atr, args.heal)
  self:event_notify("单位-受到治疗", args)
  game.instance:event_notify("UI飘字", {
    type = "治疗",
    atr = args.atr,
    rate = h / self:get("生命上限"),
    num = math.floor(h),
    point = self:get_point(),
    player1 = source:get_controller(),
    player2 = self:get_controller(),
    source = source,
    target = self,
  })
  if not args.hide_effect then
    if args.atr == "生命" then
      if not self:get_data("治疗特效") or self:get_data("治疗特效").removed then
        self:set_data("治疗特效",self:effect({
          model = args.model or "LongSkill_zhiliao.mdl",
          follow = self,
          time = 1.83,
        }))
      end
      
    end
  end
end

function mt:pause_timer(flag)
  if flag == nil then
    flag = true
  end
  if flag then
    self.pause_timer_count = self.pause_timer_count + 1
    if self.pause_timer_count == 1 and self._timers then
      for _, t in ipairs(self._timers) do
        t:pause()
      end
    end
  else
    if self.pause_timer_count == 0 then
      log.error("计数错误")
      return
    end
    self.pause_timer_count = self.pause_timer_count - 1
    if self.pause_timer_count == 0 and self._timers then
      for _, t in ipairs(self._timers) do
        t:resume()
      end
    end
  end
end

function mt:is_pause_timer()
  return self.pause_timer_count > 0
end

mt.pause_buff_count = 0

function mt:pause_buff(flag)
  if flag == nil then
    flag = true
  end
  if flag then
    self.pause_buff_count = self.pause_buff_count + 1
    if self.pause_buff_count == 1 and self.buffs then
      for buff in self:each_buff() do
        if not buff.no_pause then
          buff:pause(true)
        end
      end
    end
  else
    if self.pause_buff_count == 0 then
      log.error("计数错误")
      return
    end
    self.pause_buff_count = self.pause_buff_count - 1
    if self.pause_buff_count == 0 and self.buffs then
      for buff in self:each_buff() do
        if not buff.no_pause then
          buff:pause(false)
        end
      end
    end
  end
end

function mt:is_pause_buff()
  return self.pause_buff_count > 0
end

mt.pause_skill_count = 0

function mt:pause_skill(flag)
  if flag == nil then
    flag = true
  end
  if flag then
    self.pause_skill_count = self.pause_skill_count + 1
    if self.pause_skill_count == 1 then
      for skill in self:each_skill() do
        skill:pause(true)
      end
    end
  else
    if self.pause_skill_count == 0 then
      log.error("计数错误")
      return
    end
    self.pause_skill_count = self.pause_skill_count - 1
    if self.pause_skill_count == 0 then
      for skill in self:each_skill() do
        skill:pause(false)
      end
    end
  end
end

function mt:is_pause_skill()
  return self.pause_skill_count > 0
end

mt.pause_mover_count = 0

function mt:pause_mover(flag)
  if flag == nil then
    flag = true
  end
  if flag then
    self.pause_mover_count = self.pause_mover_count + 1
    if self.pause_mover_count == 1 and self.movers then
      for mover in pairs(self.movers) do
        mover:pause(true)
      end
    end
  else
    if self.pause_mover_count == 0 then
      log.error("计数错误")
      return
    end
    self.pause_mover_count = self.pause_mover_count - 1
    if self.pause_mover_count == 0 and self.movers then
      for mover in pairs(self.movers) do
        mover:pause(false)
      end
    end
  end
end

function mt:is_pause_mover()
  return self.pause_mover_count > 0
end

function mt:is_visible(dest)
  if dest.type ~= "player" then
    dest = dest:get_owner()
  end
  return jass.IsUnitVisible(self.handle, dest.handle)
end

function mt:set_search_range(r)
  jass.SetUnitAcquireRange(self.handle, r)
end

function mt:addSight(r)
  self:add_ability("A007")
  local handle = japi.EXGetUnitAbility(self.handle, war3.string2id("A007"))
  japi.EXSetAbilityDataReal(handle, 2, 108, -r)
  self:setAbilityLevel("A007", 2)
  self:remove_ability("A007")
end

function mt:set_owner(p, color)
  self.owner = p
  jass.SetUnitOwner(self.handle, p.handle, not not color)
end

function mt:create_dummy(id, where, face)
  local u = self:get_owner():create_dummy(id or self:get_slk_id(), where, face)
  u:set_high(5000)
  return u
end

function mt:stop()
  game.wait_path("script\\game\\map\\unit\\base.lua:1152")(0, function()
    self:issue_order("stop")
  end)
end

function mt:update()
  if self:has_restriction("时停") then
    return
  end
end

function mt:shareVisible(p, flag)
  jass.UnitShareVision(self.handle, p.handle, flag ~= false and true or false)
end

function mt:create_unit(id, where, face)
  where = where or self:get_point()
  return self:get_owner():create_unit(id, where, face or self:get_facing())
end

local unit_data_tostring = function(data)
  return ("单位(%s)ini数据"):format(data.name)
end
local init_unit_data = function(data)
  if data._inited_ then
    return data
  end
  data._inited_ = true
  return setmetatable(data, { __index = unit, __tostring = unit_data_tostring })
end
local next_uuid = function()
  local id = cur_uuid
  cur_uuid = cur_uuid + 1
  return id
end
--game.instance:event_path("script\\game\\map\\unit\\base.lua:1267")("调试-获取单位数量")(function(trg)
--  return {
--    total = cur_uuid,
--    cur = #unit.all_units_list
--  }
--end)
local init_unit = function(handle, p, name, is_servant)
  if handle == nil then
    log.warn("初始化单位没有handle")
    return
  end
  if unit.all_units[handle] then
    return unit.all_units[handle]
  end
  if handle == 0 then
    log.warn("初始化单位没有handle0")
    return nil
  end
  local u = setmetatable({}, unit)
  dbg.gchash(u, handle)
  u.gchash = handle
  u.handle = handle
  u.id = war3.id2string(jass.GetUnitTypeId(handle))
  u.owner = p or player[1 + jass.GetPlayerId(jass.GetOwningPlayer(handle))]
  u.born_point = u:get_point()
  unit.all_units[handle] = u
  table.insert(unit.all_units_list, u)
  u.uuid = next_uuid()
  u._init_time = game.clock()
  uuid_list[u.uuid] = u
  local data = game.data.unit[name or u:get_name()]
  u.name = u.name or name or u:get_name()
  if data then
    u.data = data
    local t = getmetatable(data)
    data = init_unit_data(data)
    setmetatable(u, {
      __index = data,
      __tostring = unit.__tostring,
      __call = unit.__call,
      __gc = unit.__gc
    })
  else
    log.warn("没有获取单位data", name or u:get_name(), handle, u)
  end
  u:add_ability("Arav")
  u:remove_ability("Arav")
  u:set_high(u:get_slk("moveHeight", 0))
  if u:getAbilityLevel("Aloc") ~= 0 then
    u:set_class("马甲")
  end
  japi.SetUnitState(u.handle, jass.UNIT_STATE_MAX_LIFE, 1000)
  jass.SetWidgetLife(u.handle, 1000)
  u:set_data("xp", 0)
  local bwww
  if is_servant then
    bwww = require("data.契约升级经验表")
  else
    bwww = require("data.升级经验表")
  end
  u:set_data("xp_need", util.SafeVar.create(bwww))
  u:set_data("xp_need2", bwww)
  u:set_data("level", 1)
  u:set_data("max_level", #bwww + 1)
  return u
end
local patch_key = { "weapon", "show_name" }

function unit.init_unit(handle, p, name, is_servant)
  if unit.all_units[handle] then
    return unit.all_units[handle]
  end
  local u = init_unit(handle, p, name, is_servant)
  if not u then
    log.debug("单位初始化失败")
    return nil
  end
  local data = game.data.unit[u:get_name()]
  if data then
    u.unit_type = {}
    if type(data.unit_type) == "string" then
      u:add_type(data.unit_type)
    elseif type(data.unit_type) == "table" then
      for _, t in ipairs(data.unit_type) do
        u:add_type(t)
      end
    end
    if u:is_hero() then
      u["属性来源"] = {}
    end
    if data.attribute then
      game.ignore_async_check = true
      for _, v in ipairs(data.attribute) do
        u:set(v[1], v[2])
      end
      game.ignore_async_check = false
    end
    if data.restriction then
      for _, v in ipairs(data.restriction) do
        u:add_restriction(v)
      end
    end
    for index, key in ipairs(patch_key) do
      local t = type(data[key])
      if rawget(u, key) == nil and t ~= "nil" then
        if t == "table" then
          rawset(u, key, table.clone(data[key]))
        else
          rawset(u, key, data[key])
        end
      end
    end
    if data.model then
      u:add_model(data.model, 0)
    end
  end
  u:set("移速", u:get("移速"))
  u:set("攻击距离", u:get("攻击距离"))
  u:set("攻击间隔", u:get("攻击间隔"))
  if u:getAbilityLevel("Aloc") == 0 then
    u:event_notify("单位-创建", u)
  end
  if data then
    if data.hide_skill then
      for _, skl in ipairs(data.hide_skill) do
        xpcall(u.add_skill, error, u, skl, "隐藏")
      end
    end
    if data.hero_skill then
      for i = #data.hero_skill, 1, -1 do
        local skl = data.hero_skill[i]
        xpcall(u.add_skill, error, u, skl, "英雄", slot_id[i])
      end
    end
  end
  game.ignore_async_check = true
  u:set("生命", u:get("生命上限"))
  u:set("魔法", u:get("魔法上限"))
  game.ignore_async_check = false
  u._need_heal_timer = true
  if u:getAbilityLevel("Aloc") == 0 then
    --u:event_notify("单位-初始化完毕", u)
  end
  u.lastest_order = {}
  if data and data.static_effect then
    for index, value in ipairs(data.static_effect) do
      game.effect_ex({
        name = value,
        follow = u,
        static = true
      })
    end
  end
  return u
end

function player.__index:create_unit(id, where, face, is_servant)
  local data = game.data.unit[id]
  if data then
    data.name = id
    id = data.id
  end
  local j_id = war3.string2id(id)
  local x, y
  if where.type == "point" then
    x, y = where:get()
  else
    x, y = where:get_point():get()
  end
  ignore_flag = true

  local creation = create_trace.begin('unit', id, self.handle, x, y, face or 0)
  local ok,handle = pcall(jass.CreateUnit,self.handle,j_id,x,y,face or 0)
  create_trace.finish(creation, ok, handle)
  if not ok or not handle or handle==0 then
    ignore_flag=false
    error(('CreateUnit failed: id=%s owner=%s x=%s y=%s face=%s; %s'):format(tostring(id),tostring(self.handle),tostring(x),tostring(y),tostring(face or 0),tostring(handle)),0)
  end
  dbg.handle_ref(handle)

  jass.SetUnitX(handle, math.floor(x + 0.5))
  jass.SetUnitY(handle, math.floor(y + 0.5))
  ignore_flag = false
  create_trace.record('create/init-begin', 'seq='..creation.id..' handle='..tostring(handle))
  local u = unit.init_unit(handle, self, data and data.name, is_servant)
  create_trace.record('create/init-end', 'seq='..creation.id..' handle='..tostring(handle))
  if unit.region_enter_wait[handle] then
    unit.region_enter_wait[handle](u)
  end
  unit.region_enter_wait = {}
  return u
end

function player.__index:create_dummy(id, where, face)
  assert(id and where, "create_dummy need ID and WHERE")
  local data = game.data.unit[id]
  if data then
    data.name = id
    id = data.id
  end
  local j_id = war3.string2id(id)
  local x, y
  if where.type == "point" then
    x, y = where:get()
  else
    x, y = where:get_point():get()
  end
  local team = self:get_team()
  local owner = self
  ignore_flag = true
  local creation = create_trace.begin('dummy', id, owner.handle, x, y, face or 0)
  local ok,handle = pcall(jass.CreateUnit,owner.handle,j_id,x,y,face or 0)
  create_trace.finish(creation, ok, handle)
  if not ok or not handle or handle==0 then
    ignore_flag=false
    error(('CreateUnit dummy failed: id=%s owner=%s x=%s y=%s; %s'):format(tostring(id),tostring(owner.handle),tostring(x),tostring(y),tostring(handle)),0)
  end
  jass.SetUnitX(handle, math.floor(x + 0.5))
  jass.SetUnitY(handle, math.floor(y + 0.5))
  dbg.handle_ref(handle)
  ignore_flag = false
  local u = unit.init_unit(handle, self, data and data.name)
  u._is_dummy = true
  u._dummy_point = game.point(x, y)
  u._dummy_angle = face or 0
  if u:getAbilityLevel("Aloc") == 0 then
    u:event_notify("单位-创建", u)
  end
  u:set_pathing(false)
  return u
end

function unit.j_unit(handle)
  if not handle or handle == 0 then
    return
  end
  local u = unit.all_units[handle]
  if not u then
    create_trace.observe(handle, 'j_unit')
    if not ignore_flag then
      create_trace.unknown(handle)
      print("没有被脚本控制的单位!", handle, war3.id2string(jass.GetUnitTypeId(handle)), jass.GetUnitName(handle),
        debug.traceback(nil, 2))
      --log.error("没有被脚本控制的单位!", handle, war3.id2string(jass.GetUnitTypeId(handle)), jass.GetUnitName(handle), debug.traceback(nil, 2))
    end
    --u = unit.init_unit(handle)
  end
  return u
end

function unit.from_uuid(uuid)
  return uuid_list[uuid or -1]
end

function unit:__call(handle)
  return self.j_unit(handle)
end

function mt:wait_to_remove()
  table.insert(unit.wait_to_remove_table1, self)
end

mt._class = nil
mt._class_timer = nil

function mt:get_class()
  return self._class
end

function mt:show()
  if self._ui_hp_bar and not self._ui_hp_bar.is_show then
    self._ui_hp_bar:bind_unit_overhead(self)
    self._ui_hp_bar:show()
  end
  jass.ShowUnit(self.handle, true)
end

function mt:hide()
  if self._ui_hp_bar then
    self._ui_hp_bar:unbind_world()
    self._ui_hp_bar:hide()
  end
  jass.ShowUnit(self.handle, false)
end

function mt:set_class(class)
  if self._class == class then
    return
  end
  if class == "幻象" then
    if self._class ~= "马甲" then
      self:add_ability("Aloc")
      self:add_restriction("无敌")
    end
    self._class = "幻象"
    jass.ShowUnit(self.handle, false)
    jass.ShowUnit(self.handle, true)
    self._class_timer = self:loop_path("script\\game\\map\\unit\\base.lua:1572")(10, function()
      jass.SelectUnit(self.handle, false)
    end)
  elseif class == "马甲" then
    if self._class == "幻象" then
      if self._class_timer then
        self._class_timer:remove()
      end
      self:remove_ability("Aloc")
      self:add_ability("Aloc")
    else
      self:add_ability("Aloc")
      self:add_restriction("无敌")
    end
    self._class = "马甲"
  end
end

function mt:revive(where, not_select)
  print("复活警告", where)
  if self:is_alive() then
    print("假复活")
    return
  end
  if not where then
    if self:get_owner()["回城点"] then
      where = self:get_owner()["回城点"]
    else
      where = self:getBornPoint()
    end
    print("未找到复活点", where)
  end
  print("复活点", where)
  local origin = self:get_point()
  jass.ReviveHero(self.handle, where:get_point():get())
  self:set("生命", self:get("生命上限"))
  self:set("魔法", self:get("魔法上限"))
  self._is_alive = true
  if not not_select then
    self:get_owner():selectUnit(self)
  end
  self:event_notify("单位-复活", self)
  self:event_notify("单位-传送完成", self, origin, where)
  if self.revive_timer then
    self.revive_timer:remove()
  end
end

function mt:_upgrade_to(target, flag)
  target = math.min(target or self:get_level() + 1, self:get_data("max_level"))
  if target <= self:get_data("level") then
    return
  end
  local tar = math.min(self:get_data("level") + 25, target)
  local xp = self:get_data("xp_need")[tar - 1][1] - self:get_data("xp_need")[self:get_data("level") - 1][1]
  self:_addXp(xp, flag)
  if target > self:get_data("level") then
    self:wait_path("script\\game\\map\\unit\\base.lua:1634")(10, function()
      self:_upgrade_to(target, flag)
    end)
  end
end

function mt:_upgrade(num, flag)
  num = num or 1
  self:_upgrade_to(self:get_level() + num, flag)
end

mt.add_level = mt._upgrade
mt.__upgrade_eff_time = -1

function mt:register_on_upgrade(callback)
  if not self.on_hero_upgrade then
    self.on_hero_upgrade = {}
  end
  table.insert(self.on_hero_upgrade, callback)
  return function()
    table.removeValue(self.on_hero_upgrade, callback)
    if table.is_empty(self.on_hero_upgrade) then
      self.on_hero_upgrade = nil
    end
  end
end

function mt:get_xp()
  return self:get_data("xp")
end

function mt:get_levelup_xp()
  local a
  if self:get_data("xp_need")[self:get_data("level")] then
    a = self:get_data("xp_need")[self:get_data("level")][2]
  else
    a = self:get_data("xp_need2")[self:get_data("level")][2]
  end
  return a
end

function mt:get_total_xp(level)
  if level then
    return self:get_data("xp_need")[level][1]
  end
  return self:get_data("xp") + self:get_data("xp_need")[self:get_data("level") - 1][1]
end

function mt:get_max_level()
  return self:get_data("max_level")
end

function mt:_addXp(xp, flag)
  self:add_data("xp", xp)
  if self:get_data("level") >= self:get_data("max_level") then
    self:set_data("xp", 0)
  end
  local level_up = 0
  while true do
    local a
    if self:get_data("xp_need")[self:get_data("level")] then
      a = self:get_data("xp_need")[self:get_data("level")][2]
    else
      a = self:get_data("xp_need2")[self:get_data("level")][2]
    end
    if self:get_data("xp") < a then
      break
    end
    level_up = level_up + 1
    self:add_data("xp", -a)
    self:add_data("level", 1)
    if self:get_data("level") >= self:get_data("max_level") then
      self:set_data("xp", 0)
    end
    if self.on_hero_upgrade then
      for _, callback in ipairs(self.on_hero_upgrade) do
        callback(self, self:get_data("level"))
      end
    end
  end
  if 0 < level_up then
    self:event_notify("单位-英雄升级", self, level_up)
    -- if flag ~= nil then
    --   return
    -- end
    local t = game.clock()
    if t > self.__upgrade_eff_time then
      game.effect_ex({
        name = "英雄升级",
        follow = self
      })
      self.__upgrade_eff_time = t + 500
    end
  end
end

function mt:setXp(xp, flag)
  self:set_data("xp", xp)
  if self:get_data("level") >= self:get_data("max_level") then
    self:set_data("xp", 0)
  end
  local level_up = 0
  while true do
    local a
    if self:get_data("xp_need")[self:get_data("level")] then
      a = self:get_data("xp_need")[self:get_data("level")][2]
    else
      a = self:get_data("xp_need2")[self:get_data("level")][2]
    end
    if self:get_data("xp") < a then
      break
    end
    level_up = level_up + 1
    self:add_data("xp", -a)
    self:add_data("level", 1)
    if self:get_data("level") >= self:get_data("max_level") then
      self:set_data("xp", 0)
    end
    if self.on_hero_upgrade then
      for _, callback in ipairs(self.on_hero_upgrade) do
        callback(self, self:get_data("level"))
      end
    end
  end
  if 0 < level_up then
    self:event_notify("单位-英雄升级", self, level_up)
    -- if flag ~= nil then
    --   return
    -- end

    local t = game.clock()
    if t > self.__upgrade_eff_time then
      game.effect_ex({
        name = "英雄升级",
        follow = self
      })
      self.__upgrade_eff_time = t + 500
    end
  end
end

function mt:addXp(xp, flag, nosave)
  local data = { xp, flag, nosave }
  if not nosave then
    self:event_notify("英雄-即将获得经验", self, data)
    if self:event_dispatch("英雄-获得经验", self, data) then
      return
    end
  end


  self:_addXp(table.unpack(data))
end

function player.__index.createHero(p, name, where, face)
  local u = p:create_unit(name, where, face)
  if not u then
    return
  end
  u.XLS_data = XLS["单位模板Byname"][name]
  local unit_data = game.data.unit[name]
  u:add_type("英雄")
  u:add_ability("AInv")
  u:event_notify("英雄-初始化", u)
  japi.EXDclareButtonIcon(u:get_art())
  table.insert(game.unit.all_heros, u)
  return u
end

mt.wait = game.uwait
mt.loop = game.uloop
mt.timer = game.utimer

function mt:wait_path(path)
  return function(...)
    local timer = self.wait(self, ...)
    local args = {
      ...
    }
    local last = args[#args]
    if type(last) == "string" then
      path = path .. "&" .. last
    end
    timer._extra_info = path
    return timer
  end
end

function mt:loop_path(path)
  return function(...)
    local timer = self.loop(self, ...)
    local args = {
      ...
    }
    local last = args[#args]
    if type(last) == "string" then
      path = path .. "&" .. last
    end
    timer._extra_info = path
    return timer
  end
end

function mt:timer_path(path)
  return function(...)
    local timer = self.timer(self, ...)
    local args = {
      ...
    }
    local last = args[#args]
    if type(last) == "string" then
      path = path .. "&" .. last
    end
    timer._extra_info = path
    return timer
  end
end

local ignore_warn_unit = {
  ["特效马甲"] = true,
  ["移动器"] = true,
  ["幻象马甲"] = true,
  ["马甲单位"] = true
}

function unit.registerJassTriggers()
  local j_trg = war3.CreateTrigger(function()
    local u = unit.j_unit(jass.GetTriggerUnit())
    local killer = unit.j_unit(jass.GetKillingUnit())
    if not u or u._dead then
      return
    end
    if not ignore_warn_unit[u:get_name()] then
      u:event_notify("单位-死亡", u, killer)
      log.warn("没有被脚本控制的死亡事件", u, u:get_name(), killer and killer:get_name())
    end
  end)
  for i = 1, 16 do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_DEATH, nil)
  end

  local j_trg = war3.CreateTrigger(function()
    local u = unit.j_unit(jass.GetTriggerUnit())
    if not u then
      return
    end
    local player_order = not u.script_order
    u.script_order = false
    local order = jass.GetIssuedOrderId()
    if not u._current_issue_order then
      u._current_issue_order = id2order[order]
    end
    local item_handle = jass.GetOrderTargetItem()
    if item_handle ~= nil and item_handle ~= 0 then
      if order == 851983 then
        game.wait_path("script\\game\\map\\unit\\base.lua:1843")(0, function()
          u:issue_order("stop")
        end)
        return
      else
        u:event_notify("单位-发布指令", u, id2order[order], game.item.j_item(item_handle), player_order, order)
        u._current_issue_order = nil
        u._last_acquired_target_handle = nil
        return
      end
    end
    local uh = jass.GetOrderTargetUnit()
    u:event_notify("单位-发布指令", u, id2order[order], unit.j_unit(uh), player_order, order)
    u.lastest_order[1], u.lastest_order[2] = id2order[order], unit.j_unit(uh)
    u._current_issue_order = nil
    if id2order[order] == "attack" or id2order[order] == "smart" then
      u._last_acquired_target_handle = uh
    end
  end)
  for i = 1, 16 do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, nil)
  end
  local j_trg = war3.CreateTrigger(function()
    local u = unit.j_unit(jass.GetTriggerUnit())
    if not u then
      return
    end
    local player_order = not u.script_order
    u.script_order = false
    local order = jass.GetIssuedOrderId()
    if not u._current_issue_order then
      u._current_issue_order = id2order[order]
    end
    u:event_notify("单位-发布指令", u, id2order[order], game.point(jass.GetOrderPointX(), jass.GetOrderPointY()), player_order,
      order)
    u.lastest_order[1], u.lastest_order[2] = id2order[order], game.point(jass.GetOrderPointX(), jass.GetOrderPointY())
    u._current_issue_order = nil
    u._last_acquired_target_handle = nil
  end)
  for i = 1, 16 do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, nil)
  end
  local j_trg = war3.CreateTrigger(function()
    if ignore_flag then
      return
    end

    local u = unit.all_units[jass.GetTriggerUnit()]
    if not u then
      return
    end
    local player_order = not u.script_order
    u.script_order = false
    local order = jass.GetIssuedOrderId()
    if not u._current_issue_order then
      u._current_issue_order = id2order[order]
    end
    u:event_notify("单位-发布指令", u, id2order[order], nil, player_order, order)
    u.lastest_order[1], u.lastest_order[2] = id2order[order], nil
    u._current_issue_order = nil
    u._last_acquired_target_handle = nil
  end)
  for _, player in ipairs(get_player_list()) do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, player.handle, jass.EVENT_PLAYER_UNIT_ISSUED_ORDER, nil)
  end
end

local default_unit_sort = function(a, b)
  return a.uuid < b.uuid
end
unit.default_unit_sort = default_unit_sort

function unit.each()
  local g = {}
  for _, u in ipairs(unit.all_units_list) do
    if not u.removed and u._is_alive and not u:has_restriction("隐藏") and not u:has_restriction("隐藏2") then
      table.insert(g, u)
    end
  end
  local i = 0
  local iter = function()
    i = i + 1
    if g[i] == nil then
      return nil
    else
      return g[i]
    end
  end
  return iter
end

function unit.each_hero()
  local g = {}
  for _, u in pairs(unit.all_heros) do
    if not u.removed and u._is_alive and not u:has_restriction("隐藏") and not u:has_restriction("隐藏2") then
      table.insert(g, u)
    end
  end
  table.sort(g, default_unit_sort)
  local i = 0
  local iter = function()
    i = i + 1
    if g[i] == nil then
      return nil
    else
      return g[i]
    end
  end
  return iter
end

function unit.each_do(func)
  for _, u in ipairs(unit.all_units_list) do
    if not (not (not u.removed and u._is_alive) or u:has_restriction("隐藏") or u:has_restriction("隐藏2")) and func(u) then
      break
    end
  end
end

function unit.init()
  unit.all_units = {}
  unit.all_units_list = {}
  unit.all_heros = {}
  unit.region_enter_wait = {}
  unit.removed_units = setmetatable({}, { __mode = "kv" })
  unit.registerJassTriggers()
  unit.frame = 1
  unit.wait_to_remove_table1 = {}
  unit.wait_to_remove_table2 = {}
  --game.loop_path("script\\game\\map\\unit\\base.lua:2030")(5000, function()
  --  for _, u in ipairs(unit.wait_to_remove_table2) do
  --    u:remove("死亡")
  --  end
  --  unit.wait_to_remove_table2 = unit.wait_to_remove_table1
  --  unit.wait_to_remove_table1 = {}
  --end)
  --game.dummy = player[16]:create_unit("马甲单位", game.point(0, 0), 0)
  --game.dummy:add_ability("A01W")
end

return unit
