
local mt = game.buff["出场_血爆"]

function mt:on_remove()
  local buff = self
  local unit = self.target
  for _, u in game.selector():in_range(unit, buff.area):is_enemy(unit):ipairs() do
    u:add_buff("击退")({
      source = unit,
      time = 0.5,
      high = 0,
      speed = (buff.area - u:get_point() * unit:get_point()) / 0.5,
      skill = false,
      angle = unit:get_point() / u:get_point()
    })
  end
end

local mt = game.buff["出场_地面虚空"]
local message = require("jass.message")
local tween = util.tween

function mt:on_add()
  local buff = self
  local unit = self.target
  local oh = unit:get_high()
  local z = message.unit_overhead(unit.handle) * unit:get_real_size()
  local d = {
    high = -z
  }
  local tw = tween.new(buff.time * 1000, d, {high = oh}, tween.easing.outCubic)
  buff.tw = tw
  buff.ueff = game.effect_ex({
    model = unit:get_model_file(),
    point = unit:get_point(),
    angle = unit:get_facing(),
    size = unit:get_real_size(),
    high = tw.subject.high,
    immediate_remove = true
  })
  unit:set_high(tw.subject.high)
  unit:setAlpha(0)
end

function mt:on_pulse()
  local buff = self
  local unit = self.target
  local tw = buff.tw
  if tw:update(buff.pulse * 1000) then
    buff:remove()
  else
    unit:set_high(tw.subject.high)
    buff.ueff:set_high(tw.subject.high)
  end
end

function mt:on_remove()
  local buff = self
  local unit = self.target
  local tw = buff.tw
  unit:set_high(tw.target.high)
  unit:setAlpha(100)
  buff.ueff:remove()
end
