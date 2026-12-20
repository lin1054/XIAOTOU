
local japi = require("jass.japi")
local unit = game.unit
local dbg = require("jass.debug")
local table = table
local math = math
local buff = {}
local mt = {}
setmetatable(buff, buff)
buff.__index = mt
mt.type = "buff"
mt.name = ""
mt.source = nil
mt.target = nil
mt.cover_max = 0
mt.time = -1
mt.life_time = 0
mt.pulse = nil
mt.cycle_timer = nil
mt.pulse_count = 0
mt.add_time = 0
mt.life_timer = nil
mt.tip = ""
mt.tip_on_add = false
mt.tip_on_remove = false
mt.is_finish = false
mt.disable_count = 0
mt.pause_count = 0
mt.force = false
mt.effect_data = nil
mt.uuid = nil
mt.debuff = nil
mt.control = nil
mt.bind_skill = nil
mt.keep = nil
mt.attr_tip = nil
mt.art = nil
mt.title = nil
mt.skill = nil
mt._attr_list = nil
mt.restrictions = nil
mt.level = 0

function buff:__tostring()
  return string.format("BUFF[%d]:%s Source:%s %d %d", self.uuid, self.title, self.source or self.target, self.cover_type or -1, self.cover_rule or -1)
end

function mt:pause(flag)
  if self.force then
    return
  end
  print(5888,self,flag)
  if self.title == "时间暂停" then
    log.error(6000,self,flag)
  end
  if flag == nil then
    flag = true
  end
  if flag then
    self.pause_count = self.pause_count + 1
    if self.pause_count == 1 then
      if self.life_timer then
        self.life_timer:pause()
      end
      if self.cycle_timer then
        self.cycle_timer:pause()
      end
    end
  else
    self.pause_count = self.pause_count - 1
    if self.pause_count == 0 then
      if self.life_timer then
        self.life_timer:resume()
      end
      if self.cycle_timer then
        self.cycle_timer:resume()
      end
    end
  end
end

function mt:set_remaining(time_out)
  if not time_out or time_out < 0 then
    return
  end
  if self.removed then
    return
  end
  if not self.added then
    error_handle("BUFF还没添加就set_remaining:" .. self.name, true)
    return
  end
  if self.debuff and self:is_control() and self.source and self.source:is_enemy(self.target) and time_out == 0 then
    self:remove()
    return
  end
  local target_time = game.clock() / 1000 + time_out
  self.life_time = target_time - self.add_time
  if self.life_timer then
    self.life_timer:remove()
  end
  self.life_timer = self.target:wait_path("script\\game\\map\\buff\\base.lua:146")(time_out * 1000, function()
    if self.pulse then
      local target_pulse_count = self.life_time / self.pulse
      if target_pulse_count - 1 == self.pulse_count and self:get_pulse() < 0.1 then
        self.pulse_count = self.pulse_count + 1
        if self.on_pulse then
          self:on_pulse(self.pulse_count)
        end
      end
    end
    self.is_finish = true
    if self.on_finish then
      self:on_finish()
    end
    self:remove()
  end)
end

function mt:get_remaining()
  if self.life_timer then
    return self.life_timer:get_remaining()/1000
  end
  return  math.max(0, self.life_time + self.add_time - game.clock() / 1000)
end

function mt:set_time(time)
  self.time = time
end

function mt:get_time()
  return self.time
end

function mt:get_pulse()
  return self.cycle_timer:get_remaining()
end

function mt:set_pulse(pulse)
  self.pulse = pulse
end

mt.stack_count = 1
mt.max_stack = 1

function mt:get_stack()
  return math.range(self.stack_count or 1, 0, self.max_stack or 1)
end

function mt:get_level()
  return self:get_stack()
end

