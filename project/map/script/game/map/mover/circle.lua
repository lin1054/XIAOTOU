
local mover = game.mover_class
mover.circle = {}
setmetatable(mover.circle, mover.circle)
mover.circle.__index = {
  mover_type = "circle",
  high_controller = true,
  turn_speed = 99999,
  extra_turn_speed_angle = 0,
  extra_turn_speed_elevation = 0,
  elevation_speed = 0,
  grand_angle = 0,
  target = nil,
  circle_angle = 0,
  circle_elevation = 0,
  circle_angle_speed = 360,
  circle_elevation_speed = 0,
  radius = 180,
  dead_zone = 30,
  callback_angle = 360,
  on_circle = nil,
  allow_negative = false,
  height = nil,
  extra_height = 0,
  off_rotate = nil,
  turn_speed_accel = 45,
  auto_rotate = true,
  elevation_rotate = true,
  follow_target_facing = false,
  elevation = nil,
  angle = nil,
  angle_speed = 0,
  add_increment_value = 0,
  speed = 9999999,
  max_distance_to_target = 600,
  checkHit = function(self)
    return false
  end,
  next = function(self)
    if self.target.removed then
      mover.on_finish(self)
    end
    local speed = self.speed * self.time_scale * self.FRAME
    if self.increment_value then
      self.add_increment_value = (self.add_increment_value or 0) + self.increment_value 
      self.radius = self.radius + self.increment_value 
    end
    
    local p1x, p1y, p1z = (self.next_point or self.start:get_point()):get()
    if not self.allow_negative then
      p1z = math.max(0, p1z)
    end
    local center = self.target:get_point()
    local cx, cy, cz = center:get()
    self.circle_angle = self.circle_angle + self.circle_angle_speed * self.time_scale * self.FRAME
    self.circle_elevation = self.circle_elevation + self.circle_elevation_speed * self.time_scale * self.FRAME
    if self.circle_angle > 360 then
      self.circle_angle = self.circle_angle - 360
    end
    if self.on_circle then
      self.grand_angle = self.grand_angle + math.abs(self.circle_angle_speed * self.time_scale * self.FRAME)
      if self.grand_angle >= self.callback_angle then
        self.callback_once = self.callback_once or {}
        table.insert(self.callback_once, self.on_circle)
        self.grand_angle = self.grand_angle % self.callback_angle
      end
    end
    if self.circle_elevation > 90 - self.dead_zone then
      self.circle_elevation_speed = -self.circle_elevation_speed
    end
    if self.circle_elevation < self.dead_zone - 90 then
      self.circle_elevation_speed = -self.circle_elevation_speed
    end
    local p2x = cx + self.radius * math.cos(self.circle_angle) * math.cos(-self.circle_elevation)
    local p2y = cy + self.radius * math.sin(self.circle_angle) * math.cos(-self.circle_elevation)
    local p2z = self.extra_height + (self.height and cz + self.height or cz + self.radius * math.sin(-self.circle_elevation))
    if not self.allow_negative and p2z < 0 then
      p2z = -p2z
      self.circle_elevation_speed = -self.circle_elevation_speed
    end
    local circle_xy_distance = math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y))
    local circle_angle = math.atan(p2y - p1y, p2x - p1x)
    local circle_elevation = -math.atan(p2z - p1z, circle_xy_distance)
    if not self.angle then
      self.angle = circle_angle
    end
    if not self.elevation then
      self.elevation = circle_elevation
    end
    local dlt_turn_speed = self.turn_speed_accel * self.time_scale * self.FRAME
    self.extra_turn_speed_angle = self.extra_turn_speed_angle + dlt_turn_speed
    self.extra_turn_speed_elevation = self.extra_turn_speed_elevation + dlt_turn_speed
    local turn_speed = self.turn_speed * self.time_scale * self.FRAME + self.extra_turn_speed_angle
    local elevation_speed = self.elevation_speed * self.time_scale * self.FRAME + self.extra_turn_speed_elevation
    local flag = true
    if turn_speed >= math.angle(circle_angle, self.angle) then
      self.angle = circle_angle
      self.extra_turn_speed_angle = math.max(0, turn_speed - math.angle(circle_angle, self.angle) - self.extra_turn_speed_angle)
    else
      flag = false
      if math.angle(circle_angle, self.angle + turn_speed) < math.angle(circle_angle, self.angle - turn_speed) then
        self.angle = self.angle + turn_speed
      else
        self.angle = self.angle - turn_speed
      end
    end
    if elevation_speed >= math.angle(circle_elevation, self.elevation) then
      self.elevation = circle_elevation
      self.extra_turn_speed_elevation = math.max(0, elevation_speed - math.angle(circle_elevation, self.elevation) - self.extra_turn_speed_angle)
    else
      flag = false
      if math.angle(circle_elevation, self.elevation + elevation_speed) < math.angle(circle_elevation, self.elevation - elevation_speed) then
        self.elevation = self.elevation + elevation_speed
      else
        self.elevation = self.elevation - elevation_speed
      end
    end
    self.distance = math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y) + (p2z - p1z) * (p2z - p1z))
    if self.max_distance_to_target < self.distance then
      speed = 9999999
    end
    if flag and speed > self.distance then
      self.next_point = game.point(p2x, p2y, p2z)
    else
      if speed > self.distance then
        speed = self.distance / 2
      end
      self.next_point = game.point(p1x + speed * math.cos(self.angle) * math.cos(-self.elevation), p1y + speed * math.sin(self.angle) * math.cos(-self.elevation), p1z + speed * math.sin(-self.elevation))
    end
    if self.auto_rotate or self.off_rotate then
      local x, y, z = 0, self.elevation_rotate and self.elevation or 0, self.angle
      if self.follow_target_facing then
        z = self.target:get_facing()
        y = 0
      end
      if self.off_rotate then
        x = x + self.off_rotate[1]
        y = y + self.off_rotate[2]
        z = z + self.off_rotate[3]
      end
      self.mover:set_rotate_world(x, y, z)
    end
  end,
  create = function(self)
    if not self.start then
      self.start = self.mover or self.source
    end
    return self
  end
}
setmetatable(mover.circle.__index, mover)

function game.mover.circle(data)
  setmetatable(data, mover.circle)
  return data:launch()
end
