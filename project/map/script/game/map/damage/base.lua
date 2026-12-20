

local jass = require("jass.common")
local slk = require("jass.slk")
local setmetatable = setmetatable
local tostring = tostring
local math = math
local ac_event_dispatch = game.event_dispatch
local ac_event_notify = game.event_notify
local table_insert = table.insert
local table_remove = table.remove

local damage = {}
game.damage = damage
local mt = {}
setmetatable(damage, mt)
damage.__index = mt
mt.__index = mt
mt.type = "damage"
mt.source = nil
mt.target = nil
mt.damage = 0
mt.current_damage = nil
mt.current_add = 0
mt.current_mul = 1
mt.success = true
mt.skill = nil
mt.common_attack = false
mt.attack = false
mt.aoe = false
mt.crit_flag = nil
mt.block_flag = nil
mt.dodge_flag = nil
mt.change_rate = 1
mt.weapon = false
mt.final_damage = 0
mt.disallow_crit = false
mt.disallow_drit = false
mt.disallow_damage_type_addition = false
mt.not_kill = false
mt.damage_type = false
mt.enable_attacker_events = true
mt.enable_damaged_events = true
mt.temp_life_steal = 0
mt.no_life_steal = false
mt.missile = nil
mt.no_active = false
mt.cost_heal_target = nil
mt.fake_source = nil
mt.fake_target = nil
mt.on_damage = nil
mt.DOT = nil
local empty = table.createReadOnlyTable({})
local UnitDamageTarget = jass.UnitDamageTarget
function mt:is_debuff()
  if not self.buff then
    return false
  end
  return self.buff.debuff==true
end
function mt:is_crit()
  return self.crit_flag
end

function mt:is_block()
  return self.block_flag
end

function mt:is_skill()
  return self.skill
end

function mt:is_attack()
  return self.attack
end

function mt:is_common_attack()
  return self.common_attack
end

function mt:is_aoe()
  return self.aoe
end

function mt:is_item()
  return self.skill and self.skill.item
end

function mt:get_damage()
  return self.damage
end

function mt:get_damage_type()
  return self.damage_type
end

function mt:mul(n)
  self.current_mul = self.current_mul * n
  log.warn("无效接口调用:damage:mul")
end

function mt:add(n)
  self.current_add = self.current_add + n
  log.warn("无效接口调用:damage:mul")
end

function mt:zone_ex(rate, chunk_name)
  if rate == 0 then
    return
  end
  if not self.mul_zone_ex then
    self.mul_zone_ex = {}
  end
  chunk_name = chunk_name or "default"
  self.mul_zone_ex[chunk_name] = (self.mul_zone_ex[chunk_name] or 0) + rate
end

function mt:get_zone_ex(chunk_name)
  if not self.mul_zone_ex then
    return 0
  end
  chunk_name = chunk_name or "default"
  return self.mul_zone_ex[chunk_name] or 0
end

function mt:get_zone_ex_rate()
  local sum = 1
  if not self.mul_zone_ex then
    return sum
  end
  for _, r in pairs(self.mul_zone_ex) do
    r = 1 + r / 100
    sum = sum * r
  end
  return sum
end

function mt:is_type(str)
  return self.damage_type == str
end

function mt:add_extra_attr(name, value)
  self[name] = (self[name] or 0) + value
end

function mt:get_source_attr(key)
  local sk = key .. "s"
  if not self[sk] then
    if self.source_attr_snap then
      self[sk] = self.source_attr_snap:get(key)
    else
      self[sk] = self.source:get(key)
    end
  end
  return self[sk] + (rawget(self, key) or 0)
end

function mt:get_target_attr(key)
  local tk = key .. "t"
  if not self[tk] then
    self[tk] = self.target:get(key)
  end
  return self[tk] + (rawget(self, key) or 0)
end

function mt:get_current_damage()
  return self.current_damage or self.damage or 0
end

function mt:add_current_damage(v)
  self.current_damage = self.current_damage + v
  return self.current_damage
end

function mt:set_current_damage(damage, damage_type)
  self.current_damage = damage
  self.damage_type = damage_type or self.damage_type
  return self
end

