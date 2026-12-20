
local mt = game.buff["定身"]
mt.title = "定身"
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
  self.target:add_restriction("禁锢")
  self.target:add_restriction("定身")
  self.target:add_restriction("缴械")
  if self.model then
    self.eff = self.target:add_effect(self.ref, self.model)
  end
end

function mt:on_remove()
  if self.eff then
    self.eff:remove()
  end
  self.target:remove_restriction("禁锢")
  self.target:remove_restriction("定身")
  self.target:remove_restriction("缴械")
end

mt.on_cover = game.BUFF.TIME_COVER
