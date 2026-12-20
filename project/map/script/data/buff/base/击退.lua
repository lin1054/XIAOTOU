
local mt = game.buff["击退"]
mt.angle = false
mt.high = 0
mt.accel = 0
mt.title = "击退"
mt.types = {}
local eb = game.data.buff
function mt:on_add()
  local source, target = self.source, self.target
  local buff = self
  local time, speed, distance = self.time, self.speed, self.distance
  if self.target:is_type("免疫牵引") then
    return
  end
  local bd = eb[self.title]
  if bd then
    self.art = bd.art
    self.tip = bd.tip
    self.types = bd.types
    self.tag_name = bd.tag_name
    self.effect_data = self.eff_data or bd.effect_data
    --自定义打击特效
  end
  if time == 0 then
    time = distance / speed
  elseif not speed then
    speed = distance / time
  else
    distance = distance or speed * time
  end
  if 200 <= distance and source ~= target then
    self.target:cast_stop()
  end
  if not self.angle then
    self.angle = source:get_point() / target:get_point()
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
    do_reset_high = true,
    on_block = self.on_block,
    on_move = self.on_move,
    on_finish = self.on_finish,
  })
  if not self.mover then
    self.target:wait_path("script\\data\\buff\\base\\击退.lua:43")(0, function()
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
  if not self.no_stun then
    target:add_restriction("晕眩")
  end
  
end

function mt:on_remove()
  if self.mover then
    if not self.no_stun then
        self.target:remove_restriction("晕眩")
    end

    self.mover:remove()
  end
end
