require("game.core.war3")
require("game.core.point")
game._total_event_count = 0
require("game.core.rect")
require 'game.core.trigger'
local move = require("game.core.move")
    require('game.core.event')
    require 'game.core.timer'

game.rect.init()
move.init()

CameraSetSmoothingFactor(100.00)--镜头平滑参数
-- japi.DzEnableWideScreen(true)--宽屏模式
--移速突破上限例子
table.insert(WorkAfterRequire, function()
  
    game.loop_path("script\\game\\core\\init.lua:22")(game.config["物理帧速率"] * 1000, function()
      move.update()
    end)
  end)
  -- require 'game.core.PrecomputedHeightMap'
