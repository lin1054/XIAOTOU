
  local mt = game.buff["角色debuff"]
  
  function mt:on_add()
    local buff = self
    local unit = self.target
    buff:add_trg(unit:event_path("script\\data\\buff\\禁止传送.lua:6")("单位-传送完成")(function(trg)
      if buff.use_stun then
        unit:add_buff("晕眩")({
          time = buff.use_stun,
          source = unit
        })
      end
    end))
  end
  