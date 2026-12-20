
local mt = game.buff["石化"]
mt.title = "石化"
mt.types = {}
local eb = game.data.buff
function mt:on_add()
  local bd = eb[self.title]
  if bd then
    self.art = bd.art
    self.tip = bd.tip
    self.types = bd.types
    self.tag_name = bd.tag_name
    self.effect_data = self.eff_data or bd.effect_data
    --自定义打击特效
  end
  self.target:add_restriction("晕眩")
  self.target:cast_stop()
  self.target:add_restriction("硬直")
  game.wait_path("script\\data\\buff\\base\\石化.lua:10")(0, function()
    self.target:set_animation_speed(0)
  end)
  self.target:set_facing(self.target:get_facing())
  self.r = self.target.red * 0.5
  self.g = self.target.green * 0.5
  self.b = self.target.blue * 0.5
  self.target:setColor(self.r, self.g, self.b)
end

function mt:on_remove(new)
  self.target:remove_restriction("晕眩")
  self.target:set_animation_speed(1)
  self.target:remove_restriction("硬直")
  self.target:event_notify("单位-时停结束", self)
  self.target:setColor(self.r * 2, self.g * 2, self.b * 2)
end

mt.on_cover = game.BUFF.TIME_COVER