function mt:attach_damage(data)
  log.warn("无效接口调用:damage:attach_damage")
  do return end
  data = table.clone(data)
  for key, v in pairs(attach_data) do
    if data[key] == nil then
      data[key] = v
    end
  end
  if data.skill == nil then
    log.warn("附伤未添加来源技能", debug.traceback())
    data.skill = false
  end
  table.insert(self.current_damage, setmetatable(data, {__index = self}))
end

local on_life_steal = function(self)
  if not self:is_attack() then
    return
  end
  local life_steal = self.temp_life_steal
  if not life_steal or life_steal <= 0 then
    return
  end
  self.source:heal({
    heal = life_steal,
    skill = self.skill,
    damage = self,
    life_steal = true
  })
  if not self.source._life_steal_eff_time or self.source._life_steal_eff_time < game.clock() then
    game.effect_ex({
      name = "通用吸血",
      follow = self.source
    })
    self.source._life_steal_eff_time = game.clock() + 500
  end
end
local on_sound = function(self)
  local weapon = self.weapon
  if not weapon then
    return
  end
  weapon:on_hit(self)
end
local cost_shield = function(self)
  local target = self.cost_heal_target or self.target
  local effect_damage = self.current_damage
  local shields = target.shields
  if shields then
    while 0 < #shields do
      local shield = shields[1]
      if effect_damage < shield.life then
        shield.life = shield.life - effect_damage
        target:add("护盾", -effect_damage)
        return 0
      end
      effect_damage = effect_damage - shield.life
      shield:remove()
    end
  end
  return effect_damage
end
local on_texttag = function(self)
  if self.hide_texttag then
    return
  end
  local target = self.cost_heal_target or self.target
  if self.current_damage >= 1 then
    game.instance:event_notify("UI飘字", {
      type = "伤害",
      rate = self.current_damage / target:get("生命上限"),
      num = self.current_damage,
      point = target:get_point(),
      player1 = self.jump_show_all_player and game.player.self or self.source:get_controller(),
      player2 = target:get_controller(),
      source = self.source,
      target = target,
      crit = self.crit_flag,
      drit = self.drit_flag,
      aoe = self.aoe,
      damage_type = self.damage_type
    })
  end
end

function mt:kill()
  local target = self.cost_heal_target or self.target
  if target:has_restriction("免死") then
    target:set("生命", 1)
    return false
  end
  if target:event_dispatch("单位-即将死亡", self) then
    return false
  end
  self.killed = true
  return target:kill(self.source, self)
end

function mt:damage_end_callback(f)
  if not self.on_damage_end then
    self.on_damage_end = f
    return
  elseif type(self.on_damage_end) == "function" then
    self.on_damage_end = {
      self.on_damage_end
    }
  end
  table.insert(self.on_damage_end, f)
end

function mt:__tostring()
  return ("伤害: %s => %s  =>%.2f|%.2f skl:%s"):format(tostring(self.source), tostring(self.target), self.damage, self:get_current_damage(), tostring(self.skill and self.skill.parent_skill or self.skill))
end

local on_dodge = function(self)
  if self.dodge_flag ~= nil then
    return self.dodge_flag
  end
  if self.dodge_flag then
    if not self.DOT then
      self.target:event_notify("单位-闪避成功", self)
      self.source:event_notify("单位-攻击被闪避成功", self)
    end
    return true
  end
  -- local rate = self:get_target_attr("闪避值") / self:get_source_attr("命中值") * 100 - self:get_source_attr("命中率") + self:get_target_attr("闪避率")
  -- if 0 < rate and game.rnd.damage:determine(rate) then
  --   if not self.DOT then
  --     self.target:event_notify("单位-闪避成功", self)
  --     self.source:event_notify("单位-攻击被闪避成功", self)
  --   end
  --   self.dodge_flag = true
  --   return true
  -- else
  --   self.dodge_flag = false
  --   return false
  -- end
end

function mt:on_miss()
  if self.source:get_owner() ~= game.player.self and self.target ~= game.player.self.hero then
    return
  end
  local tag = self.target.damage_texttag_miss
  if tag and game.clock() - tag.time < 1000 then
    self.target.damage_texttag_miss.miss_count = self.target.damage_texttag_miss.miss_count + 1
    self.target.damage_texttag_miss:setText((self.source:get_owner():is_self() and "|cffe76c6c闪避 X" or "闪避 X") .. self.target.damage_texttag_miss.miss_count)
  else
    local x, y = self.target:get_point():get()
    local tag = game.texttag({
      player = self.source:get_owner(),
      string = self.source:get_owner():is_self() and "|cffe76c6c闪避" or "闪避",
      size = 12,
      position = game.point(x, y, 70),
      speed = 86,
      angle = 45,
      red = 50,
      green = 50,
      blue = 50,
      time = game.clock(),
      miss_count = 1
    })
    self.target.damage_texttag_miss = tag
  end
