
local mt = game.buff["霜冻"]
function mt:on_add()
  local u=self.target
  -- 判断是否满足BUFF添加条件 如果不满足就删除这个BUFF而且不做任何事情
  if self.on_trigger then
    if self.on_trigger.code then
      self.on_trigger.timer = self.target:loop(self.on_trigger.time*1000,function ()
        self.on_trigger.code(self.on_trigger)
      end)
    end
  end
  if self.start_condition then
    if not self:start_condition() then
      self:remove()
      return
    end
  end
  if self.atr then
    if type(self.atr)=="table" then
    
      for key, value in pairs(self.atr) do
        u:add(key,value)
      end
      else
        u:add(self.atr,self.value)
    end
  end
  
  -- 当BUFF被添加执行
  if self.on_start then
    self:on_start()
  end
end

function mt:on_remove(new)
  local u=self.target
  if self.on_trigger then
    if self.on_trigger.timer then
      self.on_trigger.timer:remove()
    end
    if self.on_trigger.trg then
      for key, value in pairs(self.on_trigger.trg) do
        value:remove()
      end
      
    end
  end
  if self.atr then
    if type(self.atr)=="table" then
      for key, value in pairs(self.atr) do
        u:add(key,-value)
      end
      else
        u:add(self.atr,-self.value)
    end
  end
  
  if self.on_finish then
    self:on_finish()
  end
end

mt.on_cover = game.BUFF.TIME_COVER
