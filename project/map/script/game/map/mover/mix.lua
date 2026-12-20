
local mover = game.mover_class
local getDistance = function(x1, y1, z1, x2, y2, z2)
  return math.sqrt((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2) + (z1 - z2) * (z1 - z2))
end
local getwaydistance = function(t)
  local dis = {}
  for i = 0, #t - 1 do
    table.insert(dis, getDistance(t[i][1], t[i][2], t[i][3], t[i + 1][1], t[i + 1][2], t[i + 1][3]))
  end
  return dis
end
local bezier3funcX = function(uu, controlP)
  local t = 1 - uu
  local part0 = controlP[1][1] * uu ^ 3
  local part1 = 3 * controlP[2][1] * uu * uu * t
  local part2 = 3 * controlP[3][1] * uu * t * t
  local part3 = controlP[4][1] * t ^ 3
  return part0 + part1 + part2 + part3
end
local bezier3funcY = function(uu, controlP)
  local t = 1 - uu
  local part0 = controlP[1][2] * uu ^ 3
  local part1 = 3 * controlP[2][2] * uu * uu * t
  local part2 = 3 * controlP[3][2] * uu * t * t
  local part3 = controlP[4][2] * t ^ 3
  return part0 + part1 + part2 + part3
end
local bezier3funcZ = function(uu, controlP)
  local t = 1 - uu
  local part0 = controlP[1][3] * uu ^ 3
  local part1 = 3 * controlP[2][3] * uu * uu * t
  local part2 = 3 * controlP[3][3] * uu * t * t
  local part3 = controlP[4][3] * t ^ 3
  return part0 + part1 + part2 + part3
