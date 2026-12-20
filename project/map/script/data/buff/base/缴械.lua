
local mt = game.buff["缴械"]

function mt:on_add()
  self.target:add_restriction("缴械")
end

function mt:on_remove()
  self.target:remove_restriction("缴械")
end

mt.on_cover = game.BUFF.TIME_COVER
