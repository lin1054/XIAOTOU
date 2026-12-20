
local mover = game.mover_class
mover.target = {}
setmetatable(mover.target, mover.target)
mover.target.__index = {
  mover_type = "target",
  hit_range = nil,
  turn_speed = 99999,
  checkHit = function(self)
    local hit_range = self.target.type == "unit" and self.target:get_collision() / 2 or 8
    if self.distance < hit_range + (self.hit_range or self.speed * self.FRAME * self.time_scale) then
      local p = self.target:get_point()
      p = p - {
        p / self.mover:get_point(),
        hit_range
      }
      p[3] = self.target_high
      self.mover:set_position(p, not self.block, self.super)
      if self.target.owner then
        self.target = self.target
        if self:isMissile() and self.target:event_dispatch("单位-即将被投射物击中", self.target, self) then
          self:remove()
          return
        end
      end
      mover.on_finish(self)
    end
  end,
  next = function(self)
    if self.target.type == "unit" and not self.target:is_alive() then
      self.target = self.target:get_point()
    end
    local speed = self.speed * self.time_scale * self.FRAME
    local p1, p2 = self.mover:get_point(), self.target:get_point()
    self.distance = p1 * p2
    local target_angle = p1 / p2
    local turn_speed = self.turn_speed * self.time_scale * self.FRAME
    if turn_speed >= math.angle(target_angle, self.angle) then
      self.angle = target_angle
    elseif math.angle(target_angle, self.angle + turn_speed) < math.angle(target_angle, self.angle - turn_speed) then
      self.angle = self.angle + turn_speed
    else
      self.angle = self.angle - turn_speed
    end
    if self.missile and self.angle or self.force_facing then
      if not self.arc then
        self.mover:set_facing(self.angle + self.off_angle, true)
      else
        self.mover:set_rotate_world(0, self.arc_current_angle or 0, self.angle + self.off_angle)
      end
    end
    self.next_point = p1 - {
      self.angle,
      speed
    }
  end,
  create = function(self)
    if not self.angle then
      self.angle = self.start:get_point() / self.target:get_point()
    end
    if not self.target_high then
      if self.target.type == "unit" then
        local targetZ = self.target:get_impactZ(0)
        if targetZ == 0 then
          self.target_high = 0 + self.target:get_high()
        else
          self.target_high = targetZ + self.target:get_size() * (game.rnd.mover() - 0.5) * targetZ * 0.6 + self.target:get_high()
        end
      else
        self.target_high = self.high
      end
    end
    self.distance = self.start:get_point() * self.target:get_point()
    if not self.path and not self.on_block then
      self.path = true
    end
    return self
  end
}
setmetatable(mover.target.__index, mover)

function game.mover.target(data)
  setmetatable(data, mover.target)
  return data:launch()
end