end

local on_block = function(self)
  -- if self.block_flag == nil then
  --   local rate = self:get_target_attr("格挡值") / self:get_source_attr("破格值") * 100 + self:get_target_attr("格挡率") - self:get_source_attr("破格率")
  --   self.block_flag = 0 < rate and game.rnd.damage:determine(rate)
  -- end
  return self.block_flag
end

function mt:on_block()
  self:zone_ex(-self:get_target_attr("格挡减伤"), "格挡减伤")
  if not self.DOT then
    self.target:event_notify("单位-格挡成功", self)
    self.source:event_notify("单位-攻击被格挡成功", self)
  end
  if self.source:get_owner() ~= game.player.self and self.target ~= game.player.self.hero then
    return
  end
  local tag = self.target.damage_texttag_block
  if tag and game.clock() - tag.time < 1000 then
    self.target.damage_texttag_block.miss_count = self.target.damage_texttag_block.miss_count + 1
    self.target.damage_texttag_block:setText((self.source:get_owner():is_self() and "|cffe7bc6c格挡 X" or "格挡X") .. self.target.damage_texttag_block.miss_count)
  else
    local x, y = self.target:get_point():get()
    local tag = game.texttag({
      player = self.source:get_owner(),
      string = self.source:get_owner():is_self() and "|cffe7bc6c格挡" or "格挡",
      size = 12,
      position = game.point(x, y, 70),
      speed = 86,
      angle = 45,
      red = 50,
      green = 50,
      blue = 50,
      time = game.clock(),
      miss_count = 1
    })
    self.target.damage_texttag_block = tag
  end
end

local on_crit = function(self)
  if self.crit_flag == nil then
    -- local rate = 0
    -- if self.damage_type == "物理" then
    --   rate = self:get_source_attr("物理暴击值") / self:get_target_attr("物理抗暴值") * 100 - self:get_target_attr("物理抗暴率") + self:get_source_attr("物理暴击率")
    -- elseif self.damage_type == "法术" then
    --   rate = self:get_source_attr("法术暴击值") / self:get_target_attr("法术抗暴值") * 100 - self:get_target_attr("法术抗暴率") + self:get_source_attr("法术暴击率")
    -- end
    -- self.crit_flag = 0 < rate and game.rnd.damage:determine(rate)
  end
  return self.crit_flag
end

function mt:on_crit()
  -- if self.damage_type == "物理" then
  --   self:zone_ex(self:get_source_attr("物理暴伤") - 100, "暴伤")
  -- elseif self.damage_type == "法术" then
  --   self:zone_ex(self:get_source_attr("法术暴伤") - 100, "暴伤")
  -- end
end

