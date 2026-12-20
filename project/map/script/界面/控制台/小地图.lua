
local console = require("界面.console")
japi.FrameClearAllPoints(japi.FrameGetUnitMessage())
SetAllyColorFilterState(2)
-- jass.FogEnable(false)
-- jass.FogMaskEnable(false)
for i = 0, 4 do
  japi.FrameClearAllPoints(japi.FrameGetMinimapButton(i))
end
function TrunXY(w, h)
  w = ((w / 1920) * 800) / 1000
  h = (h / 1080 * 600) / 1000
  return w, h
end
local map = japi.FrameGetMinimap()
game.map = {}
function game.map:hide_map()
  japi.FrameShow(map, false)
  UI["小地图"]:hide()
end
function game.map:show_map()
  japi.FrameShow(map, true)
  UI["小地图"]:show()
end
-- 对齐 UI-CZT.tga 左下角小地图边框的内侧区域（1920×1080 坐标）。
local x1 = 272
local y1 = 858
local w1, h1 = 200, 200
UI["小地图"] = class.panel:builder({
  parent = UI["游戏界面"]["下控制台"],
  level = 1,
  normal_image = "war3mapMap.blp",
  x = x1,
  y = y1,
  w = w1,
  is_show = false,
  h = h1,
  change_image = function(self)
    self:set_normal_image("war3mapMap.blp")
  end
})
function game.map:set_map_position(x,y,w,h)
  local minimap_panel = UI["小地图"]
  minimap_panel:set_position(x, y)
  minimap_panel:set_control_size(w, h)
  japi.FrameClearAllPoints(map)
  japi.DzFrameSetParent(map, minimap_panel._id)
  local width, height = converScreenSize(w, h)
  japi.FrameSetSize(map, width, height)
  japi.FrameSetPoint(map, 0, minimap_panel._id, 0, 0, 0)
  japi.FrameSetPoint(map, 8, minimap_panel._id, 8, 0, 0)
  japi.FrameShow(map, true)
end

  game.map:set_map_position(x1,y1,w1,h1)


class.button.register_to_map(UI["小地图"])
if game.hotfix_loading then
  UI["小地图"]:change_image(1)
end
game.map:hide_map()

local loc = Location(30532.6, 23037.6)
game.player.each_do(function (wj)
  wj.fogmod = CreateFogModifierRadiusLocBJ( true, wj.handle, FOG_OF_WAR_VISIBLE, loc, 1000)
end)
RemoveLocation(loc)
game.map:hide_map()
if game.hotfix_loading then
  game.map:show_map()
end
