
local mt = game.unit.__index
local unit = game.unit
local skill = game.skill_class
local skill_mt = skill.__index

local naive_type = type
local uuid_list = {}
local cur_uuid = 1
local cur_create_id = 1
local all_skill = table.auto_free_table("v")
--根据技能id获取技能
function get_skill_by_abilityid(id)
  return all_skill[id]
end
--显示技能刷新
function unit.__index:show_fresh()
  self:add_ability("A888")
  self:remove_ability("A888")
end
--获取魔法消耗值
function mt:get_cost(mana)
  return mana
end
--消耗魔法值
function mt:cost_mana(mana)
  local costed = self:get_cost(mana)
  local data = {costed = costed}
  if self:event_dispatch("单位-消耗魔法值", self, data) then
    if data.fatal then
      return false
    end
    return data.costed
  end
  local mana = self:get("魔法") - data.costed

  if mana < 0 then
    return false
  end
  if not game.config.wtf then
    self:set("魔法", mana)
  else
    return 0
  end
  return data.costed
end

--是否满足技能施法条件
--0代表绝大部分情况下
function mt:is_spell_front(data,skl)
  if not data or data==0 then
    return skl and not self:has_restriction("硬直") and not skl:is_cooling()
  end
  if data==1 then
    return not self:has_restriction("硬直") and not self:has_buff("冻结")
  end
  return false
end
--移除目标技能
function mt:remove_skill(...)
  local skill = self:find_skill(...)
  if skill then
    return skill:remove()
  end
  return false
end
--名字  技能类型
--查找目标技能
function mt:find_skill(name, skl_type)
  if not self.skills then
    return nil
  end
  if not skl_type then
    assert(type(name) == "string", "按槽位号查找技能必须指定类型")
    for type in pairs(self.skills) do
      local skill = self:find_skill(name, type)
      if skill then
        return skill
      end
    end
    return nil
  end
  if not self.skills[skl_type] then
    return nil
  end
  local t = self.skills[skl_type][name]
  if t and type(name) == "string" then
    return t[1]
  end
  do return t end
  for i, skill in pairs(self.skills[skl_type]) do
    if name == i or name == skill.name then
      return skill
    end
  end
  return nil
end
function mt:find_skill_pos(id,tp)
  for skl in self:each_skill() do
    print(975,skl,skl.slotid,id,skl.slot_type,tp)
    if skl.slotid == id and skl.slot_type==tp then
      return skl
    end
  end
end
--遍历所有技能
function mt:each_skill(type)
  if not self.skills then
    return function()
    end
  end
  local result = {}
  if type then
    if not self.skills[type] then
      return function()
      end
    end
    for key, v in pairs(self.skills[type]) do
      if naive_type(key) == "number" then
        table.insert(result, v)
      end
    end
  else
    for _, type_skills in pairs(self.skills) do
      for key, v in pairs(type_skills) do
        if naive_type(key) == "number" then
          table.insert(result, v)
        end
      end
    end
  end
  table.sort(result, function(a, b)
    return a.uuid < b.uuid
  end)
  local n = 0
  return function(t, v)
    n = n + 1
    return t[n]
  end, result
end

--停止施法
function mt:cast_stop()
  if self:event_dispatch("单位-施法被打断", self) then
    return
  end
  local wait
  for _, skill in self:each_cast() do
    wait = wait or {}
    table.insert(wait, skill)
  end
  if wait then
    for _, skill in ipairs(wait) do
      skill:stop()
    end
  end
end

--释放技能
function mt:cast_spell(name, level, target)

  local skl = self:find_skill(name, nil, true)
  skl = skl or self:add_skill(name, "隐藏")
  if level then
    skl:set_level(level)
  end
  if skl:get_level() == 0 then
    return
  end
  if skl:is_cooling() then
    return
  end
  if skl:get_cost() > self:get("魔法") then
    return
  end
  return skl:_cast_start({
    target = target,
    force_cast = 1,
    instant = 1
  })
end

