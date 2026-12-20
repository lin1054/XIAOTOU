
local mover = game.mover_class
mover.line = {}
setmetatable(mover.line, mover.line)
mover.line.__index = {
  mover_type = "line",
  checkHit = function(self)
    local speed = self.speed * self.FRAME * self.time_scale
    if speed > self.distance then
      local p1 = self.mover:get_point()
      local p2 = p1 - {
        self.angle,
        self.distance,
        0
      }
      self.mover:set_position(p2, self.path, self.super)
      if mover.on_finish(self) then
        return
      end
    end
  end,
  next = function(self)
    local speed = self.speed * self.time_scale * self.FRAME
    local p1 = self.mover:get_point()
    self.distance = self.distance - speed
    if self.missile and self.angle or self.force_facing then
      self.mover:set_facing(self.angle + self.off_angle, true)
    end
    self.next_point = p1 - {
      self.angle,
      speed
    }
  end,
  create = function(self)
    if self.target then
      if not self.angle then
        self.angle = self.start:get_point() / self.target:get_point()
      end
      if not self.distance then
        self.distance = self.start:get_point() * self.target:get_point()
      end
    end
    self.target_high = self.target_high or self.high
    return self
  end
}
setmetatable(mover.line.__index, mover)

function game.mover.line(data)
  setmetatable(data, mover.line)
  return data:launch()
end
