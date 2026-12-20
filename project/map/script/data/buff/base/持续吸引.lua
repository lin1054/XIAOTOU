
local mt = game.buff["持续吸引"]
mt.pulse = 0.016
mt.follow_target = nil
mt.speed = 250
mt.detach_distance = 200
mt.min_distance = 30

function mt:on_pulse()
  if not self.follow_target and self.damage_info and self.damage_info.damage_center then
    self.follow_target = self.damage_info.damage_center:get_point()
  end
  if not self.detach_distance then
    self.detach_distance = self.skill and (self.skill.area or self.skill.hit_area) or 200
  end
  if self.follow_target.removed then
    self:remove()
    return
  end
  local pos = self.follow_target:get_point()
  local cur = self.target:get_point()
  if pos * cur > self.detach_distance then
    self:remove()
    return
  end
  if self.min_distance >= pos * cur then
    return
  end
  self.target:set_position(cur - {
    cur / pos,
    self.speed * self.pulse
  }, false, false)
end
