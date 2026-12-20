game.ui_hp_bar_parent = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1,
  l1 = {type = "panel", level = 1},
  l2 = {type = "panel", level = 2},
  l3 = {type = "panel", level = 3},
  l4 = {type = "panel", level = 4},
  l0 = {type = "panel", level = 0},
  l5 = {type = "panel", level = 5}
})
game.float_font_parent = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1
})
class.texture:builder({
  normal_image = "UI\\Console\\Human\\HumanUITile-TimeIndicatorFrame.blp",
  x = 815,
  y = 0,
  w = 300,
  h = 115
})
game.ui_base_parent = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1,
  normal_image = ""
})
for i = 1, 10 do
  game.ui_base_parent["l" .. i] = class.panel:builder({
    x = 0,
    y = 0,
    w = 1,
    h = 1,
    parent = game.ui_base_parent,
    normal_image = ""
  })
end
game.ui_base_parent.tooltip = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1,
  parent = game.ui_base_parent
})
local t = class.button:builder({
  x = 0,
  y = 0,
  w = 1920,
  h = 1080,
  normal_image = "core\\黑.blp",
  alpha = 0,
  is_show = false,
  message_stop = true,
  parent = game.ui_base_parent.l6
})
local cur_alpha = 0
local timer

function game.show_screen_mask()
  if timer then
    timer:remove()
  end
  t:show()
  timer = game.loop_path("script\\界面\\预置\\黑色遮罩.lua:77")(16, function()
    cur_alpha = math.min(cur_alpha + 0.02, 0.3)
    t:set_alpha(cur_alpha)
    if 0.3 <= cur_alpha then
      timer:remove()
      timer = nil
    end
  end)
end

function game.hide_screen_mask()
  if timer then
    timer:remove()
  end
  timer = game.loop_path("script\\界面\\预置\\黑色遮罩.lua:90")(16, function()
    cur_alpha = math.max(cur_alpha - 0.02, 0)
    t:set_alpha(cur_alpha)
    if cur_alpha <= 0 then
      timer:remove()
      timer = nil
      t:hide()
    end
  end)
end