--名字
--新名字
--替换技能
function mt:replace_skill(name, new_name, cool)
  local skl1 = self:find_skill(name, nil, true)
  local skl2 = self:find_skill(new_name, nil, true)
  if not skl1 then
    return false, "没有找到技能"
  end
  skl2 = skl2 or self:add_skill(new_name, "隐藏")
  skl1:remove_ability()
  skl2:remove_ability()
  if not self._order_skills then
    self._order_skills = {}
  end
  for order, skill in pairs(self._order_skills) do
    if skill == skl1 then
      self._order_skills[order] = nil
    elseif skill == skl2 then
      self._order_skills[order] = nil
    end
  end
  skl1.ability_id, skl2.ability_id = skl2.ability_id, skl1.ability_id
  skl1.slot_type, skl2.slot_type = skl2.slot_type, skl1.slot_type
  skl1.slotid, skl2.slotid = skl2.slotid, skl1.slotid
  self.skills[skl1.slot_type][skl1.slotid] = skl1
  self.skills[skl2.slot_type][skl2.slotid] = skl2
  skl2:set_level(skl1:get_level())
  skl2:update_data()
  skl1:add_ability()
  skl2:add_ability()
  local order = skl1:get_order()
  if order then
    self._order_skills[order] = skl1
  end
  local order = skl2:get_order()
  if order then
    self._order_skills[order] = skl2
  end
  if cool then
    skl2.spell_stack = skl1.spell_stack
    skl2:set_cast_cd(skl1:get_cast_cd())
    skl2:set_charge_cd(skl1:get_charge_cd())
  end
  skl1:fresh()
  skl2:fresh()
  skl1:_call_event("on_replaced")
  skl2:_call_event("on_replace")
  if skl1:is_ability_enable() then
    skl1:enable_ability()
  else
    skl1:disable_ability()
  end
  if skl2:is_ability_enable() then
    skl2:enable_ability()
  else
    skl2:disable_ability()
  end
  return true
end
--遍历正在释放的技能
function mt:each_cast(name)
  local skills = self._casting_list
  local t = {}
  if skills then
    for _, skill in ipairs(skills) do
      if not name or name == skill.name then
        table.insert(t, skill)
      end
    end
  end
  return ipairs(t)
end
--查找正在施法的技能
function mt:find_cast(name)
  local skills = self._casting_list
  if skills then
    for _, skill in ipairs(skills) do
      if not name or name == skill.name then
        return skill
      end
    end
  end
  return nil
end
--释放技能
function mt:cast(name, target, data)
  local skill = self:find_skill(name)
  if not skill then
    return false
  end
  return skill:cast(target, data)
end
--强制释放技能
function mt:force_cast(name, target, data)
  local skill = self:find_skill(name)
  if not skill then
    return false
  end
  data = data or {}
  data.force_cast = 1
  return skill:cast(target, data)
end
--判断是否正在释放技能
function mt:is_casting()
  return self._is_casting
end
--生成下一个UUID
function next_uuid(skill)
  local id = cur_uuid
  skill.uuid = id
  uuid_list[id] = skill
  cur_uuid = cur_uuid + 1
  return id
end
--根据UUID获取技能
function skill.from_uuid(uuid)
  return uuid_list[uuid]
end
--异步创建技能
function game.async_create_skill(name, data)
  data = data or {}
  if not game.skill[name] then
    log.error("技能模板注册失败", name)
    return false
  end
  local base_data = game.data.skill[name]
  if base_data == nil then
    log.warn("技能没有基础数据", name)
    return
  end
  if not data.slotid and base_data.slotid then
    data.slotid = base_data.slotid
  end
  data.name = name
  data.data = base_data
  for k, v in pairs(base_data) do
    if data[k] == nil then
      data[k] = v
    end
  end
  for k, v in pairs(game.skill[name]) do
    if data[k] == nil then
      data[k] = v
    end
  end
  local skill = setmetatable(data, skill)
  skill:init_skill()
  skill.uuid = false
  skill._is_async = true
  skill.__index = skill
  skill.owner = false
  if skill.cooldown_mode == 1 then
    if naive_type(skill.charge_max_stack) == "table" then
      skill.spell_stack = skill.charge_max_stack[1] or 1
    else
      skill.spell_stack = skill.charge_max_stack
    end
  end
  skill:init_tip_spawner()
  skill:update_data()
  local lv = skill.level
  skill.level = 0
  skill:upgrade(lv, true)
  skill:init_attribute()
  skill:fresh()
  game.instance:event_notify("技能-创建", skill, true)
  if skill.on_create then
    xpcall(skill.on_create, error_handle, skill)
  end
  return skill
