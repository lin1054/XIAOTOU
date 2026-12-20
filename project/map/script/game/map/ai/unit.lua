
local mt = game.unit.__index

function mt:get_controller()
  if self.ai_master then
    return self.ai_master:get_controller()
  else
    return self.owner
  end
end
