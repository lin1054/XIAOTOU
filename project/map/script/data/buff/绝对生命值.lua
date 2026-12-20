
local mt = game.buff["基地绝对生命值"]

function mt:on_add()
  local buff = self
  local hero = self.target
  buff:add_trg(hero:event_path("script\\data\\buff\\绝对生命值.lua:6")("受到伤害即将结算")(function(trg, dmg)
    if not dmg:is_common_attack() then
      return true
    end
    dmg:set_current_damage(game.data.cfg["对基地伤害"][dmg.source.name] or 1, "真实")
  end))
end

local mt = game.buff["召唤物绝对生命"]

function mt:on_add()
  local buff = self
  local hero = self.target
  buff:add_trg(hero:event_path("script\\data\\buff\\绝对生命值.lua:17")("受到伤害即将结算")(function(trg, dmg)
    if not dmg:is_common_attack() then
      return true
    end
    dmg:set_current_damage(1, "真实")
  end))
end
