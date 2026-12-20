
game.BUFF = {}

function game.BUFF:TIME_COVER(new)
  if new.time > self:get_remaining() then
    self:set_remaining(new.time)
    self.skill = new.skill
  end
  return false
end

function game.BUFF:LEVEL_UP(new)
  if self.level>=(self.max_level or 999) then
    return false
  end
  if not self.no_reset_time then
    if self.addtime then
      self:set_remaining(self:get_remaining()+new.time)
      
    else
      self:set_remaining(new.time)
    end
  end
  self.level = self.level + 1
  self:set_stack(self.level)
  return false
end

function game.BUFF:SAME_SKILL_TIME_COVER(new)
  if self.skill ~= new.skill then
    return true
  end
  if new.time > self:get_remaining() then
    self:set_remaining(new.time)
  end
  return false
end

function game.BUFF:SAME_SKILL_TIME_STACK_COVER(new)
  if self.skill ~= new.skill then
    return true
  end
  self:add_stack(new.stack_count or 1)
  if self:get_stack() <= 0 then
    return false
  end
  if new.time > self:get_remaining() then
    self:set_remaining(new.time)
  end
  return false
end

local create_template = function(set_class)
  return setmetatable({}, {
    __index = function(self, name)
      local obj = game.buff[name]
      set_class(obj)
      local init = {
        "on_add",
        "on_remove",
        "on_finish",
        "on_pulse",
        "on_cover",
        "on_cast"
      }
      local hook = {}
      for i, key in ipairs(init) do
        if obj[key] then
          hook[key] = true
        end
      end
      local tbl = setmetatable({}, {
        __newindex = function(self, key, val)
          if hook[key] then
            obj["__" .. key] = val
            return
          end
          obj[key] = val
        end,
        __index = function(self, key)
          if hook[key] then
            return obj["__" .. key]
          end
          return obj[key]
        end
      })
      self[name] = tbl
      return tbl
    end
  })
