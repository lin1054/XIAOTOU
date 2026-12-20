
local mt = game.buff["施法"]

function mt:on_add()
  self.target:add_restriction("硬直")
end

function mt:on_remove()
  self.target:remove_restriction("硬直")
end

mt.on_cover = game.BUFF.TIME_COVER