end
local getCurveWay = function(pos)
  local poscount = #pos + 1
  if poscount < 3 then
    log.error("生成一条曲线需要至少3个点")
  end
  local way_x, way_y, way_z = {}, {}, {}
  local scale = 1
  local midp_x = {}
  local midp_y = {}
  local midp_z = {}
  for i = 0, poscount - 1 do
    local nexti = (i + 1) % poscount
    midp_x[i] = (pos[i][1] + pos[nexti][1]) / 2
    midp_y[i] = (pos[i][2] + pos[nexti][2]) / 2
    midp_z[i] = (pos[i][3] + pos[nexti][3]) / 2
  end
  local extrapoints = {
    {},
    {},
    {}
  }
  for i = 0, poscount - 1 do
    local nexti = (i + 1) % poscount
    if nexti == 0 then
      nexti = poscount - 1
    end
    local backi = (i + poscount - 1) % poscount
    if backi == poscount - 1 then
      backi = 0
    end
    local midinmidx = (midp_x[i] + midp_x[backi]) / 2
    local midinmidy = (midp_y[i] + midp_y[backi]) / 2
    local midinmidz = (midp_z[i] + midp_z[backi]) / 2
    local offsetx = pos[i][1] - midinmidx
    local offsety = pos[i][2] - midinmidy
    local offsetz = pos[i][3] - midinmidz
    local extraindex = 2 * i
    extrapoints[1][extraindex] = midp_x[backi] + offsetx
    extrapoints[2][extraindex] = midp_y[backi] + offsety
    extrapoints[3][extraindex] = midp_z[backi] + offsetz
    local addx = (extrapoints[1][extraindex] - pos[i][1]) * scale
    local addy = (extrapoints[2][extraindex] - pos[i][2]) * scale
    local addz = (extrapoints[3][extraindex] - pos[i][3]) * scale
    extrapoints[1][extraindex] = pos[i][1] + addx
    extrapoints[2][extraindex] = pos[i][2] + addy
    extrapoints[3][extraindex] = pos[i][3] + addz
    local extranexti = (extraindex + 1) % (2 * poscount)
    extrapoints[1][extranexti] = midp_x[i] + offsetx
    extrapoints[2][extranexti] = midp_y[i] + offsety
    extrapoints[3][extranexti] = midp_z[i] + offsetz
    addx = (extrapoints[1][extranexti] - pos[i][1]) * scale
    addy = (extrapoints[2][extranexti] - pos[i][2]) * scale
    addz = (extrapoints[3][extranexti] - pos[i][3]) * scale
    extrapoints[1][extranexti] = pos[i][1] + addx
    extrapoints[2][extranexti] = pos[i][2] + addy
    extrapoints[3][extranexti] = pos[i][3] + addz
  end
  local controlPoints = {}
  local dis = getwaydistance(pos)
  local i = 0
  local u, flag, lx, ly, lz
  local dltu = 1 / (dis[i + 1] / 3) * 5
  return function(maxd)
    while i <= poscount - 2 do
      if not flag then
        u = 1
        controlPoints[1] = {
          pos[i][1],
          pos[i][2],
          pos[i][3]
        }
        local extraindex = 2 * i
        controlPoints[2] = {
          extrapoints[1][extraindex + 1],
          extrapoints[2][extraindex + 1],
          extrapoints[3][extraindex + 1]
        }
        local extranexti = (extraindex + 2) % (2 * poscount)
        controlPoints[3] = {
          extrapoints[1][extranexti],
          extrapoints[2][extranexti],
          extrapoints[3][extranexti]
        }
        local nexti = (i + 1) % poscount
        controlPoints[4] = {
          pos[nexti][1],
          pos[nexti][2],
          pos[nexti][3]
        }
        if i == poscount - 2 then
          controlPoints[3] = controlPoints[4]
        end
      end
      flag = true
      while 0 < u do
        local px = bezier3funcX(u, controlPoints)
        local py = bezier3funcY(u, controlPoints)
        local pz = bezier3funcZ(u, controlPoints)
        if lx then
          while getDistance(lx, ly, lz, px, py, pz) > maxd * 1.1 do
            u = u + 0.2 * dltu
            if 1 < u then
              u = 1
              px = bezier3funcX(1, controlPoints)
              py = bezier3funcY(1, controlPoints)
              pz = bezier3funcZ(1, controlPoints)
              break
            else
              dltu = dltu * 0.8
              px = bezier3funcX(u, controlPoints)
              py = bezier3funcY(u, controlPoints)
              pz = bezier3funcZ(u, controlPoints)
            end
          end
          while getDistance(lx, ly, lz, px, py, pz) < maxd * 0.9 do
            u = u - 0.2 * dltu
            if u < 0 then
              u = 0
              px = bezier3funcX(0, controlPoints)
              py = bezier3funcY(0, controlPoints)
              pz = bezier3funcZ(0, controlPoints)
              break
            else
              dltu = dltu * 1.2
              px = bezier3funcX(u, controlPoints)
              py = bezier3funcY(u, controlPoints)
              pz = bezier3funcZ(u, controlPoints)
            end
          end
        end
        u = u - dltu
        lx, ly, lz = px, py, pz
        return px, py, pz, u
      end
      flag = false
      i = i + 1
    end
  end
