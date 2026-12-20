
  local mt = game.buff["魔羊的囚徒"]
  
  
  function mt:on_add()
    local u=self.target.handle
    self.mod = code.GetUnitAttribStr(u,"模型")
    japi.DzSetUnitModel(u,"units\\critters\\Sheep\\Sheep.mdl")
    jass.UnitAddAbility(u,luaid('AISe'))
    -- 判断是否满足BUFF添加条件 如果不满足就删除这个BUFF而且不做任何事情
    if self.start_condition then
      if not self:start_condition() then
        self:remove()
        return
      end
    end
    if self.atr then
if type(self.atr)=="table" then
      
      for key, value in pairs(self.atr) do
        code.LAddUnitAttrib(u,key,value)
      end
      else
        code.LAddUnitAttrib(u,self.atr,self.value)
    end
end
    -- 当BUFF被添加执行
    if self.on_start then
      self:on_start()
    end
  end
  
  function mt:on_remove(new)
    local u=self.target.handle
    japi.DzSetUnitModel(u,self.mod)
    jass.UnitRemoveAbility(u,luaid('AISe'))
    if self.atr then
    if type(self.atr)=="table" then
      for key, value in pairs(self.atr) do
        code.LAddUnitAttrib(u,key,-value)
      end
      else
        code.LAddUnitAttrib(u,self.atr,-self.value)
    end
  end
    if self.on_finish then
      self:on_finish()
    end
  end
  
  mt.on_cover = game.BUFF.TIME_COVER
  