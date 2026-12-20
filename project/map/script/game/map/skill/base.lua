
local jass = require("jass.common")
local japi = require("jass.japi")
local slk = require("jass.slk")
local runtime = require("jass.runtime")
local setmetatable = setmetatable
local rawset = rawset
local rawget = rawget
local type = type
local xpcall = xpcall
local select = select
local table_concat = table.concat
local math_floor = math.floor
local math_ceil = math.ceil
local table_insert = table.insert
local table_remove = table.remove
local math_tointeger = math.tointeger
local CHARGE_FRAME = 30
local not_break_use_item = false
local skill = {}
setmetatable(skill, skill)
local mt = {}
skill.__index = mt
local default_data = {}
mt.type = "skill"
mt.name = ""
mt.cast_animation = nil
mt.max_level = 1
mt.level = 1
mt.extra_level = 0
mt.base_level = 0
mt.unit = nil
mt.slotid = nil
mt.passive = false
mt.ability_id = nil
mt.cost = 0
mt.cost_channel = 0
mt.costed_mana = 0
mt.cool = 0
mt.mana = 0
mt.extra_cd = nil
mt._cost_health = false
mt._cost_max_health = false
mt._cost_health_kill = false
mt.range = 0
mt.art = nil
mt.tip = nil
mt.data = nil
mt.cast_start_time = 0
mt.cast_channel_time = 0
mt.cast_shot_time = 0
mt.cast_finish_time = 0
mt.break_move = 1
mt.break_cast_start = 0
mt.break_cast_channel = 0
mt.break_cast_shot = 0
mt.break_cast_finish = 1
mt.break_order = 0
mt.instant = 1
mt.force_cast = 0
mt.casting_tag = nil
mt.disable_count = 0
mt.cooldown_mode = 0
mt.disallow_auto_cool = false
mt.charge_max_stack = 0
mt.spell_stack = 0
mt.show_stack = 0
mt.show_cd = 1
mt.show_charge = 0
mt.cost_stack = 1
mt.charge_cool = 0
mt.ignore_cool_save = false
mt.is_cast_flag = false
mt.pause_count = 0
mt.force = false
mt.slot_type = "隐藏"
mt.normal_animation = true
mt.plus_tip = false
mt.force_cost_lock = false
mt.attack_skill = false
mt._disable_count = 0
mt._ignore_cast_end_event = false
mt.ignore_cd = false
--生成技能描述字符串  uid、名称和等级
function skill:__tostring()
  return ("技能|%d %s Lv:%d"):format(self.uuid or -1, self:get_name(), self:get_level())
end

local cast__tostring = function(self)
  return ("施法表 %s Lv:%d"):format(self:get_name(), self:get_level())
end
local using_handle = {}
local get_dummy_handle = function(ability_id)
  if using_handle[ability_id] then
    return using_handle[ability_id]
  end
  game.dummy:add_ability(ability_id)
  local handle = japi.EXGetUnitAbility(game.dummy.handle, war3.string2id(ability_id))
  using_handle[ability_id] = handle
  game.dummy:wait_path("script\\game\\map\\skill\\base.lua:272")(0, function()
    game.dummy:setAbilityLevel(ability_id, 2)
    game.dummy:setAbilityLevel(ability_id, 1)
    game.dummy:remove_ability(ability_id)
    using_handle[ability_id] = nil
  end)
  return handle
end
local s0 = jass.ConvertUnitState(0)
--获取哈希地址
function mt:get_handle(not_dummy)
  if self.item then
    return japi.GetItemAbility(self.item.handle, 0)
  end
  if not not_dummy and self.item and self.item.abil_id then
    return get_dummy_handle(self.item.abil_id)
  end
  if not self.owner then
    return s0
  end
  if not self:is_visible() then
    return s0
  end
  if self.owner.removed then
    return s0
  end
  return japi.EXGetUnitAbility(self.owner.handle, war3.string2id(self.ability_id))
end

--必须是？？类型
function mt:is_type(name)
  return self.skill_type and self.skill_type[name]
end

--添加类型
function mt:add_type(name)
  if not self.skill_type then
    self.skill_type = {}
  end
  self.skill_type[name] = true
end

--移除类型
function mt:remove_type(name)
  if not self.skill_type then
    return
  end
  self.skill_type[name] = nil
end

--标签是？？
function mt:is_target_data(name)
  if name:find(",") then
    name = string.split(name, ",")
    for i = 1, #name do
      if self:is_tag(name[i]) then
        return true
      end
    end
  end
  if self.target_data then
    if type(self.target_data) == "string" then
      return self.target_data:find(name)
    end
  end
 
  return self.target_data and self.target_data[name]
end

--标签是？？
function mt:is_tag(name)
  if name:find(",") then
    name = string.split(name, ",")
    for i = 1, #name do
      if self:is_tag(name[i]) then
        return true
      end
    end
  end
  return self.tag and self.tag[name]
end

--必须是可见的
function mt:is_visible()
  if not self.owner then
    return false
  end
  return not self.removed and self.ability_id and not self:is_hide() and self.is_enable_ability
end

--必须是主动技能
function mt:is_active_skill()
  return not self.passive and not self.is_order and not self.is_spellbook
end

--获取技能名
function mt:get_name()
  return self.name
end

--获取技能类型
function mt:get_type()
  return self.slot_type
end

--获取技能位置id
function mt:get_slotid()
  return self.slotid
end