end
mover.mix = {}
setmetatable(mover.mix, mover.mix)
mover.mix.MODE_TARGET = 1
mover.mix.MODE_BEZIER = 2
mover.mix.MODE_CIRCLE = 3
mover.mix.__index = {
  mover_type = "mix",
  high_controller = true,
  hit_range = nil,
  turn_speed = 60,
  extra_turn_speed = 0,
  elevation_speed = 30,
  turn_speed_accel = 30,
  off_rotate = nil,
  auto_rotate = true,
  stage_num = 0,
  extra_turn_speed_angle = 0,
  extra_turn_speed_elevation = 0,
  elevation_rotate = true,
  allow_negative = false,
  min_z = false,
  extra_height = 0,
  auto_insert_target_point = true,
  checkHit = function(self)
    if self.next_way and self.next_way._final_move and self.next_way.mode ~= mover.mix.MODE_CIRCLE then
      local speed = self.speed * self.FRAME * self.time_scale
      if self.hit_range and self.next_way and self.next_way.target and self.next_way.target.type == "unit" then
        speed = speed + self.hit_range
      end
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
    end
  end,
  next = function(self)
    if not self.next_way then
      self.next_way = self:get_next_way()
      if self.next_way then
        if self.next_way.reset_missile then
          for key, value in pairs(self.next_way.reset_missile) do
            self[key] = value
          end
        end
        if self.next_way.stage_time then
          local way = self.next_way
          game.wait_path("script\\game\\map\\mover\\mix.lua:258")(self.next_way.stage_time * 1000, function()
            if not self.removed and self.next_way == way then
              self.next_way = nil
            end
          end)
        end
      end
    end
    if not self.next_way then
      mover.on_finish(self)
      return
    end
    local speed = self.speed * self.time_scale * self.FRAME
    local p1x, p1y, p1z = self.stage_point:get()
    if not self.allow_negative then
      p1z = math.max(self.min_z or 0, p1z)
    end
    local way = self.next_way
    if way.mode == 1 then
      if way.target.type == "unit" and not way.target:is_alive() then
        way.target = way.target:get_point()
      end
      local p2x, p2y, p2z = way.target:get_point(way.target.type == "unit"):get()
      p2z = p2z + self.extra_height
      if not way.target_high then
        if way.target.type == "unit" then
          way.target_high = way.target:get_real_size() * game.rnd.mover(0, way.target:get_impactZ(0))
          
          function way.add_high()
            return way.target:get_high(true)
          end
        else
          way.target_high = p2z
        end
      end
      if not way.target_collision then
        if way.target.type == "unit" then
          way.target_collision = way.target:get_collision() / 2
        else
          way.target_collision = 8.0
        end
      end
      p2z = way.target_high + (way.add_high and way.add_high() or 0)
      local target_angle = math.atan(p2y - p1y, p2x - p1x)
      local rotate_y = -math.atan(p2z - p1z, math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y)))
      local dlt_turn_speed = self.turn_speed_accel * self.time_scale * self.FRAME
      self.extra_turn_speed_angle = self.extra_turn_speed_angle + dlt_turn_speed
      self.extra_turn_speed_elevation = self.extra_turn_speed_elevation + dlt_turn_speed
      local turn_speed = self.turn_speed * self.time_scale * self.FRAME + self.extra_turn_speed_angle
      local elevation_speed = self.elevation_speed * self.time_scale * self.FRAME + self.extra_turn_speed_elevation
      local flag = true
      if turn_speed >= math.angle(target_angle, self.angle) then
        self.angle = target_angle
        self.extra_turn_speed_angle = math.max(0, turn_speed - math.angle(target_angle, self.angle) - self.extra_turn_speed_angle)
      else
        flag = false
        if math.angle(target_angle, self.angle + turn_speed) < math.angle(target_angle, self.angle - turn_speed) then
          self.angle = self.angle + turn_speed
        else
          self.angle = self.angle - turn_speed
        end
      end
      if elevation_speed >= math.angle(rotate_y, self.elevation) then
        self.elevation = rotate_y
        self.extra_turn_speed_elevation = math.max(0, elevation_speed - math.angle(rotate_y, self.elevation) - self.extra_turn_speed_angle)
      else
        flag = false
        if math.angle(rotate_y, self.elevation + elevation_speed) < math.angle(rotate_y, self.elevation - elevation_speed) then
          self.elevation = self.elevation + elevation_speed
        else
          self.elevation = self.elevation - elevation_speed
        end
      end
      local dltz = math.max(self.min_z or 0, p2z)
      self.distance = math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y) + (dltz - p1z) * (dltz - p1z))
      if flag and self.distance < speed + way.target_collision then
        self.next_point = game.point(p2x, p2y, p2z)
        self.next_way = nil
        self.distance = 0
      else
        if self.distance < speed * 4 + way.target_collision then
          speed = self.distance / 1.5
        end
        self.next_point = game.point(p1x + speed * math.cos(self.angle) * math.cos(-self.elevation), p1y + speed * math.sin(self.angle) * math.cos(-self.elevation), p1z + speed * math.sin(-self.elevation))
      end
    elseif way.mode == 2 then
      local p2x, p2y, p2z, u = way.bezier_way(speed)
      if not p2x then
        self.next_way = nil
        self.distance = 999999
        return self:next()
      end
      p2z = p2z + self.extra_height
      local distance = math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y))
      self.distance = way[#way] * game.point(p2x, p2y, p2z)
      if self.distance == 0 and u < 0.5 then
        self.next_way = nil
        self.distance = 999999
        return self:next()
      end
      local target_angle = math.atan(p2y - p1y, p2x - p1x)
      local rotate_y = -math.atan(p2z - p1z, distance)
      if not self.angle then
        self.angle = target_angle
      end
      if self.auto_turn_speed and 0.1 < u and u < 0.9 then
        self.turn_speed = math.angle(target_angle, self.angle)
        self.elevation_speed = math.angle(rotate_y, self.elevation)
      end
      self.angle = target_angle
      self.elevation = rotate_y
      self.next_point = game.point(p2x, p2y, p2z)
    elseif way.mode == 3 then
      if not way.init then
        way.circle_angle = way.circle_angle or 0
        way.circle_elevation = way.circle_elevation or 0
        way.circle_angle_speed = way.circle_angle_speed or 360
        way.circle_elevation_speed = way.circle_elevation_speed or 0
        way.dead_zone = way.dead_zone or 30
        way.callback_angle = way.callback_angle or 360
        way.grand_angle = 0
        way.radius = way.radius or 180
        way.extra_height = way.extra_height or self.extra_height
        way.turn_speed_accel = way.turn_speed_accel or self.turn_speed_accel
        way.turn_speed = way.turn_speed or self.turn_speed
        way.elevation_speed = way.elevation_speed or self.elevation_speed
        way.max_distance_to_target = way.max_distance_to_target or 600
        way.init = true
      end
      if way.target.removed then
        self.next_way = nil
        self.distance = 999999
        return self:next()
      end
      local center = way.target:get_point(way.target.type == "unit")
      local cx, cy, cz = center:get()
      way.circle_angle = way.circle_angle + way.circle_angle_speed * self.time_scale * self.FRAME
      way.circle_elevation = way.circle_elevation + way.circle_elevation_speed * self.time_scale * self.FRAME
      if way.circle_angle > 360 then
        way.circle_angle = way.circle_angle - 360
      end
      if way.on_circle then
        way.grand_angle = way.grand_angle + math.abs(way.circle_angle_speed * self.time_scale * self.FRAME)
        if way.grand_angle >= way.callback_angle then
          self.callback_once = self.callback_once or {}
          table.insert(self.callback_once, way.on_circle)
          way.grand_angle = way.grand_angle % way.callback_angle
        end
      end
      if way.circle_elevation > 90 - way.dead_zone then
        way.circle_elevation_speed = -way.circle_elevation_speed
      end
      if way.circle_elevation < way.dead_zone - 90 then
        way.circle_elevation_speed = -way.circle_elevation_speed
      end
      local p2x = cx + way.radius * math.cos(way.circle_angle) * math.cos(-way.circle_elevation)
      local p2y = cy + way.radius * math.sin(way.circle_angle) * math.cos(-way.circle_elevation)
      local p2z = way.extra_height + (way.height and cz + way.height or cz + way.radius * math.sin(-way.circle_elevation))
      if not self.allow_negative and p2z < 0 then
        p2z = -p2z
        way.circle_elevation_speed = -way.circle_elevation_speed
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
      local dlt_turn_speed = way.turn_speed_accel * self.time_scale * self.FRAME
      self.extra_turn_speed_angle = self.extra_turn_speed_angle + dlt_turn_speed
      self.extra_turn_speed_elevation = self.extra_turn_speed_elevation + dlt_turn_speed
      local turn_speed = way.turn_speed * self.time_scale * self.FRAME + self.extra_turn_speed_angle
      local elevation_speed = way.elevation_speed * self.time_scale * self.FRAME + self.extra_turn_speed_elevation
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
      if way.max_distance_to_target < self.distance then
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
    end
    if self.auto_rotate or self.off_rotate then
      local x, y, z = 0, self.elevation, self.angle
      if not self.elevation_rotate then
        y = 0
      end
      if self.off_rotate then
        x = x + self.off_rotate[1]
        y = y + self.off_rotate[2]
        z = z + self.off_rotate[3]
      end
      self.mover:set_rotate_world(x, y, z)
    end
    self.stage_point = self.next_point
  end,
  get_next_way = function(self)
    local way = self.way
    local t, is_final
    self.stage_num = self.stage_num + 1
    if self.on_stage then
      t, is_final = self:on_stage(self.stage_num)
      if t and type(t) == "table" then
        way = t
        if way.mode then
          return way
        end
      end
    end
    if not way or #way == 0 then
      return
    end
    self.extra_turn_speed = 0
    local ret = {
      self.stage_point or nil
    }
   
    for i = 1, #way do
      local obj = table.remove(way, 1)
      if not obj then
        break
      end
      if obj.mode then
        return obj
      elseif obj.type == "unit" then
        if #ret < 2 then
          ret.mode = mover.mix.MODE_TARGET
          ret.target = obj
          local targetZ = obj:get_impactZ(0)
          ret.target_high = targetZ + obj:get_size() * (game.rnd.mover() - 0.5) * targetZ * 0.6
          
          function ret.add_high()
            return ret.target:get_high(true)
          end
          
          local p1x, p1y, p1z = self.stage_point:get()
          p1z = math.ceil(p1z)
          local p2x, p2y, p2z = obj:get_point(true):get()
          p2z = math.ceil(p2z + ret.target_high)
          self.distance = math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y) + (p2z - p1z) * (p2z - p1z))
          break
        else
          table.insert(way, 1, obj)
          if self.auto_insert_target_point then
            table.insert(ret, obj:get_point(true))
          end
        end
      elseif obj.type == "point" then
        table.insert(ret, obj:copy())
      else
        log.error("路径参数混进了奇怪的东西:" .. tostring(obj))
      end
    end
    if 2 < #ret then
      ret.mode = mover.mix.MODE_BEZIER
       print(ret.mode,#way)
      local t = {}
      for i = 1, #ret do
        t[i - 1] = ret[i]
      end
      ret.bezier_way = getCurveWay(t)
      ret.bezier_way()
    elseif 1 < #ret then
      ret.mode = mover.mix.MODE_TARGET
      ret.target = ret[#ret]
      local p1x, p1y, p1z = self.stage_point:get()
      p1z = math.ceil(p1z)
      local p2x, p2y, p2z = ret.target:get_point(ret.target.type == "unit"):get()
      p2z = math.ceil(p2z or ret.target_high)
      self.distance = math.sqrt((p2x - p1x) * (p2x - p1x) + (p2y - p1y) * (p2y - p1y) + (p2z - p1z) * (p2z - p1z))
    elseif not ret.target then
      return
    end
    ret._final_move = is_final or not self.on_stage and #way == 0 and type(self.way) == "table"
    return ret
  end,
  create = function(self)
    if not self.start then
      self.start = self.mover or self.source
    end
    if type(self.way) == "table" then
      local way = {}
      for i = 1, #self.way do
        way[i] = self.way[i]
      end
      self.way = way
    end
    self.stage_point = self.start:get_point()
    if not rawget(self, "turn_speed") then
      self.auto_turn_speed = true
    end
    if not self.min_z then
      self.min_z = math.min(60, self.start[3] / 2)
    end
    return self
  end
}
setmetatable(mover.mix.__index, mover)

function game.mover.mix(data)
  setmetatable(data, mover.mix)
  return data:launch()
end
