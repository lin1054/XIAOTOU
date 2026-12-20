
local mover = game.mover_class
mover.follow = {}
setmetatable(mover.follow, mover.follow)
mover.follow.__index = {
  type = "mover_follow",
  high_controller = true,
  target = nil,
  angle = nil,
  distance = 0,
  face = nil,
  x = nil,
  y = nil,
  height_f = 0,
  checkHit = function(self)
    return false
  end,
  next = function(self)
    local angle = self.angle
    if self.face then
      local face = self.target:get_facing()
      self.mover:set_facing(nil, nil, face + self.face)
      angle = angle + face
    end
    self.next_point = self.target:get_point(true) - {
      angle,
      self.distance,
      0
    }
  end,
  create = function(self)
    if not self.start then
      self.start = self.mover or self.source
    end
    if not self.angle then
      self.angle = self.start:get_point() / self.target:get_point()
      local p = game.point(self.x, self.y)
      local p0 = game.point(0, 0)
      self.angle = p0 / p
      self.distance = p0 * p
    end
    self.target_high = self.target_high or self.high or self.target:get_high()
    return self
  end
}
setmetatable(mover.follow.__index, mover)

function game.mover.follow(data)
  setmetatable(data, mover.follow)
  return data:launch()
end
