
local mt = game.unit.__index
local damage = game.damage
local unit = game.unit
local player = game.player
mt.launch_distance = nil
mt.launch_angle = nil
mt.launch_z = nil
mt.attack_type = nil

local action_UNIT_DAMAGED = function()
  -- 原生伤害只负责报告普攻命中；数值、护甲与死亡统一由 Lua 结算。
  -- EXGetEventDamageData(2) 为攻击标记，不能用伤害恰好等于 1 来判断。
  if jass.GetEventDamage() > 0 and japi.EXGetEventDamageData(2) ~= 0 then
    
    local source = unit.j_unit(jass.GetEventDamageSource())
    local target = unit.j_unit(jass.GetTriggerUnit())
    if not source or not target then return false end
    japi.EXSetEventDamage(0)
    if game.instance:event_dispatch("游戏-即将处理伤害", source, target) then
      return false
    end
    if source and target and (not (source.attack_skill and source.attack_skill:is_enable()) or not source.attack_skill:cast(target)) then
      source:attack_start(target, nil)
    end
  end
  return false
end
local action_UNIT_ACQUIRED_TARGET = function()
  local u, t = game.unit.j_unit(jass.GetTriggerUnit()), game.unit.j_unit(jass.GetEventTargetUnit())
  if u and t then
    u:event_notify("单位-注意到目标", u, t)
    u._last_acquired_target_handle = t.handle
  end
  return false
end
local Trg_Damage = war3.CreateTrigger(nil, action_UNIT_DAMAGED)
--local Trg_Damage2 = war3.CreateTrigger(nil, action_UNIT_ACQUIRED_TARGET)
function mt:get_launch_point()
  local x, y, z
  local mdl = self:get_model()
  if self._launch_model ~= mdl or not self.launch_z then
    self._launch_model = mdl
    if mdl then
      local lp = mdl:get_launch_point()
      if lp then
        x, y, z = lp[1], lp[2], lp[3]
      end
    end
    if not x then
      x, y, z = self:get_slk("launchX", 0), self:get_slk("launchY", 0), self:get_slk("launchZ", 0)
    end
    self.launch_z = z + self:get_high()
    self.launch_distance = math.sqrt(x * x + y * y)
    self.launch_angle = math.atan(y, x)
  end
  local p = self:get_point()
  local size = self:get_size()
  local angle = self:get_facing()
  local point = p - {
    angle + self.launch_angle,
    size * self.launch_distance
  }
  point[3] = size * self.launch_z
  return point
end

local _eid = 0
function mt:set_attack_type(type)
  local o = self:get_attack_type()
  local types = self.attack_types or {
    {
      o,
      0,
      -1
    }
  }
  for index, value in ipairs(types) do
    value[1] = type
  end
  self.attack_types = types
  if o ~= self:get_attack_type() then
    self:event_notify("单位-普攻类型改变", self, o)
  end
  return _eid
end
function mt:add_attack_type(type, level)
  level = level or 1
  local o = self:get_attack_type()
  local types = self.attack_types or {
    {
      o,
      0,
      -1
    }
  }
  self.attack_types = types
  _eid = _eid + 1
  table.insert(types, {
    type,
    level,
    _eid
  })
  table.sort(types, function(a, b)
    return a[2] > b[2] or a[2] == b[2] and a[3] > b[3]
  end)
  if o ~= self:get_attack_type() then
    self:event_notify("单位-普攻类型改变", self, o)
  end
  return _eid
end

function mt:remove_attack_type(type)
  local o = self:get_attack_type()
  local types = self.attack_types
  if not types or #types <= 1 then
    return false
  end
  for i = 1, #types do
    if types[i][1] == type or types[i][3] == type then
      table.remove(types, i)
      if o ~= self:get_attack_type() then
        self:event_notify("单位-普攻类型改变", self, o)
      end
      return true
    end
  end
  return false
end

