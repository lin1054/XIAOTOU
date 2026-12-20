
local mt = game.buff["禁行"]

function mt:on_add()
  self.target:add_restriction("定身")
end

function mt:on_remove()
  self.target:remove_restriction("定身")
end

mt.on_cover = game.BUFF.TIME_COVER