function mt:set_stack(count)
  count = count or 1
  local old_count = self.stack_count or 1
  self.stack_count = math.range(count or 1, 0, self.max_stack or 1)
  self.level = self.stack_count
  if count <= 0 then
    self.is_finish = true
    if self.on_finish then
      self:on_finish()
    end
    self:remove()
    return
  end
  if old_count ~= self.stack_count and self.on_stack_change then
    xpcall(self.on_stack_change, error_handle, self, old_count, self.stack_count)
  end
end

function mt:add_stack(count)
  if not self.max_stack then
    return
  end
  self:set_stack(self.stack_count + (count or 1))
end

function mt:is_control()
  return self.control ~= nil
end

function mt:send_tips(flag)
  local p = self.target:get_owner()
  if p:is_self() then
    if flag then
      if not self.tip_on_add then
        return
      end
      game.instance:event_notify("UI飘字", {
        type = "上浮文本",
        text = self.tip_on_add,
        point = self.target:get_point(),
        size = 2
      })
    else
      if not self.tip_on_remove then
        return
      end
      game.instance:event_notify("UI飘字", {
        type = "上浮文本",
        text = self.tip_on_remove,
        point = self.target:get_point(),
        size = 2
      })
    end
  end
end

function mt:remove()
  if self.removed or not self.added then
    return
  end
  self:effect_remove()
  self.removed = true
  if self.life_timer then
    self.life_timer:remove()
  end
  if self.cycle_timer then
    self.cycle_timer:remove()
  end
  local buff_list = self.target.buffs[self.title or self.name]
  if not buff_list then
    return
  end
  for i = #buff_list, 1, -1 do
    if buff_list[i] == self then
      table.remove(buff_list, i)
      break
    end
  end
  local new_buff
  if self:is_enable() and self.added and self.has_on_add then
    self.added = nil
    self.has_on_add = nil
    if self.on_remove then
      self:on_remove(new_buff)
    end
    self:remove_trg()
    self:remove_attr()
    self:remove_restriction()
    self.target:event_notify("单位-失去状态", self.target, self)
    self:send_tips(false)
  end
  if new_buff then
    new_buff:enable()
  elseif self.control and self.control > 5 then
    local flag = true
    for buf in self.target:each_buff() do
      if self.control and self.control > 5 then
        flag = false
        break
      end
    end
    if flag then
      self.target:event_notify("单位-脱离强控", self.target, self)
    end
  end
  self.is_finish = false
  if self.bind_skill then
    self.bind_skill:remove_buff(self)
  end
end

mt.on_add = nil
mt.on_remove = nil
mt.on_finish = nil
mt.on_pulse = nil
mt.on_cover = nil
local remove_all_effect = function(list)
  for _, value in ipairs(list) do
    value:remove()
  end
end

function mt:effect_init()
  if self.effect_data and not self.common_effect_list then
    if type(self.effect_data) == "string" then
      self.common_effect_list = game.effect_ex({
        name = self.effect_data,
        follow = self.target,
        time = false
      })
    else
      self.common_effect_list = {remove = remove_all_effect}
      for index, value in ipairs(self.effect_data) do
        self.common_effect_list[index] = game.effect_ex({
          name = value,
          follow = self.target,
          time = false
        })
      end
    end
  end
  if not self.add_model_id and self.change_target_model then
    self.add_model_id = self.target:add_model(self.change_target_model, 6.5)
  end
end

function mt:effect_remove()
  if self.common_effect_list then
    self.common_effect_list:remove()
    self.common_effect_list = nil
  end
  if self.add_model_id then
    self.target:remove_model(self.add_model_id)
    self.add_model_id = nil
  end
end

function mt:add_trg(trg)
  if not self._trg then
    self._trg = {}
  end
  if not trg._extra_info then
    trg._extra_info = "buff.add_trg=" .. self.name
  else
    trg._extra_info = trg._extra_info .. " & buff.add_trg=" .. self.name
  end
  table.insert(self._trg, trg)
end