function mt:get_attack_type()
  local types = self.attack_types
  if not types then
    return self.attack_type or "物理"
  end
  return types[1][1]
end

function mt:melee_attack_start(data)
  data.attack_melee = true
  self:attackDamage(data)
  local wp = self:get_weapon()
  if wp.lightning_id and #wp.lightning_id > 0 then
    lightning = game.lightning(wp.lightning_id, self:get_point(), data.target:get_point())
    if lightning then
      lightning:fade(-8)
    end
  end
end

function mt:shot_missile(data)
  local target = data.target
  local size = data.size or 1
  local start = data.start or self:get_launch_point()
  local speed = data.speed
  local arc = data.arc
  local model = data.model
  local wp = self:get_weapon()
  speed = speed or wp.missile_speed or 0
  arc = arc or wp.missile_arc or 0
  model = model or wp.missile_model or ""
  local skill = data.skill
  local mover_data = game.mover.target({
    source = data.source or self,
    start = start,
    target = target,
    path = true,
    speed = speed,
    model = model,
    height = self:get_point() * target:get_point() * arc,
    damage = data.damage,
    damage_type = data.damage_type or self:get_attack_type(),
    size = size,
    skill = skill,
  })
  
  function mover_data:on_finish()
    if self.target and self.target:is_alive() then
      self.skill:damage({
        is_attack_passive = data.is_attack_passive,
        is_passive = data.is_passive,
        is_from_affix = data.is_from_affix,
        source = self.source,
        target = self.target,
        damage = self.damage,
        damage_type = self.damage_type
      })
    end
  end
  
  if speed <= 0 then
    mover_data.mover:set_position(target:get_point(), true)
    mover_data.mover:set_high(mover_data.target_high)
    mover_data:on_finish()
    mover_data:remove()
  end
end

function mt:shot_missile_heal(data)
  local target = data.target
  local size = data.size or 1
  local start = data.start or self:get_launch_point()
  local speed = data.speed
  local arc = data.arc
  local model = data.model
  local wp = self:get_weapon()
  speed = speed or wp.missile_speed or 0
  arc = arc or wp.missile_arc or 0
  model = model or wp.missile_model or ""
  local skill = data.skill
  local mover_data = game.mover.target({
    source = data.source or self,
    start = start,
    target = target,
    path = true,
    speed = speed,
    model = model,
    height = self:get_point() * target:get_point() * arc,
    heal = data.heal,
    size = size,
    skill = skill
  })
  
  function mover_data:on_finish()
    if self.target and self.target:is_alive() then
      self.target:heal({
        source = self.source,
        skill = self.skill,
        heal = self.heal
      })
    end
  end
  
  if speed <= 0 then
    mover_data.mover:set_position(target:get_point(), true)
    mover_data.mover:set_high(mover_data.target_high)
    mover_data:on_finish()
    mover_data:remove()
  end
end

function mt:range_attack_start(data)
  local target = data.target
  local size = self:get_real_size()
  local start = data.start or self:get_launch_point()
  local speed = data.speed
  local arc = data.arc
  local model = data.model
  local wp = self:get_weapon()
  speed = speed or wp.missile_speed or 0
  arc = arc or wp.missile_arc or 0
  model = model or wp.missile_model or ""
  local lightning
  local mover_data = game.mover.target({
    source = self,
    start = start,
    target = target,
    path = true,
    speed = speed,
    model = model,
    height = self:get_point() * target:get_point() * arc,
    damage = data.damage,
    damage_type = data.damage_type or self:get_attack_type(),
    size = size,
    skill = false,
  })
  if not self:get_owner():is_player() then
    mover_data.max_distance = 2000
  end
  if wp.lightning_id and 0 < #wp.lightning_id then
    lightning = game.lightning(wp.lightning_id, start, mover_data)
    if lightning then
      lightning:fade(8)
    end
  end
  
  function mover_data:on_finish()
    if lightning then
      lightning:fade(-8)
      lightning = nil
    end
    if self.target and self.target:is_alive() then
      data.missile = mover_data.mover
      data.attack_range = true
      self.source:attackDamage(data)
    end
  end
  
  if speed <= 0 then
    mover_data.mover:set_position(target:get_point(), true)
    mover_data.mover:set_high(mover_data.target_high)
    mover_data:on_finish()
    mover_data:remove()
  end