function mt:__call()
  
  local source, target = self.source, self.target
  self.success = false
  if not target or not target:is_alive() then
    return self
  end
  if not source then
    self.source = self.target
    source = target
    log.warn("伤害没有伤害来源", debug.traceback())
  end
  if not self.damage_type then
    log.warn("缺少伤害类型", debug.traceback())
    self.damage_type = "物理"
  end
  
  if not self.damage_center then
    if self.skill then
      self.damage_center = self.skill.target or self.skill.owner
    else
      self.damage_center = self.source
    end
    self.damage_center = self.damage_center:get_point()
  end
  if source:event_dispatch("伤害初始化", self) then
    return self
  end
  if target:event_dispatch("受到伤害初始化", self) then
    return self
  end
  
  source, target = self.source, self.target
  if source ~= target then
    if self.damage_type == "物理" then
      if target:has_restriction("物免") then
        return self
      end
    elseif self.damage_type == "法术" and target:has_restriction("魔免") then
      return self
    end
  end
  if on_dodge(self) then
    self:on_miss()
    return self
  end
  if self.skill == nil then
    log.warn("伤害没有传入技能或物品", debug.traceback())
    self.skill = false
  end
  
  self.current_damage = self.damage
  on_block(self)
  on_crit(self)
  if self.enable_attacker_events and not self.DOT and (self.fake_source and self.fake_source:event_dispatch("造成伤害开始", self) or source:event_dispatch("造成伤害开始", self)) then
    return self
  end
  if self.enable_damaged_events and not self.DOT then
    if self.fake_target then
      self.fake_target:event_notify("受到伤害效果", self)
    end
    target:event_notify("受到伤害效果", self)
  end
  
  self.current_damage = CalcDamage(self)
  
  if self.on_damage then
    if type(self.on_damage) == "table" then
      for index, f in ipairs(self.on_damage) do
        if f(self, index, #self.on_damage) then
          return self
        end
      end
    elseif type(self.on_damage) == "function" and self:on_damage(1, 1) then
      return self
    end
  end
  if on_block(self) then
    self:on_block()
  end
  if on_crit(self) then
    self:on_crit()
  end
  -- if self.damage_type ~= "真实" then
  --   self:zone_ex(100 * self:get_source_attr("破甲") / math.max(100, self:get_target_attr("护甲") * (1 - self:get_source_attr("无视护甲") / 100) - self:get_source_attr("护甲穿透")) - 100, "护甲减伤")
  --   self:zone_ex(self:get_source_attr("局内伤害加成") - math.min(60, self:get_target_attr("局内伤害减免")), "局内伤害加成")
  --   self:zone_ex(self:get_source_attr("局外伤害加成") - self:get_target_attr("局外伤害减免"), "局外伤害加成")
  --   self:zone_ex(self:get_target_attr("受到伤害增加"), "受到伤害增加")
  --   if self.damage_type == "物理" then
  --     self:zone_ex(self:get_source_attr("局内物理伤害加成") - self:get_target_attr("局内物理伤害减免"), "局内伤害加成")
  --     self:zone_ex(self:get_source_attr("局外物理伤害加成") - self:get_target_attr("局外物理伤害减免"), "局外伤害加成")
  --     self:zone_ex(self:get_source_attr("物理伤害增加"), "伤害增加")
  --     self:zone_ex(self:get_target_attr("物理伤害减少") - 100, "物理伤害减少")
  --   elseif self.damage_type == "法术" then
  --     self:zone_ex(self:get_source_attr("局内法术伤害加成") - self:get_target_attr("局内法术伤害减免"), "局内伤害加成")
  --     self:zone_ex(self:get_source_attr("局外法术伤害加成") - self:get_target_attr("局外法术伤害减免"), "局外伤害加成")
  --     self:zone_ex(self:get_source_attr("法术伤害增加"), "伤害增加")
  --     self:zone_ex(self:get_target_attr("法术伤害减少") - 100, "法术伤害减少")
  --     if not self:is_common_attack() then
  --       local a, b = self:get_source_attr("法术穿透"), self:get_target_attr("魔抗")
  --       if a <= b then
  --         self:zone_ex(-100 * (b - a) / (100 + b - a), "魔抗减伤")
  --       elseif a > b then
  --         self:zone_ex(100 * (a - b) / 100, "法穿增伤")
  --       end
  --     end
  --   end
  --   if self:is_common_attack() then
  --     self:zone_ex(self:get_source_attr("局内普攻伤害加成") - self:get_target_attr("局内普攻伤害减免"), "局内伤害加成")
  --     self:zone_ex(self:get_source_attr("局外普攻伤害加成") - self:get_target_attr("局外普攻伤害减免"), "局外伤害加成")
  --     self:zone_ex(self:get_source_attr("普攻伤害增加"), "伤害增加")
  --     self:zone_ex(self:get_target_attr("普攻伤害减少") - 100, "普攻伤害减少")
  --   end
  --   if self:is_skill() then
  --     self:zone_ex(self:get_source_attr("局内技能伤害加成") - self:get_target_attr("局内技能伤害减免"), "局内伤害加成")
  --     self:zone_ex(self:get_source_attr("局外技能伤害加成") - self:get_target_attr("局外技能伤害减免"), "局外伤害加成")
  --     self:zone_ex(self:get_source_attr("技能伤害增加"), "伤害增加")
  --     self:zone_ex(-self:get_source_attr("局内受到技能伤害减少"), "局内伤害加成")
  --     self:zone_ex(-self:get_source_attr("局外受到技能伤害减少"), "局外伤害加成")
  --     self:zone_ex(self:get_target_attr("技能伤害减少") - 100, "技能伤害减少")
  --   end
  --   if target:is_type("首领") then
  --     self:zone_ex(self:get_source_attr("局内BOSS伤害加成"), "局内伤害加成")
  --     self:zone_ex(self:get_source_attr("局外BOSS伤害加成"), "局外伤害加成")
  --   end
  --   if source:is_type("首领") then
  --     self:zone_ex(-self:get_target_attr("局内受到BOSS伤害减免"), "局内伤害加成")
  --     self:zone_ex(-self:get_target_attr("局外受到BOSS伤害减免"), "局外伤害加成")
  --   end
  -- end
  if self.current_damage > 1 then
    --self.current_damage = self.current_damage * self:get_zone_ex_rate()
  end
  if self.enable_attacker_events and not self.DOT and (self.fake_source and self.fake_source:event_dispatch("造成伤害即将结算", self) or source:event_dispatch("造成伤害即将结算", self)) then
    return self
  end
  if self.enable_damaged_events and (self.fake_target and self.fake_target:event_dispatch("受到伤害即将结算", self) or target:event_dispatch("受到伤害即将结算", self)) then
    return self
  end
  self.success = true
  local effect_damage = cost_shield(self)
  
  local cost_heal_target = self.cost_heal_target or self.target
  local life = cost_heal_target:get("生命")
 
  cost_heal_target:set_data("上次生命", life)
  self.effect_damage = effect_damage
  
  if target:event_dispatch("单位-即将扣除生命值", self) then
    return self
  end
  self.final_damage = math.min(self.effect_damage, life)
  self.temp_life_steal = math.min(self.temp_life_steal, self.final_damage)
  local lf = life - self.effect_damage
if lf <= 1e-9 then
    if self.not_kill then
      cost_heal_target:set("生命", 1)
      cost_heal_target._need_heal_timer = true
    elseif not self:kill() then
      cost_heal_target:set("生命", 1)
      cost_heal_target._need_heal_timer = true
    end

  else
    cost_heal_target:set("生命", lf)
    cost_heal_target._need_heal_timer = true
  end
  
  on_sound(self)
  on_texttag(self)
  if not self.DOT then
    on_life_steal(self)
  end
  
  if source ~= target then
    if self.fake_source then
      if self.enable_attacker_events and not self.DOT then
        self.fake_source:event_notify("造成伤害结束", self)
      end
      self.fake_source:event_notify("造成伤害结束-统计", self)
    end
    
    if self.enable_attacker_events and not self.DOT then
      source:event_notify("造成伤害结束", self)
    end
    source:event_notify("造成伤害结束-统计", self)
    source:get_owner():event_notify("玩家-造成伤害结束-统计", self, source:get_owner())
  end
  
  if not self.killed and self.enable_damaged_events and not self.DOT then
    if self.fake_target then
      self.fake_target:event_notify("受到伤害结束", self)
    end
    target:event_notify("受到伤害结束", self)
  end
  
  target:event_notify("受到伤害结束-统计", self)
  if self.on_damage_end then
    if type(self.on_damage_end) == "table" then
      for index, f in ipairs(self.on_damage_end) do
        if f(self, index, #self.on_damage_end) then
          return self
        end
      end
    elseif type(self.on_damage_end) == "function" and self:on_damage_end(1, 1) then
      return self
    end
  end
  source._last_damage_clock = game.clock()
  target._last_damaged_clock = game.clock()
  -- 生命属性的 setter 已同步原生生命，不再调用地图中不存在的 BJ 导出。
  return self
end

function mt:on_attack_start()
  self.source:event_notify("单位-攻击抬手", self)
  self.target:event_notify("单位-被攻击抬手", self)
end

function mt:on_attack_cast()
  self.source:event_notify("单位-攻击出手", self)
  self.target:event_notify("单位-被攻击出手", self)
end

function damage.init()
end

function damage.new(data)
  if type(data) ~= "table" or data.type and data.type ~= mt.type then
    log.error("伤害传入了错误的data", tostring(data))
  end
  setmetatable(data, mt)
  return data
end

return damage