--读取技能相关数据
local read_value = function(self, cast_skill, key)
  local cur_data = self._level_data and self._level_data[self:get_level()]
  if cur_data and cur_data[key] then
    return cur_data[key]
  end
  local value = self[key]
  local dvalue = self.data[key]
  local tp = type(value)
  local dtp = type(dvalue)
  if value == nil then
    value = dvalue
    tp = dtp
  elseif tp ~= "function" and tp ~= "table" and (dtp == "function" or dtp == "table") then
    value = dvalue
    tp = dtp
  end
  if tp == "function" then
    value = value(cast_skill, self.owner)
    tp = type(value)
  end
  if tp == "table" and not value.type then
    local ctp = type(value[1])
    if ctp == "number" then
      if value[self:get_level()] == nil then
        value = value[#value]
      else
        value = value[self:get_level()]
      end
    elseif ctp == "string" and game.rnd.skill[value[1]] then
      if not self.inited_values then
        self:set("inited_values", {})
      end
      if not self.inited_values[key] then
        self.inited_values[key] = {}
      end
      if not self.inited_values[key][self:get_level()] then
        local rnd = game.rnd.skill
        if self.data_seed then
          if not self.data_seed_cur then
            self:set("data_seed_cur", game.rnd.fix1:seed(self.data_seed))
          else
            self:set("data_seed_cur", game.rnd.fix1:seed(self.data_seed_cur))
          end
          rnd = game.rnd.fix1
        end
        self.inited_values[key][self:get_level()] = rnd[value[1]](rnd, value[2], value[3], value[4])
        if self.data_seed then
          self:set("data_seed_cur", rnd.pref)
        end
      end
      value = self.inited_values[key][self:get_level()]
    end
  end
  return value
end
--添加技能buff
function mt:add_buff(buff, covered)
  assert(self.owner, "add_buff的skill没有owner")
  buff = buff or covered
  if not buff then
    return
  end
  if not self._bind_buffs then
    self:set("_bind_buffs", {})
  end
  table.insert(self._bind_buffs, buff)
  buff.bind_skill = self.parent_skill or self
end

--添加属性名
function mt:add_attr(name, val, cover)
  assert(self.owner, "add_attr的skill没有owner")
  if not self._attr_list then
    self:set("_attr_list", {})
  end
  local attr = self._attr_list
  local u = self.owner
  local dlt = val
  if cover then
    dlt = val - (attr[name] or 0)
    attr[name] = val
  else
    attr[name] = (attr[name] or 0) + dlt
  end
  u:add(name, dlt, self:get_base_title())
end

--移除属性名
function mt:remove_attr(name)
  assert(self.owner, "remove_attr的skill没有owner")
  if not self._attr_list then
    return
  end
  local attr = self._attr_list
  local u = self.owner
  if name then
    if not attr[name] then
      return
    end
    u:add(name, -attr[name], self:get_base_title())
    attr[name] = nil
  else
    for name, value in util.sortPairs(attr) do
      u:add(name, -value, self:get_base_title())
    end
    self:set("_attr_list", nil)
  end
end

--添加触发？也许
function mt:add_trg(trg)
  if not trg._extra_info then
    trg._extra_info = "skill.add_trg=" .. self.name
  else
    trg._extra_info = trg._extra_info .. " & skill.add_trg=" .. self.name
  end
  assert(self.owner, "add_trg的skill没有owner")
  if not self._trgs then
    self:set("_trgs", {})
  end
  table.insert(self._trgs, trg)
  if not self:is_enable() or self:is_cooling() then
    trg:disable()
  end
  return trg
end

--添加静态触发
function mt:add_static_trg(trg)
  if not trg._extra_info then
    trg._extra_info = "skill.add_static_trg=" .. self.name
  else
    trg._extra_info = trg._extra_info .. " & skill.add_static_trg=" .. self.name
  end
  assert(self.owner, "add_static_trg的skill没有owner")
  if not self._static_trgs then
    self:set("_static_trgs", {})
  end
  table.insert(self._static_trgs, trg)
  return trg
end

--添加计时器
function mt:add_timer(timer)
  if not timer._extra_info then
    timer._extra_info = "skill.add_timer=" .. self.name
  else
    timer._extra_info = timer._extra_info .. " & skill.add_timer=" .. self.name
  end
  assert(self.owner, "add_timer的skill没有owner")
  if not self._timers then
    self:set("_timers", {})
  end
  table.insert(self._timers, timer)
  if not self:is_enable() or self:is_cooling() then
    timer:pause()
  end
  return timer
end

--添加临时计时器
function mt:add_temp_timer(timer)
  if not timer._extra_info then
    timer._extra_info = "skill.add_temp_timer=" .. self.name
  else
    timer._extra_info = timer._extra_info .. " & skill.add_temp_timer=" .. self.name
  end
  --清除计时器
  function timer.on_remove()
    timer.on_remove = nil
    self:remove_timer(timer)
  end

  self:add_static_timer(timer)
  return timer
end

--添加静态计时器
function mt:add_static_timer(timer)
  if not timer._extra_info then
    timer._extra_info = "skill.add_static_timer=" .. self.name
  else
    timer._extra_info = timer._extra_info .. " & skill.add_static_timer=" .. self.name
  end
  assert(self.owner, "add_timer的skill没有owner")
  if not self._static_timers then
    self:set("_static_timers", {})
  end
  table.insert(self._static_timers, timer)
  return timer
end

--删除技能触发
function mt:remove_trg(trg)
  if trg then
    if self._trgs then
      local trgs = self._trgs
      for i = #trgs, 1, -1 do
        if trgs[i] == trg then
          table.remove(trgs, i):remove()
        end
      end
    end
    if self._static_trgs then
      local trgs = self._static_trgs
      for i = #trgs, 1, -1 do
        if trgs[i] == trg then
          table.remove(trgs, i):remove()
        end
      end
    end
  else
    if self._trgs then
      for i = 1, #self._trgs do
        table.remove(self._trgs, 1):remove()
      end
      self:set("_trgs", nil)
    end
    if self._static_trgs then
      for i = 1, #self._static_trgs do
        table.remove(self._static_trgs, 1):remove()
      end
      self:set("_static_trgs", nil)
    end
  end
end

--删除计时器
function mt:remove_timer(timer)
  if timer then
    if self._timers then
      local timers = self._timers
      for i = #timers, 1, -1 do
        if timers[i] == timer then
          table.remove(timers, i):remove()
        end
      end
    end
    if self._static_timers then
      local timers = self._static_timers
      for i = #timers, 1, -1 do
        if timers[i] == timer then
          table.remove(timers, i):remove()
        end
      end
    end
  else
    if self._timers then
      for i = 1, #self._timers do
        table.remove(self._timers, 1):remove()
      end
      self:set("_timers", nil)
    end
    if self._static_timers then
      for i = 1, #self._static_timers do
        table.remove(self._static_timers, 1):remove()
      end
      self:set("_static_timers", nil)
    end
  end
end

--删除buff
function mt:remove_buff(buff)
  if self._bind_buffs then
    if not buff then
      for i = 1, #self._bind_buffs do
        local buf = table.remove(self._bind_buffs, 1)
      end
      self:set("_bind_buffs", nil)
    else
      table.removeValue(self._bind_buffs, buff)
      buff.bind_skill = nil
    end
  end
end

--初始化技能
function mt:init_skill()
  if self.has_inited then
    return
  end
  self.has_inited = true
  local data = self.data
  if not data then
    data = {}
    self.data = data
  end
  for k, v in pairs(default_data) do
    if not data[k] then
      if type(v) == "table" and not v.type then
        data[k] = {}
        for k2, v2 in pairs(v) do
          data[k][k2] = v2
        end
      else
        data[k] = v
      end
    end
  end
  if data.cooldown_mode == 1 then
    if not data.show_stack then
      data.show_stack = 1
    end
    if not data.show_charge then
      data.show_charge = 1
    end
  end
  local max_level = self.max_level or self.data.max_level
  for k, v in pairs(data) do
    if mt[k] and type(v) == "table" and not v.type and max_level > #v and 1 < #v then
      log.warn("技能数据可能会缺失(等级和数据不匹配)", self.name, k)
    end
  end
end

--设置技能等级数据
function mt:init_level_data(level)
  level = level or self:get_level()
  if not self._level_data then
    self._level_data = {}
  end
  if self._level_data[level] then
    return self._level_data[level]
  end
  local cur_data = {}
  local pre_data = self._level_data[level - 1]
  if not pre_data and 1 < level then
    pre_data = self:init_level_data(level - 1)
  end
  local init_data = self._level_data[0]
  local base_data = self.data
  local attr = base_data.attribute
  self._level_data[level] = cur_data
  local data_seed = self.data_seed
  if 1 < level then
    data_seed = pre_data.data_seed_cur
  end
  data_seed = data_seed or 1
  local rnd = game.rnd.fix1
  local seed = rnd:seed(data_seed)
  if level == 1 then
    self.base_data_seed = seed
  end
  if not init_data then
    init_data = {}
    self._level_data[0] = init_data
    if attr and attr.mode == "随机生成" then
      local data = {}
      init_data.attribute = data
      data.base_count = type(attr.base_count) == "table" and game.read_rnd_value(attr.base_count, rnd) or attr
          .base_count or 0
      data.max_count = type(attr.max_count) == "table" and game.read_rnd_value(attr.max_count, rnd) or attr.max_count or
          0
      data.base_count = math.floor(0.5 + data.base_count)
      data.max_count = math.floor(0.5 + data.max_count)
    end
  end
  local dt = {}
  for key, value in pairs(base_data) do
    if type(value) == "table" and value.mode == "随机生成" and key ~= "attribute" then
      dt[key] = value
    end
  end
  if not table.is_empty(dt) then
    for key, value in util.sortPairs(dt) do
      if type(value) == "table" and value.mode == "随机生成" then
        if 1 < level then
          cur_data[key] = pre_data[key]
          local addition = value.upgrade or 0
          if type(addition) == "table" then
            cur_data[key] = cur_data[key] + game.read_rnd_value(addition, rnd)
          elseif type(addition) == "number" then
            cur_data[key] = cur_data[key] + addition
          else
            log.error("错误的数据类型", type(addition))
          end
          local dlt = cur_data[key] - init_data.level1data[key]
          cur_data["for_tip:" .. key] = string.format("%s(%s%s)", string.conver_number(cur_data[key]),
            0 <= dlt and "+" or "-", string.conver_number(dlt))
        else
          init_data.level1data = cur_data
          cur_data[key] = value.base or 0
          if type(cur_data[key]) == "table" then
            cur_data[key] = game.read_rnd_value(cur_data[key], rnd)
          elseif type(cur_data[key]) ~= "number" then
            log.error("错误的数据类型", type(cur_data[key]))
          end
        end
      end
    end
  end
  if attr and attr.mode == "随机生成" then
    local data = {}
    cur_data.attribute = data
    local init_attr = init_data.attribute
    if 1 < level then
      local count = attr.upgrade_count
      if type(count) == "table" then
        count = game.read_rnd_value(count, rnd)
      end
      local has_attr = init_attr.has_attr
      local fix_list = attr.upgrade_attr_fix or {}
      local rnd_list = table.clone(attr.upgrade_attr or {})
      for index, attr_data in ipairs(fix_list) do
        local key = attr_data[1]
        local value = attr_data[2]
        value = type(value) == "table" and game.read_rnd_value(value, rnd) or value or 0
        table.insert(data, { key, value })
        if not has_attr[key] then
          table.insert(init_attr.attr_list, key)
        end
        has_attr[key] = (has_attr[key] or 0) + value
        rnd_list[key] = nil
      end
      if type(count) == "number" and 0 < count then
        local removed
        for i = 1, count do
          if not removed and get_table_size(has_attr) - #fix_list >= init_attr.max_count then
            removed = {}
            for key, value in pairs(rnd_list) do
              if not has_attr[key] then
                table.insert(removed, key)
              end
            end
            for index, value in ipairs(removed) do
              rnd_list[value] = nil
            end
          end
          if table.is_empty(rnd_list) then
            log.warn("技能(升级)随机参数列表值数量不足", self.name)
            break
          end
          local key = rnd:by_weight_list(rnd_list)
          local attr_data = rnd_list[key]
          local value = type(attr_data.value) == "table" and game.read_rnd_value(attr_data.value, rnd) or attr_data
              .value or 0
          table.insert(data, { key, value })
          if not has_attr[key] then
            table.insert(init_attr.attr_list, key)
          end
          has_attr[key] = (has_attr[key] or 0) + value
          rnd_list[key] = nil
        end
      end
    else
      local has_attr = {}
      init_attr.has_attr = has_attr
      init_attr.attr_list = {}
      init_attr.base_attr_value = {}
      local fix_list = attr.base_attr_fix or {}
      local rnd_list = table.clone(attr.base_attr or {})
      for index, attr_data in ipairs(fix_list) do
        local key = attr_data[1]
        local value = attr_data[2]
        value = type(value) == "table" and game.read_rnd_value(value, rnd) or value or 0
        table.insert(data, { key, value })
        if not has_attr[key] then
          table.insert(init_attr.attr_list, key)
        end
        has_attr[key] = value
        init_attr.base_attr_value[key] = value
        rnd_list[key] = nil
      end
      if 0 < init_attr.base_count then
        for i = 1, init_attr.base_count do
          if not table.is_empty(rnd_list) then
            local key = rnd:by_weight_list(rnd_list)
            local attr_data = rnd_list[key]
            local value = type(attr_data.value) == "table" and game.read_rnd_value(attr_data.value, rnd) or
                attr_data.value or 0
            table.insert(data, { key, value })
            if not has_attr[key] then
              table.insert(init_attr.attr_list, key)
            end
            has_attr[key] = value
            init_attr.base_attr_value[key] = value
            rnd_list[key] = nil
          else
            log.warn("技能(初始化)随机参数列表值数量不足", self.name)
            break
          end
        end
      end
    end
  end
  cur_data.data_seed_cur = rnd.pref
  return cur_data
end

--读取rnd值
function game.read_rnd_value(value, rnd)
  return rnd[value[1]](rnd, value[2], value[3], value[4])
end

--获取slk表数据
function mt:get_slk(name, default)
  local ability_id = self.ability_id
  if not ability_id then
    return default
  end
  local ability_data = slk.ability[ability_id]
  if not ability_data then
    log.error("技能数据未找到", ability_id)
    return default
  end
  local data = ability_data[name]
  if data == nil then
    return default
  end
  if type(default) == "number" then
    return tonumber(data) or default
  end
  return data
end

local dclared_icons = {}
local get_dis_art = function(art)
  local file_name = art:match("[^\\]+$")
  if not file_name then
    return ""
  end
  if not dclared_icons[file_name] then
    dclared_icons[file_name] = art
    japi.EXDclareButtonIcon(art)
  elseif dclared_icons[file_name] ~= art then
  end
  return "ReplaceableTextures\\CommandButtonsDisabled\\DIS" .. file_name
end
local charge_icons = {}
local get_charge_art = function(art, rate)
  local file_name = art:match("[^\\]+$")
  if not file_name then
    return ""
  end
  file_name = rate .. "r_" .. file_name
  if not charge_icons[file_name] then
    charge_icons[file_name] = "blend\\" .. file_name
    japi.EXBlendButtonIcon("blend\\cool_" .. rate .. ".blp", art, charge_icons[file_name])
  end
  return charge_icons[file_name]
end
local stack_icons = {}
local get_stack_art = function(art, stack)
  local file_name = art:match("[^\\]+$")
  if not file_name then
    return ""
  end
  file_name = stack .. "s_" .. file_name
  if not stack_icons[file_name] then
    stack_icons[file_name] = "blend\\" .. file_name
    japi.EXBlendButtonIcon("blend\\stack_" .. stack .. ".blp", art, stack_icons[file_name])
  end
  return stack_icons[file_name]
end
--自定义图标混合
function mt:add_blend(file, type, priority)
  if not self._blends then
    self:set("_blends", {})
  end
  local blends = self._blends
  local blend = {
    file = file,
    type = type,
    priority = priority
  }
  local skill = self

  function blend:remove()
    if self.removed then
      return
    end
    self.removed = true
    for i, dest in ipairs(blends) do
      if blend == dest then
        table.remove(blends, i)
        if i == 1 then
          skill:fresh_art()
          if skill.owner then
            skill.owner:show_fresh()
          end
        end
        return
      end
    end
  end

  for i, dest in ipairs(blends) do
    if priority > dest.priority then
      table.insert(blends, i, blend)
      if i == 1 then
        self:fresh_art()
        self.owner:show_fresh()
      end
      return blend
    end
  end
  table.insert(blends, blend)
  self:fresh_art()
  if skill.owner then
    skill.owner:show_fresh()
  end
  return blend
end

--获取自定义图标混合名字
local blend_icons = {}
local get_blend_art = function(art, blends, type)
  local file
  for _, blend in ipairs(blends) do
    if blend.type == type then
      file = blend.file
      break
    end
  end
  if not file then
    return art
  end
  local file_name = art:match("[^\\]+$")
  if not file_name then
    return ""
  end
  local file_name = "blend\\blend_" .. type .. file .. "b_" .. file_name
  if not blend_icons[file_name] then
    japi.EXBlendButtonIcon("blend\\" .. type .. "\\" .. file .. ".blp", art, file_name)
    blend_icons[file_name] = true
  end
  return file_name
end

--	[使用指定图标]
--	[是否使用暗图标]
function mt:get_art(art, dis)
  self = self.parent_skill or self
  local art = art or self.art or ""
  if type(art) == "table" then
    art = art[self:get_level()] or ""
  end
  if dis or dis == nil and (not (self:is_enable() and self:get_level() ~= 0 and (not self:is_silent() or self.passive)) or self.disable_count and 0 < self.disable_count) then
    if self.show_stack == 1 then
      local stack = self.spell_stack
      if 9 < stack then
        stack = "9+"
      elseif stack < 0 then
        stack = 0
      end
      art = get_stack_art(art, stack)
    end
    art = get_dis_art(art)
  else
    if self._blends then
      art = get_blend_art(art, self._blends, "frame")
    end
    if self.show_charge == 1 then
      local max_charge_cd = self:get_max_charge_cd()
      local charge_cd = self:get_charge_cd()
      local rate
      if 0 < max_charge_cd then
        rate = math_floor((1 - charge_cd / max_charge_cd) * CHARGE_FRAME + 0.9)
      else
        rate = CHARGE_FRAME
      end
      if 0 >= self.spell_stack or rate <= 0 then
        rate = nil
      elseif rate > CHARGE_FRAME then
        rate = CHARGE_FRAME
      end
      if rate then
        art = get_charge_art(art, rate)
      end
    end
    if self.show_stack == 1 then
      local stack = self.spell_stack
      if 9 < stack then
        stack = "9+"
      elseif stack < 0 then
        stack = 0
      end
      art = get_stack_art(art, stack)
    end
  end
  return art
end

local a6 = jass.ConvertAllianceType(6)
--设置技能图标
function mt:set_art(art)
  self = self.parent_skill or self
  if not self.owner then
    return
  end
  local is_not_shop = not self.is_shop_item or game.is_local_player_selecting_store() ~= self.owner
  if is_not_shop and (not self.owner or not jass.GetPlayerAlliance(self.owner:get_owner().handle, game.player.self.handle, a6)) then
    return
  end
  if is_not_shop and self.owner ~= self.owner:get_owner().selected then
    return
  end
  if not self:is_visible() then
    return
  end
end

--刷新技能图标
function mt:fresh_art()
  self:set_art(self:get_art())
end

-- 格式化数字
local format_number = function(v, self)
  if type(v) ~= "number" then
    if type(v) == "table" then
      return "未初始化"
    end
    return v or "0"
  end
  return math_tointeger(v) or ("%.1f"):format(v)
end
-- 格式化数组
-- 数据
-- 数组
-- 高亮等级
local key_color = game.data.skill["tip自动上色"].by_key
local format_table = function(self, data, hero, level, need_level)
  if not need_level then
    return "|cffffcc00" .. format_number(data[level], self) .. "|r"
  end
  local str = ""
  if level == 1 and not need_level then
    for i = level, self.ui_hide_next_level_data and level or math.min(#data, level + 1) do
      if i == level then
        str = str .. "|cffffcc00" .. format_number(data[i], self) .. "|r|cff888888"
      else
        str = str .. "/" .. format_number(data[i], self)
      end
    end
    str = str .. "|r"
  elseif need_level then
    str = "|cff888888"
    for i = 1, #data do
      if i == level then
        if 1 < i then
          str = str .. "/"
        end
        str = str .. "|r|cffffcc00" .. format_number(data[i], self) .. "|r|cff888888"
      else
        str = str .. "/" .. format_number(data[i], self)
      end
    end
    str = str .. "|r"
  else
    str = "|cff888888"
    for i = level, self.ui_hide_next_level_data and level or math.min(#data, level + 1) do
      if i == level then
        str = str .. "|r|cffffcc00" .. format_number(data[i], self) .. "|cff888888"
      else
        str = str .. "/" .. format_number(data[i], self)
      end
    end
    str = str .. "|r"
  end
  return str
end

-- 格式化函数
-- 技能数据
-- 函数
local format_function = function(self, func, hero, level, need_level)
  local t = {}
  local max_level = self.max_level
  local current_level
  local data = setmetatable({}, {
    __index = function(data, key)
      local v = self.data[key] or self[key]
      local vt = type(v)
      if vt == "table" then
        if not v.type and (type(v[1]) == "number" or type(v[1]) == "string") then
          return v[current_level]
        else
          return v
        end
      elseif vt == "function" then
        return v(data, hero)
      else
        return format_number(v, self)
      end
    end
  })
  local flag = false
  if need_level or level == 0 then
    for i = 1, max_level do
      current_level = i
      t[i] = func(data, hero)
      if 1 < i and t[i] ~= t[1] then
        flag = true
      end
    end
  else
    current_level = level
    t[level] = func(data, hero)
  end
  if flag then
    return format_table(self, t, hero, level, need_level)
  else
    return t[level] or t[1]
  end
end
-- 格式化字符串
-- 技能数据
-- 字符串
-- 单位
-- [技能等级]
-- [需要扩展等级数据]
local function format_string(self, str, hero, level, need_level)
  return str:gsub([[
?hide%<(.-)%>]], function(arg)
    if ui.is_holding("SHIFT") then
      return arg
    else
      return ""
    end
  end):gsub("cal%{(.-)%}", function(arg)
    local unit = self.cal_owner or self.owner
    if not unit then
      return arg:gsub("%*", "×")
    end
    local code = "return " .. arg:gsub("'(.-)'", function(key)
      if self[key] then
        key = tostring(self[key])
      end
      if tonumber(key) then
        return key
      end
      if game.is_attribute_name(key) then
        key = unit:get(key)
      end
      return key
    end)
    code = code:gsub("%%(%d)", function(v)
      return "/100*" .. v
    end)
    code = code:gsub("%%", "/100")
    local f, err_msg = load(code, "cal", "t", {})
    if not f then
      log.warn("技能tip生成错误,公式无法计算:" .. err_msg, code)
      return arg:gsub("%*", "×")
    end
    local ok, result = pcall(f)
    if not ok then
      log.warn("技能tip生成错误,公式无法计算:" .. result, code)
      return arg:gsub("%*", "×")
    end
    result = "|cFFf7af25" .. string.conver_number(result) .. "|r"
    if ui.is_holding("SHIFT") then
      return result .. "=(" .. arg:gsub("%*", "×") .. ")"
    else
      return result
    end
  end):gsub("'(.-)'", function(name)
    local color
    for k, v in pairs(key_color) do
      if name:find(k) then
        color = v
        break
      end
    end
    color = color or key_color["默认颜色"]
    local v = self[name]
    local dv = self.data[name]
    local dvt = type(dv)
    if not v or dvt == "function" or dvt == "table" then
      v = dv
    end
    local cur_data = self._level_data and self._level_data[level or self:get_level()]
    local color_flag
    if cur_data and cur_data[name] then
      if need_level then
        v = {}
        for i = 1, self.max_level do
          if i == self.level then
            v[#v + 1] = "|cFFf7af25" .. format_number(self.inited_values[name][i], self) .. "|r"
          else
            v[#v + 1] = "|cff949494" .. format_number(self.inited_values[name][i], self) .. "|r"
          end
        end
        v = table.concat(v, "/")
        return v
      end
      v = ui.holdingKeys.ALT and cur_data["for_tip:" .. name] or cur_data[name]
    end
    local vt = type(v)
    if name == "cool" and vt == "number" and self.owner and not self.ignore_cool_save then
      v = self.owner:getSkillCool(v)
    end
    if self.inited_values and self.inited_values[name] and self.inited_values[name][level or self:get_level()] then
      if not need_level then
        v = format_number(self.inited_values[name][level or self:get_level()], self)
        color_flag = true
      else
        v = {}
        for i = 1, self.max_level do
          if i == self.level then
            v[#v + 1] = "|cFFf7af25" .. format_number(self.inited_values[name][i], self) .. "|r"
          else
            v[#v + 1] = "|cff949494" .. format_number(self.inited_values[name][i], self) .. "|r"
          end
        end
        v = table.concat(v, "/")
      end
    elseif vt == "function" then
      v = format_function(self, v, hero, level, need_level, color)
      vt = type(v)
      color_flag = true
    elseif vt == "table" then
      return format_table(self, v, hero, level, need_level, color)
    elseif vt == "number" then
      v = format_number(v, self)
      color_flag = true
    elseif vt == "string" then
      if self[vt] or self.data[vt] then
        v = format_string(self, v, hero, level, need_level, color)
        color_flag = false
      else
        color_flag = true
      end
    else
      v = tostring(v)
    end
    v = tostring(v)
    if color_flag then
      return "|c" .. color .. v .. "|r"
    else
      return v
    end
  end):gsub("%{(.-)%}", function(arg)
    arg = string.utf8_split(arg, ",")
    for i = 1, #arg do
      arg[i] = arg[i]:gsub("|c........", ""):gsub("|r", "")
      arg[i] = tonumber(arg[i]) or arg[i]
    end
    local ret = "|cffff3333[格式错误]|r"
    pcall(function()
      if 2 <= #arg then
        ret = game.get_attr_add_fmt(table.unpack(arg))
      else
        ret = game.get_attr_val_fmt(table.unpack(arg))
      end
    end)
    return ret
  end)
end
--获取简单提示
function mt:get_simple_tip(hero, level, need_level)
  if self.tip_relation then
    local skill = hero:find_skill(self.tip_relation, nil, true) or game.skill[self.tip_relation]
    if skill then
      return skill:get_simple_tip(hero, level, need_level), S("隔断")
    end
  end
  level = level or self:get_level()
  local tip = self.tip or self.data.tip or ""
  if type(tip) == "function" then
    tip = format_function(self, tip, hero, level, need_level)
  end
  tip = tip and format_string(self, tip, hero, level, need_level)
  if game.config["禁用技能"][self.name] then
    tip = "|cffff6d6d该技能暂时禁用,敬请谅解|r|n" .. tip
  end
  return tip, S("隔断")
end

--获取属性提示
function mt:get_attr_tip(hero, level, need_level)
  if need_level or ui.is_holding("SHIFT") then
    
    return self:get_attr_tip_need_level(hero, level), S("隔断")
  end
  local s = not self.hide_attribute_tip and self.attribute_tip or ""
  return s, S("隔断")
end

local extra_tip_sort = function(a, b)
  return a[1] > b[1]
end
--初始化提示生成器
function mt:init_tip_spawner()
  self:set("_tip_spawner", {
    {
      10.50001,
      self.get_attr_tip,
      false
    },
    {
      9.50001,
      self.get_simple_tip,
      true
    },
    {
      8.50001,
      self.get_symbiotic_skill_tip,
      false
    },
    {
      7.50001,
      self.get_gray_tip,
      false
    },
    {
      6.50001,
      self.get_skillinfo_tip,
      false
    }
  })
end

--获取灰色提示？？
function mt:get_gray_tip()
  return self.gray_tip or "", S("隔断")
end

--获取技能信息提示
function mt:get_skillinfo_tip()
  local str = {}
  local flag = not not (self.data.tip or ""):find("cal{")
  flag = flag or not not (self.data.tip or ""):find("hide<")
  local lvl = self:get_show_level()
  for key, value in util.sortPairs(self.data) do
    if type(value) == "table" and value.sklinfo then
      local this_val = {}
      for i = lvl, math.min(lvl + 2, #value) do
        if i == lvl then
          this_val[#this_val + 1] = "|cffffffff" .. string.conver_number(value[i]) .. "|r"
        else
          this_val[#this_val + 1] = "|cff888888" .. string.conver_number(value[i]) .. "|r"
        end
      end
      str[#str + 1] = value.sklinfo .. ": " .. table.concat(this_val, "/")
    end
  end
  if (flag or 0 < #str) and not ui.is_holding("SHIFT") and not self.tip_ignore_shift then
    return "|cff888888按住|cffbbbbbbShift|r|cff888888查看详细信息|r", S("隔断")
  end
  return table.concat(str, "\n"), S("隔断")
end

--添加提示文本
function mt:add_tip_spawner(msg, level, always_show)
  level = level or 10
  always_show = always_show == nil and true or not not always_show
  if not self._tip_spawner then
    self:set("_tip_spawner", {
      {
        level,
        msg,
        always_show
      }
    })
  else
    repeat
      local flag = true
      for _, value in ipairs(self._tip_spawner) do
        if value[1] == level then
          log.warn("tip_level存在重复:level=" .. level)
          level = level + 0.001
          flag = false
        end
      end
    until flag
    table.insert(self._tip_spawner, {
      level,
      msg,
      always_show
    })
  end
  table.sort(self._tip_spawner, extra_tip_sort)
end

--移除提示文本
function mt:remove_tip_spawner(msg)
  if not self._tip_spawner then
    return
  else
    for i = #self._tip_spawner, 1, -1 do
      if self._tip_spawner[i][2] == msg then
        table.remove(self._tip_spawner, i)
      end
    end
  end
end

--生成提示
function mt:spawn_tip(hero, level, need_level)
  if not self._tip_spawner then
    return ""
  end
  local s = {}
  for index, data in ipairs(self._tip_spawner) do
    local str, gd
    data = data[2]
    if type(data) == "function" then
      str, gd = data(self, hero, level, need_level)
    else
      str = tostring(data)
    end
    if str and 0 < #str then
      if gd and 0 < #s and s[#s] ~= gd then
        table.insert(s, gd)
      end
      table.insert(s, str)
    end
  end
  if #s == 0 then
    return ""
  end
  return table.concat(s, "\n")
end

--生成简单提示文本
function mt:spawn_simple_tip(hero, level, need_level)
  if not self._tip_spawner then
    return ""
  end
  local s = {}
  local need_gd = {}
  local gd = S("隔断")
  for index, data in ipairs(self._tip_spawner) do
    if data[3] then
      local str, flag
      data = data[2]
      if type(data) == "function" then
        str, flag = data(self, hero, level, need_level)
        need_gd[#s + 1] = not not flag
      else
        str = tostring(data)
      end
      if str and 0 < #str then
        table.insert(s, str)
      end
    end
  end
  for i = #s, 1, -1 do
    if need_gd[i] then
      table.insert(s, i + 1, gd)
      table.insert(s, i - 1, gd)
    end
  end
  for i = #s, 1, -1 do
    if s[i] == gd and s[i + 1] == gd then
      table.remove(s, i)
    end
  end
  if #s == 0 then
    return ""
  end
  return table.concat(s, "\n")
end

function mt:get_base_tip(hero, level, need_level)
  if self.is_order then
    return self:get_simple_tip(hero, level, need_level)
  end
  level = level or self:get_level()
  local tip = self:get_simple_tip(hero, level, need_level)
  tip = tip or ""
  return tip
end

mt.get_base_tip = mt.spawn_simple_tip
--获取共同技能提示？
function mt:get_symbiotic_skill_tip(hero, level, need_level)
  if not self.symbiotic_skill_list then
    return ""
  end
  local str = {}
  for index, skl in ipairs(self.symbiotic_skill_list) do
    local s = skl:get_tip(hero, level, need_level)
    if s and 0 < #s and s ~= "技能无描述" then
      if skl.symbiotic_skill_disable then
        s = "|cff808080ｧ" .. string.remove_color(s) .. "|r"
      elseif not skl.owner and self.owner then
        s = "|cffa0a0a0ｨ" .. string.remove_color(s) .. "|r"
      end
      table.insert(str, s)
    end
  end
  return table.concat(str, "|n"), S("隔断")
end

--获取技能提示
function mt:get_tip(hero, level, need_level)
  if self.is_order then
    return self:get_simple_tip(hero, level, need_level)
  end
  level = level or self:get_level()
  local tip = self:get_simple_tip(hero, level, need_level)
  tip = tip or ""
  if self.custome_tip then
    self:get_symbiotic_skill_tip()
  else
    if not self.hide_attribute_tip and self.attribute_tip and type(self.attribute_tip) == "string" then
      local s = self:get_attr_tip()
      if 0 < #s then
        if tip == "技能无描述" then
          tip = ""
        end
        tip = tip .. (0 < #tip and "|n" .. "|n" or "") .. s
      end
    end
    local s = self:get_symbiotic_skill_tip()
    if 0 < #s then
      if tip == "技能无描述" then
        tip = ""
      end
      tip = tip .. (0 < #tip and "|n" or "") .. s
    end
  end
  return tip
end

mt.get_tip = mt.spawn_tip
--获取技能标题
function mt:get_simple_title(hero)
  if self.title_relation then
    local skill = hero:find_skill(self.title_relation, nil, true) or game.skill[self.title_relation]
    if skill then
      return skill:get_simple_title(hero)
    end
  end
  local title = self.title or self.data.title or self.name
  if type(title) == "function" then
    title = format_function(self, title, hero, self:get_level())
  end
  title = title and format_string(self, title, hero, self:get_level())
  return title
end

--获取技能标题
function mt:get_title(hero)
  if self.real_title then
    return self.real_title
  end
  local title = self:get_simple_title(hero)
  title = (title or "") .. self:get_hotkey_tip(hero)
  if self.is_order then
    return title
  end
  title = title .. self:get_level_tip(hero)
  return title
end

function mt:get_title_store(hero)
  if self.real_title then
    return self.real_title
  end
  local title = self:get_simple_title(hero)
  title = (title or "") .. self:get_hotkey_tip(hero)
  if self.is_order then
    return title
  end
  --title = title .. self:get_level_tip_store(hero)
  return title
end

--获取普通标题
function mt:get_base_title(hero)
  if self.real_title then
    return self.real_title
  end
  local title = self:get_simple_title(hero)
  if self.is_order then
    return title
  end
  return title
end

--获取添加显示技能级别
function mt:get_show_level()
  return self:get_level() + self.base_level
end

--获取添加显示技能最大级别
function mt:get_show_max_level()
  return self.max_level + self.base_level
end

function mt:get_level_tip(hero)
  if self:get_level() == 0 or self.max_level <= 1 or self.ui_hide_level_data then
    return ""
  end
  return string.format(" Lv%d", self:get_show_level())
end

function mt:get_level_tip_store(hero)
  if self:get_level() == 0 or self.max_level <= 1 or self.ui_hide_level_data then
    return ""
  end
  return string.format(" 剩余次数:%d", self:get_show_level())
end

function mt:get_hotkey_tip(hero)
  if self.hot_key == false then
    return ""
  end
  local hk = self.hot_key or self:get_hotkey(hero)
  if hk and not self.passive and hk:find("%w") then
    return "(|cffffcc00" .. hk .. "|r)"
  end
  return ""
end

function mt:get_hotkey()
  local hero = self.owner
  if not hero then
    return
  end
  if self.passive then
    return ""
  end
  local key = self.key or self:get_slk("Hotkey", "")
  return key
end

function mt:set_hotkey(key)
  if not self.owner then
    return
  end
  local is_shop = not self.is_shop_item or game.is_local_player_selecting_store() ~= self.owner
  if is_shop and (not self.owner or not jass.GetPlayerAlliance(self.owner:get_owner().handle, game.player.self.handle, a6)) then
    return
  end
  japi.EXSetAbilityDataInteger(self:get_handle(true), 1, 200, key and key:byte() or 0)
end

function mt:get_orderid()
  if not self.owner then
    return
  end
  local ability_id = self.ability_id
  if not ability_id then
    return nil
  end
  local ability_data = slk.ability[ability_id]
  if not ability_data then
    return nil
  end
  local order = ability_data.Order
  if order ~= "channel" then
    if order == "" then
      return nil
    end
    return war3.order2id[order]
  end
  local order = ability_data.DataF1
  if order == "" then
    return nil
  end
  return war3.order2id[order]
end

--获取顺序
function mt:get_order()
  if not self.owner then
    return
  end
  local type = self:get_type()
  local ability_id = self.ability_id
  if not ability_id then
    return nil
  end
  local ability_data = slk.ability[ability_id]
  if not ability_data then
    return nil
  end
  local order = ability_data.Order
  if order ~= "channel" then
    if order == "" then
      return nil
    end
    return type .. order
  end
  local order = ability_data.DataF1
  if order == "" then
    return nil
  end
  return type .. order
end

--获取技能CD提示
function mt:get_cd_tip(hero, level, need_level)
  if self.simple_tip then
    return ""
  end
  local word
  if self.cooldown_mode == 0 then
    word = "冷却时间"
  else
    word = "充能时间"
  end
  local cool = format_function(self, self.get_max_cd, hero, level, need_level)
  if type(cool) == "table" then
    cool = format_table(self, cool, hero, level, need_level)
  end
  if cool == 0 then
    return ""
  end
  return [[

|cff3399ff]] .. word .. "|r: " .. format_number(cool, self)
end

local event_name = {
  on_add = "获得",
  on_remove = "失去",
  on_cast_start = "施法开始",
  on_cast_break = "施法打断",
  on_cast_channel = "施法引导",
  on_cast_shot = "施法出手",
  on_cast_finish = "施法完成",
  on_cast_stop = "施法停止",
  on_cast_end = "施法结束"
}
--获取施法类型
function mt:get_spell_type()
  local tt = self.target_type
  if self.passive then
    return "被动"
  end

  if tt == self.TARGET_TYPE_NONE then
    for name, str in pairs(event_name) do
      if self[name] or self.item and self.item[name] then
        return "主动"
      end
    end
    return "被动"
  end
  return "主动"
end

--获取模板技能类型提示
function mt:get_target_type_tip()
  if self.simple_tip then
    return ""
  end
  if self.passive or self:get_spell_type() == "被动" then
    return "技能: 被动"
  end
  local tt = self.target_type
  if tt == self.TARGET_TYPE_NONE then
    return "技能: 无目标"
  elseif tt == self.TARGET_TYPE_POINT then
    return "技能: 地面点"
  elseif tt == self.TARGET_TYPE_UNIT then
    return "技能: 单位目标"
  elseif tt == self.TARGET_TYPE_UNIT_OR_POINT then
    return "技能: 单位或地面"
  end
  return ""
end

--获取技能施法范围提示
function mt:get_range_tip(hero, level, need_level)
  if self.passive or self.simple_tip or self.target_type == self.TARGET_TYPE_NONE then
    return ""
  end
  local get_range = function(self)
    local range = self.range
    if 5000 <= range then
      return "全地图"
    else
      return range
    end
  end
  local range = format_function(self, get_range, hero, level, need_level)
  if type(range) == "table" then
    range = format_table(self, range, hero, level, need_level)
  end
  return "\n|cff3399ff施法距离|r: " .. format_number(range, self)
end

--	[使用指定施法距离]
--设置技能施法范围
function mt:set_range(range)
  if range then
    self.range = range
  end
  japi.EXSetAbilityDataReal(self:get_handle(), 1, 107, range or self.range)
end

--刷新影响范围
--设置技能影响区域[即范围施法]
function mt:set_area(area)
  if area then
    self.area = area
  end
  japi.EXSetAbilityDataReal(self:get_handle(), 1, 106, area or self.area)
end

function mt:set_force_cost(cost)
  self.force_cost_lock = cost
  self:fresh()
end

--刷新技能耗蓝
--	[使用指定耗蓝]
function mt:set_cost(cost)
  if cost then
    self.cost = cost
  end
  if not self.owner then
    return
  end
  local handle = self:get_handle()
  if not self:is_enable() or self:get_level() == 0 or self.passive then
    japi.EXSetAbilityDataInteger(handle, 1, 104, 0)
    return
  end
  if self.force_cost_lock then
    japi.EXSetAbilityDataInteger(handle, 1, 104, self.force_cost_lock)
  else
    cost = cost or self:get_cost()
    japi.EXSetAbilityDataInteger(handle, 1, 104, math.max(0, cost))
  end
end
function mt:get_sell_price(player)
    if self.skill and self.skill.get_sell_price then
      local v1, v2 = self.skill:get_sell_price(player)
      if v1 then
        return v1, v2
      end
    end
    local price = self.data.sell_price or self.sell_price or self.price
    if type(price) == "table" then
      price = price[self.skill and self.skill.level or 1]
    end
    price = price or 0
    
    local price_type = self.data.sell_price_type or self.price_type or self.pay or "金币"
    if (self.max_stack or 0)>0 then
      price = price * math.max(1, self:get_count())
    end
    
    if player then
      local hero = player.hero
      if hero then
        local v =hero:get("售出金币率")
        price = math.floor(price*(v/100))
      else
        price = math.floor(price*(50/100))
      end
    end
    return price_type, price
  end
--获取技能耗蓝

function mt:get_cost(cost)
  
  if self:get_level() == 0 or self.ignore_cost then
    return 0
  end
  
  if self.force_cost_lock then
    return self.force_cost_lock
  end
  if cost then
    return cost
  end
  if not self.owner then
    return self.cost
  end
  return self.owner:get_cost(self.cost)
end

--刷新目标允许
--	[使用指定目标类型]
--	[使用指定目标允许]
--	[使用指定目标选取范围]
function mt:set_target(target_type, target_data, area)
  local ct
  if not self:is_enable() and not target_type then
    target_type = skill.TARGET_TYPE_NONE
    ct = true
  end
  --转换单位目标为单位或点目标
  local target_type = target_type or self.target_type
  if not ct then
    self.target_type = target_type
  end
  local handle = self:get_handle()
  japi.EXSetAbilityDataReal(handle, 1, 109, target_type)
  japi.EXSetAbilityDataInteger(handle, 1, 100, skill.convertTargets(target_data or self.target_data))
  japi.EXSetAbilityDataReal(handle, 1, 110, ((area or self.area) and 2 or 0) + (self.hide_count == 0 and 1 or 0))
  --改一下技能等级以刷新目标允许
  if self:is_visible() then
    self.owner:setAbilityLevel(self.ability_id, 2)
    self.owner:setAbilityLevel(self.ability_id, 1)
  end
end

--暂停技能CD？
function mt:pause_cool()
  return
end

--暂停
function mt:pause(flag)
  return
end

--获取技能充能
function mt:get_stack()
  return self.spell_stack
end

--增加技能充能
function mt:add_stack(n)
  self:set_stack(self.spell_stack + n)
end

--设置技能充能
function mt:set_stack(n)
  self = self.parent_skill or self
  self:set("spell_stack", n)
  if not self.owner then
    return
  end
  if self.cooldown_mode == 1 and not self.disallow_auto_cool then
    if self.spell_stack < self.charge_max_stack then
      if self:get_charge_cd() == 0 then
        self:set_charge_cd(self:get_max_charge_cd())
      end
    elseif self:get_charge_cd() > 0 then
      self:set_charge_cd(0)
    end
  end
  if self.show_stack == 1 then
    self:fresh_art()
  end
  self:set_show_cd()
  self.owner:show_fresh()
end

--获取显示冷却
mt.last_min_stack = 0
function mt:get_show_cd()
  local cool = self:get_cast_cd()
  local max_cool = self:get_max_cast_cd()
  cool = math.max(cool, 0)
  max_cool = math.max(max_cool, 0)
  if self.cooldown_mode == 1 and self.spell_stack < self.cost_stack then
    local charge_cool = self:get_charge_cd()
    local max_charge_cool = self:get_max_charge_cd()
    if self.spell_stack < self.cost_stack then
      charge_cool = charge_cool + (self.cost_stack - 1 - self.spell_stack) * max_charge_cool
      max_charge_cool = max_charge_cool + (self.cost_stack - 1 - self.last_min_stack) * max_charge_cool
    end
    if cool < charge_cool then
      return charge_cool, max_charge_cool
    end
  end
  return cool, max_cool
end

--显示冷却时间

function mt:set_show_cd()
  if not self:is_visible() then
    return
  end
  if self.disallow_auto_cool then
    return
  end
  if self.cooldown_mode == 1 then
    if self.spell_stack < self.last_min_stack then
      self:set("last_min_stack", self.spell_stack)
    elseif self.spell_stack >= self.cost_stack then
      self:set("last_min_stack", self.cost_stack)
    end
  end
  local cool, max_cool = self:get_show_cd()
  if not self.item and cool ~= 0 and not self.no_ability then
    self:remove_ability()
    self:add_ability()
  end
  if self.show_cd == 1 and self.owner then
    japi.EXSetAbilityDataReal(self:get_handle(true), 1, 105, max_cool)
    japi.EXSetAbilityState(self:get_handle(true), 1, cool)
    japi.EXSetAbilityDataReal(self:get_handle(true), 1, 105, 0)
  end
end

function mt:enable_trgs(flag)
  if not self._trgs then
    return
  end
  for _, trg in ipairs(self._trgs) do
    if flag then
      trg:enable()
    else
      trg:disable()
    end
  end
end

function mt:enable_timers(flag)
  if not self._timers then
    return
  end
  for _, timer in ipairs(self._timers) do
    if flag then
      timer:resume()
    else
      timer:pause()
    end
  end
end

mt.charge_cd_timer = nil

function mt:set_charge_cd(cool)
  self = self.parent_skill or self
  if not self.owner then
    return
  end
  if cool == self:get_charge_cd() then
    return
  end
  if game.config.wtf then
    cool = 0
  end
  local remove_timer = function()
    if self.charge_cd_timer then
      self.charge_cd_timer:remove()
      self:set("charge_cd_timer", nil)
    end
    if self.charge_cd_rate_timer then
      self.charge_cd_rate_timer:remove()
      self:set("charge_cd_rate_timer", nil)
    end
  end
  local cooled = function()
    if self.owner and not self.owner:is_alive() then
      self.owner:event_path("script\\game\\map\\skill\\base.lua:2173")("单位-复活")(function(trg)
        trg:remove()
        remove_timer()
        if self.spell_stack < self.charge_max_stack then
          self:add_stack(1)
        end
        if self.spell_stack >= 1 and self._cd_disable_trg then
          self:enable_trgs(true)
          self:enable_timers(true)
          self._cd_disable_trg = false
        end
      end)
    else
      remove_timer()
      if self.spell_stack < self.charge_max_stack then
        self:add_stack(1)
      end
      if self.spell_stack >= 1 and self._cd_disable_trg then
        self:enable_trgs(true)
        self:enable_timers(true)
        self._cd_disable_trg = false
      end
    end
  end
  if self.spell_stack == 0 and not self._cd_disable_trg then
    self:enable_trgs(false)
    self:enable_timers(false)
    self._cd_disable_trg = true
  end
  remove_timer()
  if 0 < cool then
    self:set("charge_cd_timer", game.wait_path("script\\game\\map\\skill\\base.lua:2208")(cool * 1000, cooled))
    self:set("charge_cd_rate_timer",
      game.loop_path("script\\game\\map\\skill\\base.lua:2209")(cool * 1000 / CHARGE_FRAME / 2, function()
        self:fresh_art()
        if self.owner then
          self.owner:show_fresh()
        end
      end))
  else
    cooled()
  end
  self:set_show_cd()
end

mt.cast_cd_timer = nil

function mt:set_cast_cd(cool)
  self = self.parent_skill or self
  if not self.owner then
    return
  end
  if cool == self:get_cast_cd() then
    return
  end
  if game.config.wtf then
    cool = 0
  end
  local cooled = function(timer)
    if self.owner and not self.owner:is_alive() then
      self.owner:event_path("script\\game\\map\\skill\\base.lua:2241")("单位-复活")(function(trg)
        trg:remove()
        self:_call_event("on_cooldown")
        if self._cd_disable_trg then
          self:enable_trgs(true)
          self:enable_timers(true)
          self._cd_disable_trg = false
        end
      end)
    else
      self:_call_event("on_cooldown")
      if self._cd_disable_trg then
        self:enable_trgs(true)
        self:enable_timers(true)
        self._cd_disable_trg = false
      end
    end
  end
  if not self._cd_disable_trg and 0 < cool then
    self:enable_trgs(false)
    self:enable_timers(false)
    self._cd_disable_trg = true
  end
  if self.cast_cd_timer then
    self.cast_cd_timer:remove()
    self:set("cast_cd_timer", nil)
  end
  if 0 < cool then
    self:set("cast_cd_timer", game.wait_path("script\\game\\map\\skill\\base.lua:2271")(cool * 1000, cooled))
  else
    cooled()
  end
  self:set_show_cd()
end

--立即刷新技能CD
function mt:set_cd(cool)
  self = self.parent_skill or self
  if not self.owner then
    return
  end
  if self.disallow_auto_cool then
    return
  end
  if self.cooldown_mode == 0 then
    self:set_cast_cd(cool)
    return
  end
  if self.cooldown_mode == 1 then
    self:set_charge_cd(cool)
    return
  end
end

function mt:active_charger_cd()
  self:set_charge_cd(self:get_max_charge_cd())
end

function mt:active_cast_cd()
  self:set_cast_cd(self:get_max_cast_cd())
end

function mt:active_cd(t)
  if self.ignore_cd then
    return
  end
  self = self.parent_skill or self
  if self._delay_cool_timer then
    return
  end
  if self.delay_cool then
    self:set("_delay_cool_timer",
      game.wait_path("script\\game\\map\\skill\\base.lua:2308")(self.delay_cool * 1000, function()
        t = t or self:get_max_cd()
        self:set_cd(t)
        if self.owner then
          self.owner:event_notify("单位-技能进入CD", self.owner, self)
        end
      end))
    return
  end
  t = t or self:get_max_cd()
  self:set_cd(t)
  if self.owner then
    self.owner:event_notify("单位-技能进入CD", self.owner, self)
  end
end

function mt:get_cast_cd()
  self = self.parent_skill or self
  if not self.cast_cd_timer then
    return 0
  end
  return self.cast_cd_timer:get_remaining() / 1000
end

function mt:get_charge_cd()
  self = self.parent_skill or self
  if not self.charge_cd_timer then
    return 0
  end
  return self.charge_cd_timer:get_remaining() / 1000
end

function mt:get_cd()
  self = self.parent_skill or self
  if self.cooldown_mode == 0 then
    return self:get_cast_cd()
  end
  if self.cooldown_mode == 1 then
    return self:get_charge_cd()
  end
  return 0
end

function mt:fresh_cool()
  local cast_cd = self:get_cast_cd()
  local max_cast_cd = self:get_max_cast_cd()
  local charge_cd = self:get_charge_cd()
  local max_charge_cd = self:get_max_charge_cd()
  return function()
    if not self.owner then
      return
    end
    if 0 < cast_cd and 0 < max_cast_cd then
      self:set_cast_cd(cast_cd / max_cast_cd * self:get_max_cast_cd())
    end
    if 0 < charge_cd and 0 < max_charge_cd then
      self:set_charge_cd(charge_cd / max_charge_cd * self:get_max_charge_cd())
    end
  end
end

function mt:is_cooling()
  return self:get_cast_cd() > 0 or self.cooldown_mode == 1 and self.spell_stack < self.cost_stack
end

function mt:get_max_cast_cd()
  if not self.owner or self.ignore_cool_save then
    return self.cool
  end
  return self.owner:getSkillCool(self.cool)
end

function mt:get_max_charge_cd()
  if not self.owner or self.ignore_cool_save then
    return self.charge_cool
  end
  return self.owner:getSkillCool(self.charge_cool)
end

function mt:get_max_cd()
  if self.cooldown_mode == 0 then
    return self:get_max_cast_cd()
  end
  if self.cooldown_mode == 1 then
    return self:get_max_charge_cd()
  end
  return 0
end

function mt:start_cd_by_cast()
  if self.owner and self.owner:event_dispatch("单位-技能即将CD", self.owner, self) then
    return
  end
  local max_cd = self:get_max_cd()
  if self.cooldown_mode == 0 then
    self:set_cast_cd(max_cd)
  end
  if self.cooldown_mode == 1 then
    local charge_cd = self:get_charge_cd()
    if charge_cd <= 0 then
      local max_charge_cd = self:get_max_charge_cd()
      self:set_charge_cd(max_charge_cd, max_charge_cd)
    end
    self:add_stack(-1)
    if self.spell_stack < self.cost_stack and max_cd < self:get_charge_cd() then
      self:set_show_cd(self:get_charge_cd(), self:get_max_charge_cd())
      return
    end
  end
end

function mt:cost_mana(mana)
  local hero = self.owner
  if not hero then
    return
  end
  if self.mana_recover then
    hero:add("魔法", self.mana_recover)
    return true
  end
  if self.ignore_cost then
    return true
  end
  mana = hero:cost_mana(mana or self:get_cost())
  if mana then
    self.costed_mana = self.costed_mana + mana
    return true
  end
  return false
end

function mt:cost_hp()
  local hero = self.owner
  if not hero then
    return
  end
  if not self._cost_health and not self._cost_max_health then
    return
  end
  local real_cost = hero:get_cost(hero:get("生命") * (self._cost_health or 0) / 100 +
    hero:get("生命上限") * (self._cost_max_health or 0) / 100)
  if real_cost <= 0 then
    return
  end
  if real_cost >= hero:get("生命") and self._cost_health_kill then
    hero:set("生命", 1)
    game.wait_path("script\\game\\map\\skill\\base.lua:2457")(
      1000 * (self.cast_channel_time + self.cast_shot_time + self.cast_finish_time + 0.1), function()
        if hero:is_alive() then
          hero:kill(hero)
        end
      end)
  else
    hero:set("生命", math.max(hero:get("生命") - real_cost, 1))
  end
end

mt.hide_count = 0

function mt:hide()
  local handle = self:get_handle(true)
  self:set("hide_count", self.hide_count + 1)
  if self.hide_count == 1 then
    japi.EXSetAbilityDataReal(handle, 1, 110, (self.area and 2 or 0) + (self.hide_count == 0 and 1 or 0))
  end
end

function mt:show()
  self:set("hide_count", self.hide_count - 1)
  if self.hide_count == 0 then
    japi.EXSetAbilityDataReal(self:get_handle(true), 1, 110, (self.area and 2 or 0) + (self.hide_count == 0 and 1 or 0))
  end
end

function mt:is_hide()
  return self.hide_count > 0
end

function mt:get_ability_id()
  local slotid = self.slotid
  if not self.owner then
    return
  end
  if slotid then
    local p = self.owner:get_owner()
    return p:get_ability_id(self.type, slotid, self.owner)
  end
end

function game.player.__index:get_ability_id(type, slotid, unit)
  if type == "物品" then
    local id = string.format("R%03X", slotid)
    return id
  end
  local list = self.ability_list
  if not list then
    return nil
  end
  if type:find("_") then
    type = "魔法书"
  end
  if unit and type == "英雄" then
    if unit:is_hero() then
      type = "英雄"
    elseif unit == self.pet then
      type = "宠物"
    else
      type = "其他"
    end
  end
  
  if not list[type] then
    return nil
  end
  return list[type][slotid]
end

mt.disable_count = 0

function mt:disable()
  self:set("disable_count", self.disable_count + 1)
  if self.disable_count == 1 then
    self:fresh()
    self:_call_event("on_disable", true)
    self:enable_trgs(false)
    self:enable_timers(false)
    self:disable_attribute()
  end
end

function mt:enable()
  self:set("disable_count", self.disable_count - 1)
  if self.disable_count == 0 then
    self:fresh()
    self:_call_event("on_enable", true)
    self:enable_trgs(true)
    self:enable_timers(true)
    self:enable_attribute()
  end
end

function mt:is_enable()
  return self.disable_count <= 0 and 0 >= self._disable_count
end

function mt:is_silent()
  if not self.owner or not self.owner:has_restriction("禁魔") then
    return false
  end
  if self.ignore_silent then
    return false
  end
  if (self:get_type() == "英雄" or self:get_type() == "通用") and self.instant ~= 1 then
    return true
  end
  return false
end

mt.is_enable_ability = true

function mt:enable_ability()
  if not self.owner then
    return
  end
  self:set("is_enable_ability", true)
  self.owner:get_owner():enable_ability(self.ability_id)
  self:fresh()
  return false
end

function mt:disable_ability()
  if not self.owner then
    return
  end
  self:set("is_enable_ability", false)
  self.owner:get_owner():disable_ability(self.ability_id)
  return false
end

function mt:is_ability_enable()
  return self.is_enable_ability
end

function mt:_call_event(name, force, ...)
  if not self.owner then
    return false
  end
  if game.config["禁用技能"][self.name] then
    return false, "该技能暂时禁用:" .. self.name
  end
  if not force then
    if self.removed then
      return false
    end
    if not self:is_enable() then
      return false
    end
  end
  local item = self.item
  if event_name[name] then
    if not self.not_trigger and self.owner and self.is_order == nil or self.is_spellbook then
      self.owner:event_notify("技能-" .. event_name[name], self.owner, self, ...)
    end
    if item then
      item.spell = self
      self.owner:event_notify("物品-" .. event_name[name], self.owner, item, not_break_use_item, ...)
      item.spell = nil
    end
  end
  if self["effect_" .. name] then
    local e = game.effect_ex({
      name = self["effect_" .. name],
      point = self.cast_source_point,
      area = self.hit_area or self.area,
      follow = self.owner,
      angle = self.cast_angle
    })
    if self:is_cast() then
      self["_effect_" .. name] = e
    end
  end
  if self["effect_target_" .. name] then
    local e = game.effect_ex({
      name = self["effect_target_" .. name],
      point = self.cast_target_point,
      area = self.hit_area or self.area,
      follow = self.target and self.target.type == "unit" and self.target or self.owner,
      angle = self.cast_angle
    })
    if self:is_cast() then
      self["_effect_target_" .. name] = e
    end
  end
  if not self[name] then
    return false
  end
  local error_h = function(msg)
    msg = msg or ""
    msg = "skill(" .. self.name .. ")._call_event." .. name .. ",msg=" .. msg
    error_handle(msg, true)
  end
  local flag, ret = xpcall(self[name], error_h, self, ...)
  return flag and ret
end

function mt:_change_step(step)
  if not self:is_cast() then
    if not self.owner then
      return
    end
    for _, cast in self.owner:each_cast(self.name) do
      if cast:is(self) then
        cast:_change_step(step)
      end
    end
    return
  end
  if self._need_waiting_step then
    if not self._waiting_step then
      self._waiting_step = {}
    end
    table_insert(self._waiting_step, step)
    return
  end
  self._need_waiting_step = true
  self["_cast_" .. step](self)
  self._need_waiting_step = false
  if self._waiting_step and #self._waiting_step > 0 then
    local step = table_remove(self._waiting_step, 1)
    self:_change_step(step)
  end
end

function mt:add_extra_level(num)
  self:set("extra_level", self.extra_level + num)
  self:update_data()
  self:init_attribute()
end

function mt:upgrade(lv, is_init)
  local self = self.parent_skill or self
  lv = lv or 1
  local fresh_cool = self:fresh_cool()
  for i = 1, lv do
    if self.level == self.max_level then
      break
    end
    self:set("level", self.level + 1)
    self:init_level_data()
    if self.level == 1 then
      if self.owner and not self.on_add_success then
        self:_call_event("on_add")
        self.on_add_success = true
      end
      if self.owner and self.owner:is_pause_skill() then
        self:pause()
      end
    end
  end
  if lv < 0 then
    if 1 > self.level + lv then
      self:set("level", 1)
    else
      self:set("level", self.level + lv)
    end
    self:init_level_data()
  end
  self:fresh()
  self:_call_event("on_upgrade")
  self:init_attribute()
  if not is_init then
    game.instance:event_notify("技能等级提升", self, self.level)
  end
  fresh_cool()
  if not self.item and self.owner and self.owner:is_hero() then
    self.owner:event_notify("英雄-技能等级提升", self.owner, self, self.level)
  end
end

function mt:set_level(lv)
  lv = math.range(lv, 1, self.max_level)
  self:upgrade(lv - self.level)
end

function mt:add_level(lv)
  self:upgrade(lv or 1)
end

function mt:get_level()
  return self.level + self.extra_level
end

local cast_mt = {
  __index = function(skill, key)
    local value = read_value(skill.parent_skill, skill, key)
    skill[key] = value
    return value
  end,
  __tostring = cast__tostring
}

function mt:update_data()
  local self = self.parent_skill or self
  local data = self.data
  if not data then
    return
  end
  local skill = setmetatable({}, cast_mt)
  skill.parent_skill = self
  for k in pairs(data) do
    skill[k] = read_value(self, skill, k)
    self[k] = skill[k]
  end
end

function mt:create_cast(data)
  local self = self.parent_skill or self
  local skill = data or {}
  skill.is_cast_flag = true
  skill.parent_skill = self
  setmetatable(skill, cast_mt)
  for k in pairs(self.data) do
    skill[k] = read_value(self, skill, k)
  end
  self.__tostring = cast__tostring
  if self.not_attr_snap then
    skill.snap_attr = self.owner
  else
    skill.snap_attr = self.owner:get_attr_snap()
  end
  return setmetatable(skill, self)
end

function mt:get_attr(key)
  if not self.owner then
    return 0
  end
  return (self.snap_attr or self.owner):get(key)
end

function mt:is_cast()
  return self.is_cast_flag
end

function mt:is(skill)
  return (self.parent_skill or self) == (skill.parent_skill or skill)
end

function mt:set(key, value)
  if self.parent_skill then
    self.parent_skill[key] = value
  else
    self[key] = value
  end
end

function mt:get(key, def)
  if self.parent_skill then
    return self.parent_skill[key] or def
  else
    return self[key] or def
  end
end

function mt:set_option(key, value)
  if key == "show_cd" then
    self:set(key, value)
    self:set_show_cd()
    return
  end
  if key == "ignore_cost" then
    local nkey = "_option_count_" .. key
    if value then
      self:set(nkey, (self[nkey] or 0) + 1)
      if self[nkey] == 1 then
        self:set(key, true)
      end
    else
      self:set(nkey, (self[nkey] or 0) - 1)
      if self[nkey] == 0 then
        self:set(key, false)
      end
    end
    self:fresh()
    return
  end
  self:set(key, value)
  if key == "target_type" then
    self:set_target()
    self:set("_out_range_target", nil)
    return
  end
end

function mt:find_target(target, range)
  if not target then
    return
  end
  if target.type == "unit" then
    return target
  end
  local g = game.selector():in_range(target, range or 200):add_filter(game.target_filter(self.owner, self.target_data,
    true)):sort_nearest_type_hero(target):get()
  if not g[1] and self.owner then
    self.owner:get_owner():show_simple_message("|cffffff11没有找到目标|r", 10)
  end
  return g[1]
end

function mt:try_find_target(target, range)
  if not target then
    return
  end
  if target.type == "unit" then
    return target
  end
  local g = game.selector():in_range(target, range or 200):add_filter(game.target_filter(self.owner, self.target_data,
    true)):sort_nearest_type_hero(target):get()
  return g[1]
end

function mt:async_try_find_target(target, range)
  if not target then
    return
  end
  if target.type == "unit" then
    return target
  end
  local g = game.async_selector():in_range(target, range or 200):add_filter(game.target_filter(self.owner,
    self.target_data, true)):sort_nearest_type_hero(target):get()
  return g[1]
end

function mt:set_animation(name)
  self.cast_animation = name
end

function mt:fresh(is_fresh_item)
  self:update_data()
  -- 自定义商店商品初次add_skill时完成原生槽位初始化，随后才标记thief_product。
  -- 选店/倒计时/购买后的刷新只更新自绘UI数据；点击走shop_buy同步消息。
  -- 避免反复切换原生技能等级、改写目标数据及增删A888刷新技能。
  if self.thief_product and self.owner and self.owner.thief_custom_shop then
    return
  end
  if not self:is_visible() then
    return
  end
  if not is_fresh_item then
    self:fresh_art()
  end
  self:set_target()
  self:set_range()
  self:set_area()
  self:set_cost()
  if self.owner then
    self.owner:show_fresh()
  end
  if is_fresh_item then
    return
  end
  self:set_hotkey(self:get_hotkey())
end

function mt:add_ability()
  if not self.owner then
    return
  end
  if self.ability_id and not self.no_ability then
    self.owner:add_ability(self.ability_id)
  end
end

function mt:remove_ability()
  if not self.owner then
    return
  end
  if self.ability_id and not self.no_ability then
    self.owner:remove_ability(self.ability_id)
  end
end

function mt:can_order(target)
  if self.removed or not self.owner or self:is_tag("被动") then
    return false
  end
  if self.passive and not self.attack_skill then
    return false
  end
  if self:get_level() == 0 then
    return false
  end
  if 0 < self:get_cast_cd() then
    return false
  end
  if not self:is_ability_enable() then
    return false
  end
  if not self:is_enable() then
    return false
  end
  if self:is_silent() then
    return false
  end
  if self.cooldown_mode == 1 and self.spell_stack < self.cost_stack then
    return false
  end

  if self:get_cost() > self.owner:get("魔法") then
    game.player.self:show_simple_message("能量不足")
    return false
  end
  if target and target.type == "item" then
    return true
  end
  if target and self.target_type == self.TARGET_TYPE_UNIT and target:has_restriction("魔免") then
    return false
  end
  return true
end

function mt:can_cast(target)
  if not self:can_order(target) then
    return false
  end
  if not self.owner or self.owner:has_restriction("时停") then
    return false
  end
  return true
end

function mt:is_in_range(target)
  if not target then
    return true
  end
  if not self.owner then
    return false
  end
  if target.type == "unit" then
    if not target:is_in_range(self.owner, self.range + 64) then
      return false
    end
  elseif target.type == "point" then
    if target * self.owner:get_point() > self.range + 32 then
      return false
    end
  elseif target.type == "item" and target:get_point() * self.owner:get_point() > self.range + 64 then
    return false
  end
  return true
end

function mt:cast_by_client(target, data)
  if not self.owner then
    return false
  end
  local hero = self.owner
  if not self:is_visible() and self.owner:get_owner().id < 13 then
    return false
  end
  if not hero:is_alive() then
    return false
  end
  if not target and self.target_type ~= self.TARGET_TYPE_NONE and self.on_auto_target then
    target = self:on_auto_target()
  end
    print("cast_by_clienttargettargettargettarget")

  if not target then
    if self.target_type ~= self.TARGET_TYPE_NONE then

      return false
    end
  elseif target.type == "item" then
    if self.target_type ~= self.TARGET_TYPE_UNIT and self.target_type ~= self.TARGET_TYPE_UNIT_OR_POINT then
      return false
    end
  elseif target.type == "unit" then
    if self.target_type ~= self.TARGET_TYPE_UNIT and self.target_type ~= self.TARGET_TYPE_UNIT_OR_POINT then
      return false
    end
  elseif target.type == "point" then
    if self.target_type ~= self.TARGET_TYPE_POINT and self.target_type ~= self.TARGET_TYPE_UNIT_OR_POINT then
      return false
    end
  else
    return false
  end
  if self.force_cast == 0 and hero:has_restriction("晕眩") then
    if hero:get_owner():is_player() then
      hero._recover_skill = { self, target }
    end
    return false
  end
  if self.instant == 0 and hero:find_cast() then
    for _, skill in hero:each_cast() do
      if skill.instant == 0 then
        local step = skill._current_step
        if step and skill["break_" .. step] == 0 then
          if hero:get_owner():is_player() then
            hero._recover_skill = { self, target }
          end
          return false
        end
      end
    end
  end
  self._recover_skill = nil
  return self:cast(target, data)
end

function mt:cast(target, data)
  if not self.owner then
    return false
  end
  local self = self:create_cast(data)
  self.target = target
  if self.force_cast == 1 or data and data.force_cast == 1 then
    return self:cast_force(target, self)
  end
  -- if not self.attack_skill and not self:is_in_range(target) then
  --   return false
  -- end
  if self.owner:has_restriction("晕眩") then
    return false
  end
  if not self:can_cast(target) then
    return false
  end
  if self.instant == 1 then
    local skills = self.owner._casting_list
    if skills then
      for _, skill in ipairs(skills) do
        if skill:is(self) then
          return false
        end
      end
    end
  end
  return self:cast_force(target, self)
end

function mt:passive_cast()
  if not self:is_cast() then
    self = self:create_cast()
  end
  if not self.passive then
    return
  end
  if self:is_silent() then
    return
  end
  local caster = self.owner
  self:cost_mana()
  self:cost_hp()
  if not self.ignore_cd and self.cool > 0 then
    self:start_cd_by_cast()
  end
  self:_call_event("on_cast_start")
  if self.warn_tip then
    game.texttag({
      string = self.warn_tip,
      size = 11.5,
      speed = 180,
      angle = 83,
      life = 1.2,
      fade = 0.6,
      position = caster:get_point() - { 100, 250 },
      show = game.texttag.SHOW_ALL
    })
  end

  self:_call_event("on_cast_channel")
  self:_call_event("on_cast_shot")
  self:_call_event("on_cast_finish")
  self:_call_event("on_cast_stop")
  self:_call_event("on_cast_end")
  if not self.owner then
    return
  end
  caster:event_notify("单位-施法结束", caster, self)
  if not self._ignore_cast_end_event and not self.is_spellbook and not self.is_order then
    caster:event_notify("触发被动", self)
  end
  if not self.owner then
    return
  end
  caster:wait_path("script\\game\\map\\skill\\base.lua:3288")(33, function()
    if self.extra_cd then
      self:active_cd(self.extra_cd)
      self.extra_cd = nil
    end
  end)
  return true
end

function mt:cast_force(target, data)
  if not self.owner then
    return false
  end
  if game.config["禁用技能"][self.name] then
    return false
  end
  if self.on_can_cast then
    local suc, msg = self:_call_event("on_can_cast")
    if not suc then
      if msg then
        self.owner:get_owner():sendMsg("|cffffcc00" .. msg .. "|r", 3)
      end
      return false
    end
  end
  local hero = self.owner
  local self = self:create_cast(data)
  self.cast_source_point = self.cast_source_point or hero:get_point()
  if not target and self.target_type ~= game.skill.TARGET_TYPE_NONE and self.on_auto_target then
    target = self:on_auto_target()
    if not target then
      return false
    end
  end
  self.target = target
  self.cast_target_point = self.cast_target_point or target and target:get_point() or hero:get_point() - {
    hero:get_facing(),
    16
  }
  self.cast_angle = self.cast_source_point / self.cast_target_point
  hero:event_notify("单位-即将施法", hero, self)
  if self.passive then
    self:passive_cast()
    return self
  end
  if self.instant == 0 and not self.passive then
    local skills = hero._casting_list
    if skills then
      local wait
      for _, skill in ipairs(skills) do
        if skill.instant == 0 then
          local step = skill._current_step
          if step and skill["break_" .. step] == 1 then
            wait = wait or {}
            table_insert(wait, skill)
          else
            return false
          end
        end
      end
      if wait then
        for _, skill in ipairs(wait) do
          skill:stop()
        end
      end
    end
  end
  if not hero._casting_list then
    hero._casting_list = {}
  end
  table_insert(hero._casting_list, self)
  self._is_casting = true
  hero._is_casting = true
  local need_animation = not self.passive and not self.attack_skill and (#hero._casting_list == 1 or self.instant == 0)
  if not self.passive and self.break_move == 1 and 0 < self.cast_start_time + self.cast_channel_time + self.cast_shot_time + self.cast_finish_time then
    hero:add_restriction("硬直")
    self._cast_hard = true
    if need_animation and target and hero:get_point() * target:get_point() > 0 then
      hero:set_facing(hero:get_point() / target:get_point())
    end
  end
  self:_change_step("start")
  game.wait_path("script\\game\\map\\skill\\base.lua:3374")(0, function()
    hero:set("魔法", hero:get("魔法"))
    if need_animation then
      if self.cast_animation_speed then
        hero:set_animation_speed(self.cast_animation_speed)
      end
      if self.cast_animation then
        if self.normal_animation then
          if hero:is_type("怪物") then
            
          else
            local dz = tonumber(self.cast_animation)
            if dz then
               hero:set_animation_2(dz)
            else
              hero:set_animation(self.cast_animation)
            end
           
          end
          
        else
          hero:set_animation(self.cast_animation)
        end
      end
    end
  end)
  return self
end

function mt:_cast_start()
  local hero = self.owner
  self.temp_caster = hero
  hero._is_casting = true
  self.costed_mana = 0
  self:cost_mana()
  self:cost_hp()
  if not self.ignore_cd then
    self:start_cd_by_cast()
  end
  self._has_cast_start = true
  self._current_step = "cast_start"
  self:_call_event("on_cast_start")
  if 0 < self.cast_start_time then
    hero:wait_path("script\\game\\map\\skill\\base.lua:3411")(math_floor(self.cast_start_time * 1000), function()
      self:_change_step("channel")
    end)
  else
    self:_change_step("channel")
  end
  if self.warn_tip then
    game.texttag({
      string = self.warn_tip,
      size = 11.5,
      speed = 180,
      angle = 83,
      life = 1.2,
      fade = 0.6,
      position = self.cast_source_point - { 100, 250 },
      show = game.texttag.SHOW_ALL
    })
  end
end

function mt:_cast_break()
  if not self._is_casting or self._has_cast_channel then
    return
  end
  self:_call_event("on_cast_break")
end

function mt:_cast_channel()
  if not self._is_casting or self._has_cast_channel then
    return
  end
  local hero = self.owner or self.temp_caster
  hero._is_casting = true
  self._has_cast_start = true
  self._has_cast_channel = true
  self._current_step = "cast_channel"
  self:_call_event("on_cast_channel")
  if self.cost_channel > 0 then
    self._cost_channel_timer = hero:loop_path("script\\game\\map\\skill\\base.lua:3454")(100, function()
      if not hero:cost_mana(self.cost_channel / 10) then
        self:stop()
      end
    end)
  end
  if 0 < self.cast_channel_time then
    hero:wait_path("script\\game\\map\\skill\\base.lua:3461")(math_floor(self.cast_channel_time * 1000), function()
      hero:set_animation_2((self.cast_animation))
      self:_change_step("shot")
    end)
  else
    self:_change_step("shot")
  end
end

function mt:_cast_shot()
  if not self._is_casting or self._has_cast_shot or not self._has_cast_channel then
    return
  end
  local hero = self.owner or self.temp_caster
  hero._is_casting = true
  self._has_cast_shot = true
  self._current_step = "cast_shot"
  if self._cost_channel_timer then
    self._cost_channel_timer:remove()
    self._cost_channel_timer = nil
  end

  self:_call_event("on_cast_shot")
  local a = self.no_wait and self.cast_channel_time or self.cast_shot_time
  if a > 0 then
    hero:wait_path("script\\game\\map\\skill\\base.lua:3486")(math_floor(a * 1000), function()
      self:_change_step("finish")
    end)
  else
    self:_change_step("finish")
  end
end

function mt:_cast_finish()
  if not self._is_casting or self._has_cast_finish or not self._has_cast_channel then
    return
  end
  local hero = self.owner or self.temp_caster
  self._has_cast_shot = true
  self._has_cast_finish = true
  self._current_step = "cast_finish"
  self:_call_event("on_cast_finish")
  self:_change_step("stop")
  if self.cast_finish_time == 0 then
    self:_change_step("end")
    return
  end
  if self.break_cast_finish == 1 and self.want_break then
    self:_change_step("end")
    return
  end
  hero:wait_path("script\\game\\map\\skill\\base.lua:3517")(math_floor(self.cast_finish_time * 1000), function()
    self:_change_step("end")
  end)
end

function mt:_cast_stop()
  if not self._is_casting or self._has_cast_stop or not self._has_cast_channel then
    return
  end
  local hero = self.owner or self.temp_caster
  hero._is_casting = false
  self._has_cast_start = true
  self._has_cast_channel = true
  self._has_cast_stop = true
  if self._cost_channel_timer then
    self._cost_channel_timer:remove()
    self._cost_channel_timer = nil
  end
  self:_call_event("on_cast_stop")
  if not self._has_cast_finish then
    self:_change_step("end")
  end
end

function mt:_cast_end()
  if self._has_cast_end then
    return
  end
  self._has_cast_end = true
  local hero = self.owner or self.temp_caster
  for i, v in ipairs(hero._casting_list) do
    if v == self then
      table_remove(hero._casting_list, i)
    end
  end
  self._is_casting = false
  hero._is_casting = false
  if self._cast_hard then
    hero:remove_restriction("硬直")
  end
  if not self.attack_skill and #hero._casting_list == 0 then
    hero:set_animation_speed(1)
    if self._has_cast_finish then
      hero:add_animation("stand")
    else
      hero:set_animation("stand")
    end
  end
  self:_call_event("on_cast_end")
  if not self.attack_skill then
    self._disable_count = self._disable_count + 1
  end
  hero:wait_path("script\\game\\map\\skill\\base.lua:3580")(33, function()
    if not self.attack_skill then
      self._disable_count = self._disable_count - 1
    end
    if self.extra_cd then
      self:active_cd(self.extra_cd)
      self.extra_cd = nil
    end
  end)
  hero:event_notify("单位-施法结束", hero, self)
  if not self._ignore_cast_end_event and not self.is_spellbook and not self.is_order then
    if self.passive then
      hero:event_notify("触发被动", self)
    else
      hero:event_notify("施法结束", self)
    end
  end
end

function mt:stop(flag)
  if self.owner and not flag then
    game.instance:event_notify("UI飘字", {
      type = "上浮文本",
      text = "|cffda3b3b打断!|r",
      point = self.owner:get_point(),
      size = 1.3
    })
  end
  self:_change_step("break")
  self:_change_step("stop")
  self:_change_step("end")
end

function mt:finish()
  self:_change_step("shot")
end

local remove_all_effect = function(list)
  for _, value in ipairs(list) do
    value:remove()
  end
end

function mt:effect_init()
  if not self.owner then
    return
  end
  if self.owner:is_type("宠物") then
    return
  end
  if self.common_effect_list then
    self.common_effect_list:remove()
    self.common_effect_list = nil
  end
  if self.effect_data then
    if type(self.effect_data) == "string" then
      self.common_effect_list = game.effect_ex({
        name = self.effect_data,
        follow = self.owner,
        time = false
      })
    else
      self.common_effect_list = { remove = remove_all_effect }
      for index, value in ipairs(self.effect_data) do
        self.common_effect_list[index] = game.effect_ex({
          name = value,
          follow = self.owner,
          time = false
        })
      end
    end
  end
end

function mt:effect_remove()
  if self.common_effect_list then
    self.common_effect_list:remove()
    self.common_effect_list = nil
  end
end

local init = function()
  game.instance:event_path("script\\game\\map\\skill\\base.lua:3681")("单位-发布指令")(function(self, hero, order, target,player_order)
    if order == "" or not order then
      return
    end
    if game.show_message_hook and hero:get_owner():is_player() then
    end
    not_break_use_item = false
    if order == "显示" and target.type == "point" then
      local x, y = target:get()
      if 0.5 < x and x < 0.6 and 0 < y and y < 7 then
        local item_slot_id = math.modf(y)
        order = string.format("使用第%d格物品", item_slot_id)
        target = nil
      elseif not (0.7 < x) or x < 0.8 then
      end
    end
    if order:match("使用第%d格物品") then
      not_break_use_item = true
    end
    if order == "stop" or order == "smart" or order == "attack" then
      if player_order then
        hero._ignore_order_list = nil
      end
      for _, skill in hero:each_cast() do
        skill.want_break = true
        local step = skill._current_step
        if step and skill["break_" .. step] == 1 and (step == "_cast_finish" or order == "stop") then
          skill:stop()
        end
      end
      return
    end
    if not hero._order_skills then
      return
    end
    if order:find("使用") then
      order = "物品" .. order
    else
      local page = hero.skill_page or "英雄"
      order = page .. order
    end
    local skill = hero._order_skills[order]
    if skill then
      if skill:is_cooling() then
        return
      end
      if not hero._ignore_order_list then
        hero._ignore_order_list = {}
      end
      local list = hero._ignore_order_list
      if hero:has_restriction("硬直") and skill.force_cast == 0 and skill.instant == 0 then
        table.insert(list, order)
      else
        local len = #list
        for i = 1, len do
          if order == list[i] then
            list[i] = list[len]
            list[len] = nil
            return false
          end
        end
      end
      if skill.target_type == skill.TARGET_TYPE_UNIT and target and target.type == "point" then
        return
      end
      if not skill:is_in_range(target) then
        skill:set("_out_range_target", target)
        return
      end
      skill:cast_by_client(target)
    else
    end
  end)
  local j_trg = war3.CreateTrigger(function()
    local hero = game.unit.j_unit(jass.GetTriggerUnit())
    local ability_id = war3.id2string(jass.GetSpellAbilityId())
    local skill
    for skl in hero:each_skill() do
      if skl.ability_id == ability_id then
        skill = skl
        break
      end
    end
    if not skill then
      return
    end
    local out_target = skill._out_range_target
    if not out_target then
      return
    end
    skill:set("_out_range_target", nil)
    local target = game.unit(jass.GetSpellTargetUnit()) or game.point(jass.GetSpellTargetX(), jass.GetSpellTargetY())
    if out_target.type ~= target.type then
      return
    end
    if out_target.type == "unit" then
      if out_target ~= target then
        return
      end
    elseif out_target * target ~= 0 then
      return
    end
    skill:cast_by_client(target)
  end)
  for i = 1, 13 do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, game.player[i].handle, jass.EVENT_PLAYER_UNIT_SPELL_CHANNEL, nil)
  end
end
game.instance:event_path("script\\game\\map\\skill\\base.lua:3826")("玩家-注册英雄")(function(trg, player, hero)
 hero:loop_path("script\\game\\map\\skill\\base.lua:3827")(1000, function()
   hero:show_fresh()
 end)
end)
game.instance:event_path("script\\game\\map\\skill\\base.lua:3833")("玩家-选择单位")(function(_, player, unit, group)
 if unit and unit ~= group[1] then
   return
 end
 player.selected = unit
 for skill in unit:each_skill("英雄") do
   skill:fresh()
 end
end)
game.skill = setmetatable({}, {
  __index = function(self, name)
    local tbl = {}
    self[name] = tbl
    setmetatable(tbl, skill)
    return tbl
  end,
  __call = function(self, tbl)
    if #tbl == 0 then
      return
    end
    local key = tbl[1]
    local object = self[key]
    for i = 1, #tbl do
      self[tbl[i]] = object
    end
    return object
  end
})

function mt:heal(data)
  if not self.owner then
    return
  end
  data.skill = self
  if not data.source then
    data.source = self.owner
  end
  if not data.heal then
    data.heal = data.target:get(self.heal_type or "生命上限") * (self.heal_rate or 100) / 100
  end
  if not data.model then
    data.model = self.heal_model
  end
  return data.target:heal(data)
end

table.insert(WorkAfterRequire, init)

function skill:__call(data)
  if type(data) == 'table' then
    self.data = data

    for k, v in pairs(data) do
      self[k] = v
    end
    self.has_inited = false
    skill.init_skill(self)
  end
  return self
end

game.skill_class = skill

function mt:get_ui_art()
  return self.ui_resource_art or self.art
end

function mt:get_owner()
  return self.owner
end


table.insert(WorkAfterRequire, function()
  local japi = require("jass.japi")
  local temps = {}
  local passive_temps = {}
  local saved_art = {}
  local u2a = Plugins.unicode.u2a
  for name, data in pairs(game.data.skill) do
    if data.art then
      data.ui_resource_art = blp_rect(data.art, 0, 0, 64, 64)
      local file_name = data.art:match("[^\\]+$")
      if file_name then
        if not data.passive then
          if data.need_blend then
            local new = temps[data.art]
            if not new then
              new = "blend\\new_active_" .. file_name
              temps[data.art] = new
              japi.EXBlendButtonIcon("blend\\normal.blp", data.art, new)
              dclared_icons[file_name] = new
              japi.EXDclareButtonIcon(new)
            end
            data.art = new
          else
            get_dis_art(data.art)
          end
        elseif data.need_blend then
          local new = passive_temps[data.art]
          if not new then
            new = "blend\\new_passive_" .. file_name
            passive_temps[data.art] = new
            japi.EXBlendButtonIcon("blend\\passive.blp", data.art, new)
            dclared_icons[file_name] = new
            japi.EXDclareButtonIcon(new)
          end
          data.art = new
        else
          get_dis_art(data.art)
        end
      end
    end
  end
end)
return skill