end
game.orb_buff = create_template(function(mt)
  log.warn("注册弃用的BUFF")
  mt.orb_effect = nil
  mt.orb_count = 0
  mt.model = nil
  mt.ref = "weapon"
  mt.on_cast = nil
  mt.on_start = nil
  mt.on_hit = nil
  
  function mt:on_cast(damage)
    if self.__on_cast and self:__on_cast(damage) then
      return false
    end
    if self.orb_count == -1 then
      return true
    end
    if self.orb_count <= 0 then
      return false
    end
    self.orb_count = self.orb_count - 1
    if self.orb_count == 0 then
      self.orb_count = -1
    end
    return false
  end
  
  function mt:on_add()
    self.running_trgs = {}
    self.orb_trg1 = self.target:event_path("script\\game\\map\\buff\\template.lua:113")("单位-攻击抬手")(function(trg, source, target)
      if self.on_start and self:on_start(source, target) then
        return
      end
      self.flag = true
    end)
    self.orb_trg2 = self.target:event_path("script\\game\\map\\buff\\template.lua:122")("单位-攻击出手")(function(trg, damage)
      if self.flag or damage.active_orb then
        if not damage.active_orb then
          self.flag = nil
        end
        if self:on_cast(damage) then
          return
        end
        if self.on_hit then
          table.insert(self.running_trgs, damage:event_path("script\\game\\map\\buff\\template.lua:129")("法球命中")(function(trg, damage)
            table.removeValue(self.running_trgs, trg)
            trg:disable()
            self:on_hit(damage)
            trg:enable()
            if self.orb_count == -1 then
              self:remove()
            end
          end))
        end
      end
    end)
    self.orb_trg3 = self.target:event_path("script\\game\\map\\buff\\template.lua:141")("法球命中")(function(trg, damage)
      if self.on_start and self:on_start(damage) then
        return
      end
      if self:on_cast(damage) then
        return
      end
      if self.on_hit then
        trg:disable()
        self:on_hit(damage)
        trg:enable()
        if self.orb_count == -1 then
          self:remove()
        end
      end
    end)
    if self.model then
      self.orb_effect = self.target:add_effect(self.ref, self.model)
    end
    if self.__on_add then
      self:__on_add()
    end
  end
  
  function mt:on_remove()
    for i = 1, #self.running_trgs do
      table.remove(self.running_trgs, 1):remove()
    end
    if self.orb_trg1 then
      self.orb_trg1:remove()
    end
    if self.orb_trg2 then
      self.orb_trg2:remove()
    end
    if self.orb_trg3 then
      self.orb_trg3:remove()
    end
    if self.orb_effect then
      self.orb_effect:remove()
    end
    if self.__on_remove then
      self:__on_remove()
    end
  end
end)
game.aura_buff = create_template(function(mt)
  function mt:on_add()
    if not self.aura_pulse then
      self.aura_pulse = 0.5
    end
    local aura_pulse = self.aura_pulse * 1000
    local hero = self.target
    self.child_buff = self.child_buff or self.name
    local child_pulse = game.buff[self.child_buff].pulse or self.pulse
    if not self.aura_child then
      if self.name == self.child_buff then
        self.selector:is_not(hero)
      end
      self.aura_node = {}
      self.aura_timer = hero:loop_path("script\\game\\map\\buff\\template.lua:189")(aura_pulse, function()
        if not hero:is_alive() then
          for u in pairs(self.aura_node) do
            self.aura_node[u]:remove()
            self.aura_node[u] = nil
          end
          return
        end
        local update = {}
        local delete = {}
        self.selector:select(function(u)
          update[u] = true
        end)
        for u in pairs(self.aura_node) do
          if not update[u] then
            table.insert(delete, u)
          end
        end
        for _, u in ipairs(delete) do
          self.aura_node[u]:remove()
          self.aura_node[u] = nil
        end
        for u in pairs(update) do
          if not self.aura_node[u] then
            self.aura_node[u] = u:add_buff(self.child_buff)({
              source = self.source,
              skill = self.skill,
              data = self.data,
              aura_child = true,
              parent_buff = self,
              pulse = child_pulse
            })
          end
        end
      end)
      self.aura_timer:on_timer()
    end
    if self.__on_add then
      self:__on_add()
    end
  end
  
  function mt:on_remove()
    if self.aura_timer then
      self.aura_timer:remove()
    end
    if self.aura_node then
      for u, buff in pairs(self.aura_node) do
        buff:remove()
      end
    end
    if self.__on_remove then
      self:__on_remove()
    end
  end
  
  function mt:on_cover(new)
    if self.title or self.name == self.child_buff then
      if not new.aura_child then
        return true
      end
      self:set_remaining(new.time)
      return false
    else
      if self.__on_cover then
        return self:__on_cover(new)
      end
      return true
    end
  end
end)
game.shield_buff = create_template(function(mt)
  mt.is_shield_buff = true
  
  function mt:on_add()
    local hero = self.target
    local shields = hero.shields
    if not self.shield_rate and not self.life then
      self.shield_rate = self.skill and self.skill.buff_shield_rate
    end
    if not shields then
      shields = {}
      hero.shields = shields
    end
    table.insert(shields, self)
    if not self.life and self.shield_rate then
      self.life = self.shield_rate * hero:get(self.shield_attr or "生命上限") / 100
    end
    hero:add("护盾", self.life)
    if self.__on_add then
      self:__on_add()
    end
  end
  
  function mt:on_remove()
    local hero = self.target
    local shields = hero.shields
    for i = 1, #shields do
      if shields[i] == self then
        table.remove(shields, i)
        break
      end
    end
    hero:add("护盾", -self.life)
    if self.__on_remove then
      self:__on_remove()
    end
  end
  
  function mt:on_cover(dst)
    if not dst.shield_rate and not dst.life then
      dst.shield_rate = dst.skill and dst.skill.buff_shield_rate
    end
    if self.__on_cover then
      return self:__on_cover(dst)
    end
    if not dst.life and dst.shield_rate then
      dst.life = dst.shield_rate * self.target:get(dst.shield_attr or "生命上限") / 100
    end
    if dst.life and self.life < dst.life then
      self.target:add("护盾", dst.life - self.life)
      self.life = dst.life
    end
    if dst.time and self:get_remaining() < dst.time then
      self:set_remaining(dst.time)
    end
    return false
  end
  
  function mt:add_life(life)
    local hero = self.target
    if self.life + life <= 0 then
      hero:add("护盾", -self.life)
      self.life = 0
      self:remove()
      return
    end
    self.life = self.life + life
    self.target:add("护盾", life)
  end
end)
game.dot_buff = create_template(function(mt)
  mt.pulse = 0.2
  
  function mt:on_add()
    local count = math.floor(self.time / self.pulse)
    self.damages = {}
    for i = 1, count do
      self.damages[i] = self.damage
    end
    local last = self.time / self.pulse - count
    if last ~= 0 and type(self.damage) == "number" then
      self.damages[count + 1] = self.damage * last
    end
    if self.__on_add then
      self:__on_add()
    end
    self:on_pulse()
  end
  
  function mt:on_remove()
    if self.__on_remove then
      self:__on_remove()
    end
  end
  
  function mt:on_pulse()
    if #self.damages == 0 then
      return
    end
    local damage = self.damages[1]
    table.remove(self.damages, 1)
    if self.__on_pulse then
      self:__on_pulse(damage)
    end
  end
  
  function mt:on_cover(dst)
    local count = math.floor(dst.time / dst.pulse)
    for i = 1, count do
      if not self.damages[i] then
        self.damages[i] = dst.damage
      else
        self.damages[i] = self.damages[i] + dst.damage
      end
    end
    local last = dst.time / dst.pulse - count
    if last ~= 0 and type(dst.damage) == "number" then
      if not self.damages[count + 1] then
        self.damages[count + 1] = dst.damage * last
      else
        self.damages[count + 1] = self.damages[count] + dst.damage * last
      end
    end
    self:set_remaining(dst.time)
    if self.__on_cover then
      return self:__on_cover(dst)
    end
    return false
  end
end)
local create_attr_tip = function(attr_list)
  local str = {}
  for index, value in ipairs(attr_list) do
    local name = value[1]:gsub("%%", "")
    local val = tostring(string.conver_number(value[2]))
    if value[1]:find("%%") then
      val = val .. "%"
    end
    table.insert(str, game.get_attr_add_fmt(value[1], value[2]))
  end
  return table.concat(str, "\n") .. " "