end

--检查技能是否存在
function game.create_skill(name, data)
  data = data or {}
  if not game.skill[name] then
    log.error("技能模板注册失败", name)
    return false
  end
  local base_data = game.data.skill[name]
  if base_data == nil then
    log.warn("技能没有基础数据", name)
    return
  end
  if base_data.level_follow_hard then
    data.level = data.level or game.hard_level
  end
  if not data.slotid and base_data.slotid then
    data.slotid = base_data.slotid
  end
  data.name = name
  data.data = base_data
  for k, v in pairs(base_data) do
    if data[k] == nil then
      data[k] = v
    end
  end
  for k, v in pairs(game.skill[name]) do
    if data[k] == nil then
      data[k] = v
    end
  end
  local skill = setmetatable(data, skill)
  if skill.item then
    game.instance:event_notify("物品-技能即将构造", skill.item, skill)
  end
  skill:init_skill()
  skill.uuid = -1
  skill.create_id = cur_create_id
  cur_create_id = cur_create_id + 1
  skill.__index = skill
  skill.owner = false
  if skill.cooldown_mode == 1 then
    if naive_type(skill.charge_max_stack) == "table" then
      skill.spell_stack = skill.charge_max_stack[1] or 1
    else
      skill.spell_stack = skill.charge_max_stack
    end
  end
  skill:init_tip_spawner()
  skill:update_data()
  local lv = skill.level
  skill.level = 0
  skill:upgrade(lv, true)
  skill:init_attribute()
  skill:fresh()
  game.instance:event_notify("技能-创建", skill, false)
  if skill.on_create then
    xpcall(skill.on_create, error_handle, skill)
  end
  return skill
end
--重置技能等级
function skill_mt:reset_symbiotic_level()
  local skill = self
  local max = -1
  for skl, level in pairs(skill.symbiotic_parent) do
    max = math.max(max, level)
  end
  if max == -1 then
    skill:remove()
    return
  end
  if max ~= skill.level then
    skill:set_level(max)
  end
