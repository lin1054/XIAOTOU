
local mt = game.buff["沉默"]

function mt:on_add()
  self.target:cast_stop()
  self.target:add_restriction("禁魔")
end

function mt:on_remove()
  self.target:remove_restriction("禁魔")
end

mt.on_cover = game.BUFF.TIME_COVER
