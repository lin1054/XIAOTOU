
require("game.map.effect.pool")

require("game.map.effect.base")
local effect = require("game.map.effect.effect_ex")
local meffect = require("game.map.effect.multi_effect")
function game.effect_class.register_unit_function()
  require("game.map.effect.unit")
  require("game.map.effect.weapon")
end

--每0.03秒更新所有的闪电效果
local lightning = require("game.map.effect.lightning")
table.insert(WorkAfterRequire, lightning.init)
table.insert(WorkAfterRequire, function()
  game.loop_path("script\\game\\map\\effect\\init.lua:16")(game.config["物理帧速率"] * 1000, function()
    lightning.update()
  end)
end)
return effect
