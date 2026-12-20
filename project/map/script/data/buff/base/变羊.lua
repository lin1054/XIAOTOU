
local mt = game.buff["变羊"]
local models_floor = {
  "绵羊",
}
local models_fly = {
  "秃鹰",
  "信天翁",
  "雪鹰"
}

function mt:on_add()
  self.target:cast_stop()
  local unit = self.target
  self._mid = unit:add_model("绵羊", 8)
  self:add_attr("减速", 70)
  unit:add_restriction("缴械")
  unit:add_restriction("禁魔")
end

function mt:on_remove()
  local unit = self.target
  if self._mid then
    unit:remove_model(self._mid)
    self._mid = nil
  end
  unit:remove_restriction("缴械")
  unit:remove_restriction("禁魔")
end

function mt:on_cover()
  return true
end
