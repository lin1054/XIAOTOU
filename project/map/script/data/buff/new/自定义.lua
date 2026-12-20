
local mt = game.buff["自定义"]
--mt.buff = true
for index, bd in ipairs(XLS['BUFF']) do
  local ed = game.data.buff[bd['名称']]
  local eb
  if not ed then
    eb = table.clone(game.data.buff['晕眩'])
  else
    eb = game.data.buff[bd['名称']]
  end
  game.data.buff[bd['名称']] = eb
  eb.art = bd['图标']
  eb.tip = bd['描述']
  eb.types = {}
  for key, value in pairs(bd['类型']) do
    eb.types[value] = true
  end
  eb.tag_name = bd['标签']
  eb.effect_data = bd['特效组']
end
local eb = game.data.buff
function mt:on_add()
  local u=self.target
  if self.start_condition and not self:start_condition() then
      self:remove()
      return
  end
  -- 判断是否满足BUFF添加条件 如果不满足就删除这个BUFF而且不做任何事情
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
  self.level = self.level or 1
  self.level = math.max(1,self.level)
  self._buff_timers = {}
  self._buff_triggers = {}
  self._is_removed = false
  if self.on_trigger then
    if self.on_trigger.trg_code then
      local trg = self.on_trigger.trg_code(self)
      if trg then
        self._buff_triggers = trg
      end
    end
    if self.on_trigger.code then
      local timer_func = function ()
        if not self._is_removed and self.on_trigger and self.on_trigger.code then
            local success, err = pcall(function()
                self.on_trigger.code(self.on_trigger, self)
            end)
            if not success then
                log.error("BUFF触发器错误:", err)
            end
        end
      end
      local timer = self.target:loop(self.on_trigger.time*1000,timer_func)
      if timer then
        table.insert(self._buff_timers,timer)
        timer:on_timer()
      end
    end
  end
  if self.atr then
    if type(self.atr)=="table" then
      self.o_atr = table.clone(self.atr)
      for key, value in ipairs(self.atr) do
        u:add(value.name,value.value)
      end
      else
        u:add(self.atr,self.value)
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
function mt:update_atr()
  if self._is_removed then return end
  local u=self.target
  if self.o_atr then
    for key, value in ipairs(self.o_atr) do
      u:add(value.name,-value.value)
    end
    for key, value in ipairs(self.atr) do
       u:add(value.name,value.value)
    end
    self.o_atr = table.clone(self.atr)
  end
end
function mt:on_remove(new)
  if self._is_removed then return end
  local u=self.target

  if self._buff_timers then
      for i = 1, #self._buff_timers, 1 do
        local timer = table.remove(self._buff_timers,1)
        timer:remove()
      end
  end
  if self._buff_triggers then
      for i = 1, #self._buff_triggers, 1 do
        local trg = table.remove(self._buff_triggers,1)
        if trg and trg.remove then
          trg:remove()
        end
      end
  end
  if self.atr then
    if type(self.atr)=="table" then
      for key, value in ipairs(self.atr) do
        u:add(value.name,-value.value)
      end
      else
        u:add(self.atr,-self.value)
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

mt.on_cover = game.BUFF.TIME_COVER
