
local mt = game.buff["吸引"]
mt.angle = 0
mt.high = 0
mt.accel = 0

function mt:on_add()
  local source, target = self.source, self.target
  local buff = self
  local time, speed, distance = self.time, self.speed, self.distance
  if time == 0 then
    time = distance / speed
  elseif not speed then
    speed = distance / time
  else
    distance = distance or speed * time
  end
  self.mover = game.mover.line({
    source = source,
    start = target,
    mover = target,
    angle = self.angle,
    distance = distance,
    speed = speed,
    height = self.high,
    accel = self.accel,
    keep = true,
    skill = self.skill,
    block = true,
    do_reset_high = true
  })
  if not self.mover then
    self.target:wait_path("script\\data\\buff\\base\\吸引.lua:36")(0, function()
      self:remove()
    end)
    return
  end
  
  function self.mover:on_remove()
    if buff.event_remove then
      buff:event_remove()
    end
    buff:remove()
  end
end

function mt:on_remove()
  if self.mover then
    self.mover:remove()
  end
end
