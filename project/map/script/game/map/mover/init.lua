
local mover = require("game.map.mover.base")
mover.init()
require("game.map.mover.line")
require("game.map.mover.target")
require("game.map.mover.circle")
require("game.map.mover.follow")
require("game.map.mover.mix")
return mover
