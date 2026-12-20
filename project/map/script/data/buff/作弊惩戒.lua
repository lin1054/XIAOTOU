
local mt = game.buff["作弊惩戒"]

function mt:on_add()
  local buff = self
  local unit = self.target
  buff:add_trg(unit:event_path("script\\data\\buff\\作弊惩戒.lua:6")("伤害初始化")(function(trg, damage)
    damage.not_kill = true
  end))
end