end
game.attr_buff = create_template(function(mt)
  mt.attr_list = false
  
  function mt:on_add()
    local unit = self.target
    self.attr_list = {}
    local cur_stack = self:get_stack()
    if not self.attr and self.skill then
      local skill = self.skill
      self.buff_level = skill:get_level()
      self.attr = {}
      local i = 1
      if skill.buff_attr1 then
        repeat
          local is_rate = skill["buff_attr_rate" .. i]
          table.insert(self.attr, {
            skill["buff_attr" .. i] .. (is_rate and "%" or ""),
            is_rate or skill["buff_attr_num" .. i] or 0
          })
          i = i + 1
        until not skill["buff_attr" .. i]
      end
    end
    for k, v in ipairs(self.attr) do
      if v[1] and v[2] then
        table.insert(self.attr_list, {
          v[1],
          v[2] * cur_stack
        })
        self:add_attr(v[1], v[2] * cur_stack, true)
      end
    end
    if not self.hide_attr_tip then
      self.attr_tip = create_attr_tip(self.attr_list)
    end
    if self.__on_add then
      self:__on_add()
    end
  end
  
  function mt:on_pulse()
    if self.__on_pulse then
      self:__on_pulse()
    end
  end
  
  function mt:on_cover(dst)
    if self.__on_cover then
      return self:__on_cover(dst)
    end
    local unit = self.target
    if self.attr_list then
      for k, v in ipairs(self.attr_list) do
        self:remove_attr(v[1])
      end
    end
    self.attr_list = {}
    if dst.max_stack and self.max_stack then
      self.max_stack = math.max(self.max_stack, dst.max_stack)
    end
    self:add_stack(dst.stack_count or 1)
    local cur_stack = self:get_stack()
    if cur_stack <= 0 then
      return
    end
    if not dst.attr and dst.skill then
      local skill = dst.skill
      local buff_level = skill:get_level()
      if buff_level > self.buff_level or self.keep then
        self.skill = skill
        self.buff_level = buff_level
      else
        skill = self.skill
      end
      dst.attr = {}
      local i = 1
      if skill.buff_attr1 then
        repeat
          local is_rate = skill["buff_attr_rate" .. i]
          table.insert(dst.attr, {
            skill["buff_attr" .. i] .. (is_rate and "%" or ""),
            is_rate or skill["buff_attr_num" .. i] or 0
          })
          i = i + 1
        until not skill["buff_attr" .. i]
      end
    end
    for k, v in ipairs(dst.attr or self.attr or {}) do
      table.insert(self.attr_list, {
        v[1],
        v[2] * cur_stack
      })
      self:add_attr(v[1], v[2] * cur_stack, true)
    end
    if not self.hide_attr_tip then
      self.attr_tip = create_attr_tip(self.attr_list)
    end
    if not dst.dont_fresh_time and dst.time then
      self:set_remaining(dst.time)
    end
    if self.after_cover then
      self:after_cover(dst)
    end
    return false
  end
end)
