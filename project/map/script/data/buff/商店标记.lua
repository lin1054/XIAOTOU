
for i = 1, 4 do
  local mt = game.buff["商店标记" .. i]
  
  function mt:on_add()
    local buff = self
    game.ignore_async_check = true
    if game.player.self.id == i and buff.first_show then
      buff.eff = game.effect_ex({
        name = "商店感叹号",
        follow = buff.target
      })
    else
      buff.eff = game.effect_ex({
        name = "商店感叹号",
        follow = buff.target
      })
      buff.eff:hide()
    end
    game.ignore_async_check = false
    buff:add_trg(game.player[i]:event_path("script\\data\\buff\\商店标记.lua:23")("玩家-选择单位")(function(trg, p, u)
      if u == buff.target then
        buff:remove()
        u:add_buff("商店标记" .. i)({source = u, first_show = false})
      end
    end))
  end
  
  function mt:on_remove()
    local buff = self
    if buff.eff then
      buff.eff:remove()
      buff.eff = nil
    end
  end
end
