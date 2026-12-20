
local mt = game.buff.DOT
mt.cover_type = 2
mt.cover_rule = 2
mt.pulse = 1
mt.debuff = true
mt.damage_rate = 25
mt.damage_attr = "攻击"
mt.damage_type = "物理"

function mt:on_pulse()
  local target = self.target
  local u = self.source
  local dmg = u:get(self.damage_attr) * self.damage_rate / 100
  target:damage({
    source = u,
    damage = dmg,
    damage_type = self.damage_type,
    enable_attacker_events = false,
    enable_damaged_events = false,
    skill = false,
    no_life_steal = true,
    damage_tip = self:get_title()
  })
end

function mt:on_remove()
  if self.time % self.pulse == 0 then
    self:on_pulse()
  end
end
