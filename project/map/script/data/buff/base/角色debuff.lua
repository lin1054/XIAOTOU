
local mt = game.buff["角色debuff"]

function mt:on_add()
  
end

function mt:on_remove()
  self.trg:remove()
end
