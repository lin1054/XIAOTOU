

require 'game.map.player'

require 'game.map.effect'

-- require 'game.map.sound'


require 'game.map.item'

require 'game.map.damage'

require 'game.map.buff'
require 'game.map.unit'
require 'game.map.ai'
require 'game.map.skill'
require 'game.map.store'
require 'game.map.region'
require("game.map.selector")
require("game.map.player.hero_init")
require("game.map.texttag")
require("game.map.movie")
local mover = require("game.map.mover")
table.insert(WorkAfterRequire, function()
    game.loop_path("script\\game\\map\\init.lua:32")(10, function()
      mover.move(true)
    end)
    game.loop_path("script\\game\\map\\init.lua:35")(game.config["物理帧速率"] * 1000, function()
      mover.move()
    end)
    game.loop_path("script\\game\\map\\init.lua:47")(game.config["物理帧速率"] * 1000, function()
      mover.hit()
    end)
  end)