end

function mt:damage(data)
  data.target = self
  damage.new(data)
  return data()
end
function mt:attackDamage(data)
  if data.attack == nil then
    data.attack = true
  end
  if data.common_attack == nil then
    data.common_attack = true
  end
  data.skill = data.skill or false
  damage.new(data)
  return data()
end

function mt:attack_start(target, dataB)
  local data = self.last_attack_damage
  local damage_type = dataB and dataB.damage_type or data and data.damage_type or self:get_attack_type()
  if damage_type == "物理" and target:has_restriction("物免") or damage_type == "法术" and target:has_restriction("魔免") then
    return false
  end
  
  if not data then
    data = {
      source = self,
      target = target,
      attack = true,
      common_attack = true,
      damage = self:get("攻击"),
      skill = false,
      damage_type = damage_type,
      weapon = self:get_weapon()
    }
    damage.new(data)
    if dataB then
      for k, v in pairs(dataB) do
        data[k] = v
      end
    end
  end
  
  self.last_attack_damage = nil
  data.attack_hit_time = game.clock()
  
  if self:event_dispatch("单位-发动攻击", data) then
    return false
  end
  data.source:event_notify("单位-攻击出手", data)
  data.target:event_notify("单位-被攻击出手", data)
  
  if data.source.SpecialAttack then
    data.source:SpecialAttack(data)
  elseif self:isMelee() then
    self:melee_attack_start(data)
  else
    self:range_attack_start(data)
  end
  
  return true
end

return function()
  log("注册攻击事件")
  local j_trg = war3.CreateTrigger(function()
    local source = unit.j_unit(jass.GetAttacker())
    local target = unit.j_unit(jass.GetTriggerUnit())
    if not source or not target then
      return
    end
    source.last_attack_damage = {
      source = source,
      target = target,
      attack = true,
      common_attack = true,
      damage = source:get("攻击"),
      skill = false,
      damage_type = source:get_attack_type(),
      weapon = source:get_weapon(),
      attack_start_time = game.clock()
    }
    damage.new(source.last_attack_damage)
    source.last_attack_target = target
    target.last_get_attack_target = source
    source.last_attack_damage:on_attack_start()
  end)
  for i = 1, 16 do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_ATTACKED, nil)
  end
  local registry=require('game.map.damage.registry').new(Trg_Damage,
    function() return war3.CreateTrigger(nil,action_UNIT_DAMAGED) end,
    war3.DestroyTrigger,
    function(trg,u) jass.TriggerRegisterUnitEvent(trg,u.handle,jass.EVENT_UNIT_DAMAGED) end,
    function(fn) game.wait(0,fn) end)
  game.damage_registration_stats=function() return registry:stats() end
  game.register_damage_event=function(u) registry:add(u) end
  game.instance:event_path('damage-register')('单位-创建')(function(_,u)
    registry:add(u)
    if u._trg_acquired then war3.DestroyTrigger(u._trg_acquired) end
    u._trg_acquired=war3.CreateTrigger(nil,action_UNIT_ACQUIRED_TARGET)
    jass.TriggerRegisterUnitEvent(u._trg_acquired,u.handle,jass.EVENT_UNIT_ACQUIRED_TARGET)
  end)
  game.instance:event_path('damage-unregister')('单位-移除')(function(_,u)
    registry:remove(u)
    if u._trg_damaged then war3.DestroyTrigger(u._trg_damaged);u._trg_damaged=nil end
    if u._trg_acquired then war3.DestroyTrigger(u._trg_acquired);u._trg_acquired=nil end
  end)
end