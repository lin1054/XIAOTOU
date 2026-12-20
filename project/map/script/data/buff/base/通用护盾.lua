
local mt = game.shield_buff["通用护盾"]

function mt:on_cover(dest)
  self:add_life(dest.life)
  if self:get_remaining() < dest.time then
    self:set_remaining(dest.time)
  end
end
