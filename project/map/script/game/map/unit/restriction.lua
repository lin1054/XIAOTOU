
local mt = game.unit.__index
local restriction_move = function(unit, flag)
  if flag then
    jass.SetUnitMoveSpeed(unit.handle, 0)
  else
    jass.SetUnitMoveSpeed(unit.handle, unit:get("移动速度"))
  end
end
local restriction_attack = function(unit, flag)
  if flag then
    unit:add_ability("Abun")
  else
    unit:remove_ability("Abun")
  end
end
local restriction_attacked = function(unit, flag)
  if flag then
    jass.UnitAddType(unit.handle, jass.UNIT_TYPE_ANCIENT)
  else
    jass.UnitRemoveType(unit.handle, jass.UNIT_TYPE_ANCIENT)
  end
end
local restriction_spell = function(self, flag)
  for skill in self:each_skill() do
    if skill:is_visible() and not skill.passive and (skill:get_type() == "英雄" or skill:get_type() == "通用") then
      skill:fresh_art()
    end
  end
  self:show_fresh()
end
local restriction_spelled = function(unit, flag)
end
local restriction_dead = function(unit, flag)
end
local restriction_stealth = function(unit, flag)
  if flag then
    --unit:forceInactive()
    unit:add_ability("A00E")
  else
    unit:remove_ability("A00E")
  end
end
local restriction_hide = function(unit, flag)
  jass.ShowUnit(unit.handle, not flag)
  if unit:has_restriction("蝗虫") then
    unit:remove_ability("Aloc")
    unit:add_ability("Aloc")
  end
end
local restriction_akari = function(unit, flag)
  if flag then
    jass.SetUnitFlyHeight(unit.handle, 999999, 0)
  else
    jass.SetUnitFlyHeight(unit.handle, unit.high, 0)
  end
end
local restriction_fly = function(unit, flag)
  if flag then
    japi.EXSetUnitMoveType(unit.handle, 4)
  elseif unit:has_restriction("幽灵") then
    japi.EXSetUnitMoveType(unit.handle, 16)
  else
    japi.EXSetUnitMoveType(unit.handle, 2)
  end
end
local restriction_collision = function(unit, flag)
  if unit:has_restriction("飞行") then
    return
  end
  if flag then
    japi.EXSetUnitMoveType(unit.handle, 16)
  else
    japi.EXSetUnitMoveType(unit.handle, 2)
  end
end
local restriction_stun = function(self, flag)
  if flag then
    self:add_restriction("硬直")
  else
    self:remove_restriction("硬直")
  end
end
local restriction_time_pause = function(self, flag)
  if flag then
    self.last_pause_clock = game.clock()
    self:add_restriction("硬直")
    self:pause_buff(true)
    self:pause_skill(true)
    self:pause_timer(true)
    game.wait_path("script\\game\\map\\unit\\restriction.lua:111")(0, function()
      self:set_animation_speed(0)
    end)
    self:set_facing(self:get_facing())
    self:event_notify("单位-时停开始", self)
  else
    self.paused_clock = self.paused_clock + game.clock() - self.last_pause_clock
    self:set_animation_speed(1)
    self:pause_timer(false)
    self:pause_skill(false)
    self:pause_buff(false)
    self:remove_restriction("硬直")
    self:event_notify("单位-时停结束", self)
  end
end

local restriction_time_pause_2 = function(self, flag)
  if flag then
    self.last_pause_clock = game.clock()
    self:pause_buff(true)
    self:event_notify("单位-时停开始", self)
  else
    self.paused_clock = self.paused_clock + game.clock() - self.last_pause_clock
    self:pause_buff(false)
    self:event_notify("单位-时停结束", self)
  end
end
local restriction_time_fake_pause = function(self, flag)
  if flag then
    self:add_restriction("硬直")
    game.wait_path("script\\game\\map\\unit\\restriction.lua:111")(0, function()
      self:set_animation_speed(0)
    end)
    self:set_facing(self:get_facing())
  else
    self:set_animation_speed(1)
    self:remove_restriction("硬直")
  end
end
local restriction_hard = function(self, flag)
  if flag then
    print("真正的添加了硬直",self)
    japi.EXPauseUnit(self.handle, true)
  else
    japi.EXPauseUnit(self.handle, false)
    print("真正的解除了硬直",self)
    if self._recover_skill then
      local skill = self._recover_skill
      self._recover_skill = nil
      skill[1]:cast_by_client(skill[2])
    end
  end
