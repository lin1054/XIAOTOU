
local mt = game.buff["冰冻"]
mt.title = "冰冻"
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
  --self.target:cast_stop()
end

function mt:on_remove(new)
  self.target:remove_restriction("晕眩")
end

mt.on_cover = game.BUFF.TIME_COVER
