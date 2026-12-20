local mt = game.buff["分层属性增加"]
mt.level = 1
mt.max_level = 1
mt.types = {}
local eb = game.data.buff
function mt:on_stack_change(old_count, stack_count)
  self:remove_atr(old_count)
  self:add_atr(stack_count)
end

function mt:on_add()
  if self.start_condition and not self:start_condition() then
    self:remove()
    return
  end
  local bd = eb[self.title]
  if bd then
    self.art = bd.art
    self.tip = bd.tip
    self.types = bd.types
    self.tag_name = bd.tag_name
    self.effect_data = self.eff_data or bd.effect_data
    --自定义打击特效
  end
  if self.show_skill then
    self.art = self.show_skill:get_art()
  end
  self._buff_timers = {}
  self._buff_triggers = {}
  self._is_removed = false
  self:add_atr(self.level)
  if self.can_leveldown then
    local time = self.time
    local timer_func = function()
      if not self._is_removed then
        local success, err = pcall(function()
          --self:remove_atr(self.level)
          self:add_stack(-1)
          --self:add_atr(self.level)
          self:set_remaining(self.time)
        end)
        if not success then
          log.error("BUFF触发器错误:", err)
        end
      end
    end
    local timer = self.target:loop((time * 1000) - 1, timer_func)
    if timer then
      table.insert(self._buff_timers, timer)
    end
  end
  if self.on_trigger then
    if self.on_trigger.trg_code then
      local trg = self.on_trigger.trg_code(self)
      if trg then
        self._buff_triggers = trg
      end
    end
    if self.on_trigger.code then
      local timer_func = function()
        if not self._is_removed and self.on_trigger and self.on_trigger.code then
          local success, err = pcall(function()
            self.on_trigger.code(self.on_trigger, self)
          end)
          if not success then
            log.error("BUFF触发器错误:", err)
          end
        end
      end
      local timer = self.target:loop(self.on_trigger.time * 1000, timer_func)
      if timer then
        table.insert(self._buff_timers, timer)
      end
    end
  end
  -- 当BUFF被添加执行
  if self.on_start then
    local success, err = pcall(function()
      self:on_start()
    end)
    if not success then
      print("BUFF on_start错误:", err)
      self:remove()
      return
    end
  end
end

function mt:add_atr(lv)
  if self._is_removed then return end
  if self.atr_no_level then
    lv = 1
  end
  if self.atr then
    if type(self.atr) == "table" then
      for key, value in ipairs(self.atr) do
        self.target:add(value.name, value.value * lv)
      end
    else
      self.target:add(self.atr, self.value * lv)
    end
  end
end

function mt:remove_atr(lv)
  if self._is_removed then return end
  if self.atr_no_level then
    lv = 1
  end
  if self.atr then
    if type(self.atr) == "table" then
      for key, value in ipairs(self.atr) do
        self.target:add(value.name, -value.value * lv)
      end
    else
      self.target:add(self.atr, -self.value * lv)
    end
  end
end

function mt:on_remove(new)
  if self._is_removed then return end
  if self.can_leveldown then
    self:remove_atr(math.max(1, self.stack_count or 1))
  else
    self:remove_atr(self.level)
  end

  if self._buff_timers then
    for i = 1, #self._buff_timers, 1 do
      local timer = table.remove(self._buff_timers, 1)
      timer:remove()
    end
  end
  if self._buff_triggers then
    for i = 1, #self._buff_triggers, 1 do
      local trg = table.remove(self._buff_triggers, 1)
      if trg and trg.remove then
          trg:remove()
        end
    end
  end
  -- if self.on_finish then
  --   local success, err = pcall(function()
  --     self:on_finish()
  --   end)
  --   if not success then
  --     print("BUFF on_finish错误:", err)
  --     self:remove()
  --     return
  --   end
  -- end
  self._is_removed = true
end

mt.on_cover = game.BUFF.LEVEL_UP
