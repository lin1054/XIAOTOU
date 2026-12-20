
local mt = game.buff["炎缚"]
mt.title = "炎缚"
mt.debuff=true
mt.types= {}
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
 
  self.target:add_restriction("定身")
end

function mt:on_remove()
  self.target:remove_restriction("定身")
end

mt.on_cover = game.BUFF.TIME_COVER