end
--更改目标技能在单位上的技能栏位置
function skill_mt:change_slot(type, slotid)
  self = self.parent_skill or self
  if type == "物品" then
    log.error("无法修改技能槽位为:" .. type)
    return
  end
  local u = self.owner
  if not u then
    log.error("技能修改槽位但是没有持有者", self)
    return
  end
  if not u.skills then
    u.skills = {}
  end
  if not u.skills[type] then
    u.skills[type] = {}
  end
  --没有指定栏位 则尝试分配
  if not slotid then
    self._do_not_retain_slotid = true
    for i = 1, #u.skills[type] + 12 do
      if not u.skills[type][i] then
        slotid = i
        break
      end
    end
  end
  --栏位冲突
  if u.skills[type][slotid] then
    log.error("该位置已有技能:", type, slotid, u.skills[type][slotid].name)
    return
  end
  --更新技能栏位相关信息 并排泄旧的
  if self._abil_index_key then
    all_skill[self._abil_index_key] = nil
    self._abil_index_key = nil
  end
  u.skills[self.slot_type][self.slotid] = nil
  table.removeValue(u.skills[self.slot_type][self.name], self)
  u.skills[type][slotid] = self
  if not u.skills[type][self.name] then
    u.skills[type][self.name] = {}
  end
  u.skills[type][self.name][#u.skills[type][self.name] + 1] = self
  local skill = self
  --更新技能能力
  if self.slot_type ~= "物品" and skill.ability_id then
    skill:remove_ability()
    local order = skill:get_order()
    if order then
      if not u._order_skills then
        u._order_skills = {}
      end
      u._order_skills[order] = nil
    end
  end
  skill.ability_id = skill.data.ability_id or u:get_owner():get_ability_id(type, slotid, u)
  skill.slot_type = type
  skill.slotid = slotid
  if skill.ability_id then
    local key = u.uuid .. "_" .. (skill.page_name or type) .. "_" .. skill.ability_id
    skill._abil_index_key = key
    all_skill[key] = skill
  end
  if type ~= "物品" and skill.ability_id then
    skill:add_ability()
    u:makePermanent(skill.ability_id)
    local order = skill:get_order()
    if order then
      if not u._order_skills then
        u._order_skills = {}
      end
      if u._order_skills[order] then
        log.error("技能指令冲突", order, u:get_name(), u._order_skills[order].name, skill.name, u._order_skills[order].ability_id, skill.ability_id)
      end
      u._order_skills[order] = skill
    end
  end
  u:event_notify("单位-技能槽位变动", u, skill)
  return skill
end
--将技能添加至目标单位的栏目当中
function unit.__index:carry_skill(skill, type, slotid)
  if not skill then
    return
  end
  assert(not skill.owner, "技能已有owner")
  assert(skill.uuid, "异步技能无法添加给单位!")
  type = type or skill.data.slot_type or "英雄"
  if not self.skills then
    self.skills = {}
  end
  if not self.skills[type] then
    self.skills[type] = {}
  end
  slotid = slotid or skill.slotid
  --分配栏位id
  if not slotid then
    skill._do_not_retain_slotid = true
    for i = 1, #self.skills[type] + 12 do
      if not self.skills[type][i] then
        slotid = i
        break
      end
    end
  end
  --该位置已有技能
  if self.skills[type][slotid] then
    log.error("该位置已有技能:", type, slotid, self.skills[type][slotid].name)
    return false
  end
  --更新技能栏位
  self:event_notify("单位-即将添加技能", self, skill, type, slotid)
  self.skills[type][slotid] = skill
  if not self.skills[type][skill.name] then
    self.skills[type][skill.name] = {}
  end
  self.skills[type][skill.name][#self.skills[type][skill.name] + 1] = skill
  skill.slot_type = type
  skill.slotid = slotid
  skill.owner = self
  next_uuid(skill)
  --处理技能的能力ID和技能位置
  skill.ability_id = skill.ability_id or self:get_owner():get_ability_id(type, slotid, self)
  if skill.ability_id then
    local key = self.uuid .. "_" .. (skill.page_name or type) .. "_" .. skill.ability_id
    skill._abil_index_key = key
    all_skill[key] = skill
  end
  if type ~= "物品" and skill.ability_id then
    skill:add_ability()
    self:makePermanent(skill.ability_id)
    local order = skill:get_order()
    if order then
      if not self._order_skills then
        self._order_skills = {}
      end
      if self._order_skills[order] then
        log.error("技能指令冲突", order, self:get_name(), self._order_skills[order].name, skill.name, self._order_skills[order].ability_id, skill.ability_id)
      end
      self._order_skills[order] = skill
    end
  end
  --判断是否重复的普通攻击技能
  if skill.attack_skill then
    if self.attack_skill then
      log.warn("给与了同一个单位多个普通攻击技能,旧的技能将被移除", self)
      self.attack_skill:remove()
    end
    self.attack_skill = skill
  end
  --技能初始化
  if skill:is_enable() then
    skill:enable_attribute()
  end
  skill:effect_init()
  if not skill.on_add_success then
    skill:_call_event("on_add")
    skill.on_add_success = true
  end
  if 1 < skill.level then
    skill:_call_event("on_upgrade")
    if not skill.item and skill.owner and self:is_hero() then
      self:event_notify("英雄-技能等级提升", self, skill, skill.level)
    end
  end
  --刷新技能状态相关
  skill:fresh()
  skill:reload_attribute_tip()
  if skill.cast_cd_target_time and game.clock() < skill.cast_cd_target_time then
    skill:set_cd((skill.cast_cd_target_time - game.clock()) / 1000)
  end
  skill.cast_cd_target_time = nil
  self:event_notify("单位-获得技能", self, skill)
  skill:_call_event("on_carry")
  return skill
end
--创建并添加技能到单位的技能栏中
function unit.__index:add_skill(name, type, slotid, data)
  local skill = game.create_skill(name, data)
  return self:carry_skill(skill, type, slotid)
end
function unit.__index:add_skill_async(name, type, slotid, data)
  local skill = game.async_create_skill(name, data)
  return self:carry_skill(skill, type, slotid)
end
--从单位身上删除某技能
function skill_mt:remove()
  self = self.parent_skill or self
  local hero = self.owner
  if not hero then
    return false
  end
  if not hero.skills then
    return false
  end
  local name = self.name
  if self._is_casting then
    self:stop()
  end
  --是否在技能栏中
  if hero.skills[self:get_type()][self.slotid] ~= self then
    log.error("技能位置不符", self.name, self:get_type(), self.slotid, hero.skills[self:get_type()][self.slotid].name)
  else
    hero.skills[self:get_type()][self.slotid] = nil
    local t = hero.skills[self:get_type()][self.name]
    if #t == 1 then
      hero.skills[self:get_type()][self.name] = nil
    else
      table.removeValue(hero.skills[self:get_type()][self.name], self)
    end
  end
  --处理普通攻击技能
  if self.attack_skill and hero.attack_skill == self then
    hero.attack_skill = nil
  end

  hero:event_notify("单位-失去技能", hero, self)
  --处理技能的效果和状态
  if self.on_add_success then
    self:_call_event("on_remove", true)
    self.on_add_success = nil
  end
  if self:get_type() ~= "物品" then
    local order = self:get_order()
    if order and hero._order_skills then
      hero._order_skills[order] = nil
    end
  end

  --移除技能计时器和相关属性
  if self.cast_cd_timer then
    self.cast_cd_target_time = game.clock() + self.cast_cd_timer:get_remaining()
    self.cast_cd_timer:remove()
    self.cast_cd_timer = nil
  end
  --清理排泄
  if self:get_type() ~= "物品" then
    self:remove_ability()
  end
  self:effect_remove()
  self:remove_trg()
  self:remove_timer()
  self:remove_attr()
  self:disable_attribute()
  self:reload_attribute_tip()
  self.owner = nil
  uuid_list[self.uuid] = nil
  self.uuid = -1
  if self._do_not_retain_slotid then
    self._do_not_retain_slotid = nil
    self.slotid = nil
  end
  if self._abil_index_key then
    all_skill[self._abil_index_key] = nil
    self._abil_index_key = nil
  end
  return true
end

game.skill_class.uuid_list = uuid_list
--根据UUID查找并强制释放技能
function game.cast_skill_by_uuid(uuid, target, data)
  local skl = uuid_list[uuid]
  if not skl then
    log.error("没有找到指定UUID对应SKILL:" .. uuid)
  end
  skl:cast_force(target, data or skl)
end
--路径打印信息
game.instance:event_path("script\\game\\map\\skill\\unit.lua:921")("技能-创建")(function(trg, skill, is_async)
  if not skill.symbiotic_skill then
    return
  end
  skill.symbiotic_skill_list = {}

  for _, data in ipairs(skill.symbiotic_skill) do
    local name = data[1]
    local level = data[2] or 1
    local skl_data = game.data.skill[name]
    if not skl_data then
      log.warn("没有找到唯一被动对应的技能:" .. name .. " | " .. skill.name)
    else
      if type(level) == "table" then
        level = level[skill:get_level()] or level[#level]
      end
      local skl
      if 1 <= level then
        if is_async then
          skl = game.async_create_skill(name, {
            level = level,
            symbiotic_skill = false,
            symbiotic_parent = skill
          })
        else
          skl = game.create_skill(name, {
            level = level,
            symbiotic_skill = false,
            symbiotic_parent = skill
          })
        end
      else
        skl = game.create_skill(name, {
          level = math.max(1, level),
          symbiotic_skill = false,
          symbiotic_parent = skill,
          symbiotic_skill_disable = true
        })
      end
      if skl then
        skill.symbiotic_skill_list[#skill.symbiotic_skill_list + 1] = skl
      end
    end
  end
end)

--用于刷新和排序单位的技能列表
local fresh_list = function(unit, list)
  --检查所有技能的可用性
  for index, skl in ipairs(list) do
    if skl.on_check_symbiotic_enable then
      local flag, ret = xpcall(skl.on_check_symbiotic_enable, error_handle, skl, unit)
      skl.symbiotic_skill_disable = flag and not ret
    end
  end

  --进行排序
  table.sort(list, function(a, b)
    if a.name == b.name then
      if a.level == b.level then
        if a.symbiotic_skill_disable and not b.symbiotic_skill_disable then
          return false
        elseif not a.symbiotic_skill_disable and b.symbiotic_skill_disable then
          return true
        end
        return a.create_id < b.create_id
      else
        return a.level > b.level
      end
    else
      return a.name < b.name
    end
  end)
  --处理技能的添加和移除
  local cur_name = ""
  for index, skl in ipairs(list) do
    if cur_name ~= skl.name then
      cur_name = skl.name
      local cur_skl = unit:find_skill(skl.name, "唯一被动")
      if cur_skl ~= skl then
        xpcall(function()
          if cur_skl then
            cur_skl:remove()
          end
          if not skl.symbiotic_skill_disable then
            unit:carry_skill(skl, "唯一被动")
          end
        end, error_handle)
      end
    end
  end
end

--刷新单位的唯一被动技能列表
game.instance:event_path("script\\game\\map\\skill\\unit.lua:1015")("单位-请求刷新唯一被动")(function(trg, unit)
  local list = unit:get_data("唯一被动列表")
  if not list then
    return
  end
  fresh_list(unit, list)
end)

--单位的技能槽位发生变化时，刷新唯一被动技能列表
game.instance:event_path("script\\game\\map\\skill\\unit.lua:1023")("单位-技能槽位变动")(function(trg, unit, skill)
  local list = unit:get_data("唯一被动列表")
  if not list then
    return
  end
  fresh_list(unit, list)
end)

--当单位获得新技能时，更新其唯一被动技能列表
game.instance:event_path("script\\game\\map\\skill\\unit.lua:1032")("单位-获得技能")(function(trg, unit, skill)
  local list = unit:get_data("唯一被动列表")
  if not list then
    list = {}
    unit:set_data("唯一被动列表", list)
  end
  if not skill.symbiotic_skill_list then
    return
  end
  for index, skl in ipairs(skill.symbiotic_skill_list) do
    list[#list + 1] = skl
  end
  fresh_list(unit, list)
end)

--当单位失去技能时，更新其唯一被动技能列表
game.instance:event_path("script\\game\\map\\skill\\unit.lua:1045")("单位-失去技能")(function(trg, unit, skill)
  local list = unit:get_data("唯一被动列表")
  if not list then
    list = {}
    unit:set_data("唯一被动列表", list)
  end
  if not skill.symbiotic_skill_list then
    return
  end
  local changed = false
  for index, skl in ipairs(skill.symbiotic_skill_list) do
    if skl.owner then
      skl:remove()
      changed = true
    end
    table.removeValue(list, skl)
  end
  if changed then
    fresh_list(unit, list)
  end
end)

--当技能的等级提升时，更新相关的关联技能
game.instance:event_path("script\\game\\map\\skill\\unit.lua:1066")("技能等级提升")(function(trg, skill)
  if not skill.symbiotic_skill then
    return
  end
  local changed = false
  for _, data in ipairs(skill.symbiotic_skill) do
    local name = data[1]
    local level = data[2] or 1
    if type(level) == "table" then
      level = level[skill:get_level()] or level[#level]
    end
    for index, skl in ipairs(skill.symbiotic_skill_list) do
      if skl.name == name then
        if skl.symbiotic_skill_disable and 0 < level then
          skl.symbiotic_skill_disable = nil
          changed = true
        end
        if skl.level ~= math.max(1, level) then
          skl:set_level(level)
          changed = true
        end
      end
    end
  end
  if skill.owner and changed then
    fresh_list(skill.owner, skill.owner:get_data("唯一被动列表"))
  end
end)