function mt:remove_trg(trg)
  if not self._trg then
    return
  end
  if trg then
    trg:remove()
    table.removeValue(self._trg, trg)
  else
    for k, v in ipairs(self._trg) do
      v:remove()
    end
    self._trg = nil
  end
end

function mt:add_restriction(name)
  if not self._added_restriction then
    self._added_restriction = {}
  end
  self.target:add_restriction(name)
  self._added_restriction[#self._added_restriction + 1] = name
end

function mt:remove_restriction(name)
  if not self._added_restriction then
    return
  end
  if name then
    for i = #self._added_restriction, 1, -1 do
      if self._added_restriction[i] == name then
        table.remove(self._added_restriction, i)
        self.target:remove_restriction(name)
        break
      end
    end
  else
    for i = #self._added_restriction, 1, -1 do
      self.target:remove_restriction(self._added_restriction[i])
    end
    self._added_restriction = nil
  end
end

function mt:add()
  if self.removed or self.added then
    return
  end
  self.added = true
  local name = self.name
  if not self.target:is_alive() and not self.keep then
    return
  end
  if self.target:has_restriction("魔免") and self.debuff then
    return
  end
  self.add_time = game.clock() / 1000
  if self.target:event_dispatch("单位-即将获得状态", self.target, self) then
    return
  end
  if self.source and self.source:event_dispatch("单位-即将添加状态", self.source, self) then
    return
  end
  if self.time == 0 then
    return
  end
  local buff_list = self.target.buffs[self.title or self.name]
  local need_insert = true
  if buff_list and 0 < #buff_list then
    if self.on_cover then
      for i = #buff_list, 1, -1 do
        local this_buff = buff_list[i]
        if this_buff.on_cover == 1 then
          result = game.BUFF.TIME_COVER(this_buff, self)
        else
          result = this_buff:on_cover(self)
        end
        if result then
          this_buff:remove()
          break
        elseif result == false then
          return false, this_buff
        end
      end
    elseif self.cover_type == 1 then
      if #buff_list ~= 1 then
        log.warn("BUFF覆盖模式不一致!", self, self.cover_type, buff_list[1].cover_type, buff_list[2].cover_type)
      end
      local tbuff = buff_list[1]
      if tbuff.cover_type ~= self.cover_type then
        return false, buff_list[1]
      end
      if self.cover_rule == 1 then
        tbuff:remove()
        local c = self.stack_count
        self.stack_count = tbuff.stack_count
        game.wait_path("script\\game\\map\\buff\\base.lua:527")(0, function()
          if not self.removed then
            self:add_stack(c)
          end
        end)
      elseif self.cover_rule == 2 then
        tbuff:set_remaining(math.max(self.time, tbuff:get_remaining()))
        tbuff:add_stack(self.stack_count)
        return false, tbuff
      elseif self.cover_rule == 3 then
        tbuff:set_remaining(self.time + tbuff:get_remaining())
        tbuff:add_stack(self.stack_count)
        return false, tbuff
      else
        return false, tbuff
      end
      buff_list[1] = self
      need_insert = false
    elseif self.cover_type == 2 then
      local source_player = self.source:get_owner()
      for i = #buff_list, 1, -1 do
        local buff = buff_list[i]
        if buff.source:get_owner() == source_player then
          if buff.cover_type ~= self.cover_type then
            return false, buff
          end
          if self.cover_rule == 1 then
            buff:remove()
            do
              local c = self.stack_count
              self.stack_count = buff.stack_count
              game.wait_path("script\\game\\map\\buff\\base.lua:563")(0, function()
                if not self.removed then
                  self:add_stack(c)
                end
              end)
            end
            break
          end
          if self.cover_rule == 2 then
            buff:set_remaining(math.max(self.time, buff:get_remaining()))
            buff:add_stack(self.stack_count)
            do return false, buff end
            break
          end
          if self.cover_rule == 3 then
            buff:set_remaining(self.time + buff:get_remaining())
            buff:add_stack(self.stack_count)
            do return false, buff end
            break
          end
          do return false, buff end
          break
        end
      end
      table.insert(buff_list, self)
      need_insert = false
    elseif self.cover_type == 3 then
      local source_unit = self.source
      for i = #buff_list, 1, -1 do
        local buff = buff_list[i]
        if buff.source == source_unit then
          if buff.cover_type ~= self.cover_type then
            return false, buff
          end
          if self.cover_rule == 1 then
            buff:remove()
            do
              local c = self.stack_count
              self.stack_count = buff.stack_count
              game.wait_path("script\\game\\map\\buff\\base.lua:602")(0, function()
                if not self.removed then
                  self:add_stack(c)
                end
              end)
            end
            break
          end
          if self.cover_rule == 2 then
            buff:set_remaining(math.max(self.time, buff:get_remaining()))
            buff:add_stack(self.stack_count)
            do return false, buff end
            break
          end
          if self.cover_rule == 3 then
            buff:set_remaining(self.time + buff:get_remaining())
            buff:add_stack(self.stack_count)
            do return false, buff end
            break
          end
          do return false, buff end
          break
        end
      end
      table.insert(buff_list, self)
      need_insert = false
    elseif self.cover_type == 4 then
      need_insert = true
    else
      return false, buff_list[1]
    end
  end
  if need_insert then
    if buff_list then
      table.insert(buff_list, self)
    else
      self.target.buffs[self.title or self.name] = {self}
    end
  end
  if self.pulse then
    local last_pulse
    
    local function pulse()
      last_pulse = self.pulse
      self.cycle_timer = self.target:loop_path("script\\game\\map\\buff\\base.lua:700")(last_pulse * 1000, function(t)
        if self.target then
          self.pulse_count = self.pulse_count + 1
          if self.on_pulse and self:is_enable() then
            self:on_pulse(self.pulse_count)
          end
          if self.pulse ~= last_pulse then
            t:remove()
            if not self.removed then
              pulse()
            end
          end
        else
          t:remove()
        end
      end, nil, "buff.on_pulse=" .. self.name)
    end
    
    pulse()
  end
  local old_t = self.time
  self:set_remaining(self.time)
  self.removed = nil
  if self:is_enable() then
    if not self.has_on_add then
      self.has_on_add = true
      if self.on_add then
        self:on_add()
      end
      if self.restrictions then
        for i = 1, #self.restrictions do
          self:add_restriction(self.restrictions[i])
        end
      end
      self:effect_init()
    end
    if self.removed then
      return
    end
    self.target:event_notify("单位-获得状态", self.target, self)
    if self.source then
      self.source:event_notify("单位-添加状态", self.source, self.target, self)
    end
    if self.inactive_remove then
      self:add_trg(self.target:event_path("script\\game\\map\\buff\\base.lua:751")("单位-脱离战斗")(function(trg)
        self:remove()
      end))
    end
    self:send_tips(true)
  end
  if self.target:is_pause_buff() then
    if not self.no_pause then
      self:pause(true)
    end
  end
  if self.time ~= old_t then
    self:set_remaining(self.time)
  end
  return self
end

function mt:is_enable()
  return self.disable_count == 0
end

function mt:enable()
  if not self.target:is_alive() and not self.keep then
    return
  end
  self.disable_count = self.disable_count - 1
  if not self.removed and self.added and self.disable_count == 0 and not self.has_on_add then
    self.has_on_add = true
    if self.on_add then
      self:on_add()
    end
    if self.restrictions then
      for i = 1, #self.restrictions do
        self:add_restriction(self.restrictions[i])
      end
    end
    self:effect_init()
    if self.removed then
      return
    end
    self.target:event_notify("单位-获得状态", self.target, self)
    if self.source then
      self.source:event_notify("单位-添加状态", self.source, self.target, self)
    end
  end
end

function mt:disable()
  self.disable_count = self.disable_count + 1
  if not self.removed and self.added and self.disable_count == 1 and self.has_on_add then
    self.has_on_add = nil
    if self.on_remove then
      self:on_remove()
    end
    self:remove_trg()
    self:remove_attr()
    self:remove_restriction()
    self.target:event_notify("单位-失去状态", self.target, self)
  end
end

function mt:add_attr(name, val, cover)
  if not self.added then
    return
  end
  if not self._attr_list then
    self._attr_list = {}
  end
  local attr = self._attr_list
  local u = self.target
  local dlt = val
  if cover then
    dlt = val - (attr[name] or 0)
    attr[name] = val
  else
    attr[name] = (attr[name] or 0) + dlt
  end
  if dlt ~= 0 then
    u:add(name, dlt, self.title or self.name)
  end
end

function mt:get_attr_tip(name)
  if not self.added then
    return ""
  end
  if not self._attr_list then
    return ""
  end
  local attr = self._attr_list
  local tips = {}
  for name, value in util.sortPairs(attr) do
    if value ~= 0 then
      tips[#tips + 1] = game.get_attr_add_fmt(name, value)
    end
  end
  return table.concat(tips, "\n")
end

function mt:get_attr(name)
  if not self.added then
    return 0
  end
  if not self._attr_list then
    return 0
  end
  local attr = self._attr_list
  return attr[name] or 0
end

function mt:remove_attr(name)
  if not self._attr_list then
    return
  end
  local attr = self._attr_list
  local u = self.target
  if name then
    if not attr[name] then
      return
    end
    if attr[name] ~= 0 then
      u:add(name, -attr[name], self.title or self.name)
    end
    attr[name] = nil
  else
    for name, value in util.sortPairs(attr) do
      if value ~= 0 then
        u:add(name, -value, self.title or self.name)
      end
    end
    self._attr_list = nil
  end
end

local key_color = {
  chance = "FFFF8040",
  area = "FF80FF80",
  attr = "FFFF80C0",
  damage = "FFFF0000",
  dmg = "FFFF0000",
  cool = "FF0080FF",
  heal = "FF30A050"
}
local math_tointeger = math.tointeger
local format_number = string.conver_number
local special_tip = {
  source = function(self)
    if not self.source then
      return ""
    end
    return "|cffffcc00" .. self.source:get_show_name() .. "|r"
  end
}

function mt:get_tip()
  local s = self.tip:gsub("'(.-)'", function(k)
    if special_tip[k] then
      return special_tip[k](self)
    end
    local color
    for key, v in pairs(key_color) do
      if k:find(key) then
        color = v
        break
      end
    end
    color = color or "ffffcc00"
    local value = self[k]
    local s
    if value then
      if type(value) == "number" then
        if k:find("stack") then
          s = "|c" .. color .. format_number(value) .. "|r"
        else
          s = "|c" .. color .. format_number(value * self:get_stack()) .. "|r"
        end
      else
        s = "|c" .. color .. ("%q"):format(value):sub(2, -2) .. "|r"
      end
    end
    return s
  end)
  if self.attr_tip then
    s = s .. (0 < #s and "|n" or "") .. self.attr_tip
  end
  return s
end

function mt:get_art()
  return self.art or self.skill and self.skill:get_art() or "ReplaceableTextures\\PassiveButtons\\PASBTNScout.blp"
end

function mt:get_title()
  return self.title or self.name
end

function mt:fresh()
end

game.buff = setmetatable({}, {
  __index = function(self, key)
    local obj = {}
    setmetatable(obj, buff)
    self[key] = obj
    return obj
  end,
  __call = function(self, tbl)
    if #tbl == 0 then
      return
    end
    local key = tbl[1]
    local object = self[key]
    for i = 1, #tbl do
      local name = tbl[i]
      self[name] = object
    end
    return object
  end
})
game.buff_class = buff
