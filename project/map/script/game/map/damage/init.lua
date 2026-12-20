
require("game.map.damage.jump")
local damage = require("game.map.damage.base")

function game.damage.register_unit_function()
  table.insert(WorkAfterRequire, require("game.map.damage.unit"))
end

function game.damage.register_skill_function()
  table.insert(WorkAfterRequire, function()
    require("game.map.damage.skill")
  end)
end

return damage