end
local restriction_god = function(self, flag)
  jass.SetUnitInvulnerable(self.handle, flag)
  if flag then
    self:add_restriction("物免")
    self:add_restriction("魔免")
  else
    self:remove_restriction("物免")
    self:remove_restriction("魔免")
  end
end
local restriction_constraint = function()
end
local restriction_ignore_damage = function(self, flag)
  if flag then
    self._ignore_damage_trg = self._ignore_damage_trg or self:event_path("script\\game\\map\\unit\\restriction.lua:165")("受到伤害初始化")(function(trg)
      return true
    end)
  elseif self._ignore_damage_trg then
    self._ignore_damage_trg:remove()
    self._ignore_damage_trg = nil
  end
end
local restriction_Aloc = function(self, flag)
  if flag then
    self:add_ability("Aloc")
  else
    self:remove_ability("Aloc")
  end
end
local restriction_type = {
  ["定身"] = restriction_move,
  ["缴械"] = restriction_attack,
  ["物免"] = restriction_attacked,
  ["禁魔"] = restriction_spell,
  ["魔免"] = restriction_spelled,
  ["免死"] = restriction_dead,
  ["隐身"] = restriction_stealth,
  ["隐藏"] = restriction_hide,
  ["隐藏2"] = restriction_hide,
  ["阿卡林"] = restriction_akari,
  ["飞行"] = restriction_fly,
  ["幽灵"] = restriction_collision,
  ["蝗虫"] = restriction_Aloc,
  ["晕眩"] = restriction_stun,
  ["时停"] = restriction_time_pause,
  ["时间暂停"] = restriction_time_pause_2,
  ['假时停'] = restriction_time_fake_pause,
  ["硬直"] = restriction_hard,
  ["无敌"] = restriction_god,
  ["禁锢"] = restriction_constraint,
  ["免伤"] = restriction_ignore_damage,
}

function mt:is_hard_restriction()
  return self:has_restriction("硬直")
end
function mt:remove_all_restriction()
  for c,v in pairs(restriction_type) do
    self:remove_restriction(c)
  end
end
function mt:add_restriction(name)
  if not restriction_type[name] then
    log.error("错误的限制类型", name)
    return 0
  end
  local res = self["限制"]
  if not res then
    res = {}
    self["限制"] = res
  end

  res[name] = (res[name] or 0) + 1
  if res[name] == 1 and restriction_type[name] then
    -- 不等于硬直 有护盾 不是玩家的单位
    if name ~= "硬直" and (self:get("护盾")or 0 )>0 and not self:get_owner():is_player() then
      res[name] = res[name] - 1 -- 取消计数器增加
      return 0
    end
     -- 判断韧性属性，若满足条件则不应用限制
    if math.random(1,100)<self:get("韧性") and name ~= "硬直" then
      print(self,"因为韧性属性未受到本次buff:",name,'返回该效果')
      res[name] = res[name] - 1 -- 取消计数器增加
      return 0
    else
        restriction_type[name](self, true)
    end
  end
  return res[name]
end

function mt:remove_restriction(name)
  if not restriction_type[name] then
    log.error("错误的限制类型", name)
    return 0
  end
  -- 这是亡羊补牢的方法
  -- if not self:has_restriction(name) then
  --   print(self,"自身当前不存在buff:",name,'返回该效果')
  --   return 0
  -- end

  local ihr = self:is_hard_restriction()
  local res = self["限制"]
  if not res then
    res = {}
    self["限制"] = res
  end
  -- 进行计数减少操作
  res[name] = (res[name] or 0) - 1


  -- 如果移除后计数器为0，执行对应的解除效果
  if res[name] == 0 and restriction_type[name] then
    restriction_type[name](self, false)
  end
  --print(213,res[name],name,self:get_show_name())

 -- 检查是否出现计数器错误（小于0），并修正为0
  if res[name] < 0 then
    print("计数错误", name, "计数器小于0 修正为0")
    --log.error("计数错误", name, "计数器小于0 修正为0")
    res[name] = 0
  end

  if ihr and not self:is_hard_restriction() then
    self:event_notify("单位-硬直结束", self)
  end
  return res[name]
end

function mt:has_restriction(name)
  if not restriction_type[name] then
    log.error("错误的限制类型", name)
    return false
  end
  local res = self["限制"]
  if not res then
    res = {}
    self["限制"] = res
  end
  return res[name] and 0 < res[name]
end

function mt:is_restriction()
  return self:has_restriction("晕眩")
end
