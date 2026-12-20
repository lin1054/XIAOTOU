local mt = game.buff["范围光环"]
mt.types = {}
local eb = game.data.buff
function mt:on_add()
  local u = self.target
  -- 判断是否满足BUFF添加条件 如果不满足就删除这个BUFF而且不做任何事情

  local ins = self
  local lv = self.lv
  local su = self.source
  local bd = eb[self.title]
  if bd then
    self.art = bd.art
    self.tip = bd.tip
    self.types = bd.types
    self.tag_name = bd.tag_name
    self.effect_data = self.eff_data or bd.effect_data
    --自定义打击特效
  end
  ins.gu = {}
  ins.rangetimer = game.loop(500, function(ti)
    --这不是一个好的选择
    local g = game.selector():in_range(su:get_point(), self.range or 256)
    --如果以前有的单位现在没有就代表它离开了buff范围就让它反作用一下
    for _, v in ipairs(ins.gu) do
      if table.indexOf(g, v.unit) == -1 then
        --这个单位不在作用范围了就反作用
        if v.atr then
          for key, value in ipairs(v.atr) do
            v.unit:add(value.name, -value.value)
            v.unit:remove_buff(self.title)
            --print("不在作用范围",v.unit,key,-value,v.unit:get(key))
          end
        end
        table.remove(ins.gu, _)
      end
    end
    for key, m in g:ipairs() do
      if table.indexOf(ins.gu, m) == -1 then
        --如果这个单位没被作用过就让它作用一下
        if self:condition(m) then
          local d = {}
          self:on_range(m,d)
          if self.atr then
            for k, v in ipairs(self.atr) do
              m:add_buff("自定义")({
                title = self.buff_title or self.title,
                acton = true,
                data = d
              })
              m:add(v.name, v.value)
              --print("进入在作用范围",m,k,v,m:get(k))
            end
          end
          table.insert(ins.gu, {
            unit = m,
            atr = self.atr,
          })
        end
      else
        --如果它被作用过就不管了
      end
    end
  end)

  -- 当BUFF被添加执行
  if self.on_start then
    self:on_start()
  end
end

function mt:on_remove(new)
  local u = self.target.handle
  local ins = self
  if self.on_trigger then
    if self.on_trigger.trg then
      for key, value in ipairs(self.on_trigger.trg) do
        value:remove()
      end
      
    end
  end
  
  for _, v in ipairs(ins.gu) do
    if v.atr then
      for key, value in ipairs(v.atr) do
        v.unit:remove_buff(self.title)
        v.unit:add(value.name, -value.value)
      end
    end
  end
  if self.on_finish then
    self:on_finish()
  end
  self.rangetimer:remove()
  
end

mt.on_cover = game.BUFF.TIME_COVER
