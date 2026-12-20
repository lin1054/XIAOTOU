-- 独立英雄头像，不再把原生英雄栏的未知/空贴图画到游戏区域。
local DEFAULT_ART = [[ReplaceableTextures\CommandButtons\BTNAcolyte.blp]]
local function hero() return game.player.self.hero end
local function select_hero(center)
  local u = hero()
  if not u or u.removed or not u:is_alive() then return end
  local p = game.player.self
  p:selectUnit(u)
  if center then p:setCamera(u:get_point()) end
end

-- F1交由游戏原生处理；热更新时清除旧的自定义快捷键入口。
ui.hero_shortcut = nil

-- 宠物快捷头像不再创建；热更新时也隐藏旧实例。
if UI['宠物按钮'] then UI['宠物按钮']:hide() end
UI['英雄按钮'] = class.button:builder({
  parent = game.ui_base_parent.l10,
  x = 20, y = 70, w = 76, h = 76,
  normal_image = [[uicustom\通用按钮6.tga]],
  is_show = false,
  icon = {type = 'texture', x = 4, y = 4, w = 68, h = 68, normal_image = DEFAULT_ART},
  ['复活倒计时'] = {type = 'text', x = 0, y = 12, w = 76, h = 50,
    align = 'center', font_size = 14, shadow = true, text = '', is_show = false},
  name_label = {type = 'text', x = -4, y = 82, w = 100, h = 22,
    align = 'center', font_size = 11, shadow = true, text = ''},
  on_button_clicked = function() select_hero(false) end,
  on_button_double_clicked = function() select_hero(true) end,
})
UI['英雄头像'] = UI['英雄按钮']._id

local announced = false
local function update()
  -- 原生槽位会在英雄创建/复活后重新出现，每次刷新都隐藏其按钮与血蓝条。
  for i = 0, 6 do
    local frame = japi.FrameGetHeroBarButton(i)
    if frame and frame ~= 0 then
      japi.FrameShow(frame, false)
      local hp, mp = japi.FrameGetHeroHPBar(i), japi.FrameGetHeroManaBar(i)
      if hp and hp ~= 0 then japi.FrameShow(hp, false) end
      if mp and mp ~= 0 then japi.FrameShow(mp, false) end
    end
  end
  local u, button = hero(), UI['英雄按钮']
  if not u or u.removed then button:hide(); return end
  local s, art = game.player.self.thief, DEFAULT_ART
  if s then
    if s.support_mode then art = [[ReplaceableTextures\CommandButtons\BTNSheep.blp]]
    else
      local id = s.evolutions and s.evolutions[#s.evolutions]
      local data = id and game.thief and game.thief.config and game.thief.config.heroes[id]
      if data and type(data.art) == 'string' and data.art ~= '' then art = data.art end
    end
  else
    local value = u:get_art()
    if type(value) == 'string' and value ~= '' then art = value end
  end
  if button.current_art ~= art then button.icon:set_normal_image(art); button.current_art = art end
  button.name_label:set_text(u.show_name or '英雄')
  local countdown = button['复活倒计时']
  if s and not u:is_alive() and s.revive_left then
    countdown:set_text('|cffffffff复活|n' .. math.ceil(s.revive_left) .. '秒|r'); countdown:show()
  elseif s then countdown:hide() end
  button:show()
  if not announced then announced = true; game.instance:event_notify('本地英雄头像初始化') end
end
ui.loop_path('界面\\控制台\\英雄按钮.lua')(250, update)
update()

local portrait = japi.FrameGetPortrait()
game.instance:event_path('界面\\控制台\\英雄按钮.lua')('本地玩家-选择')(function()
  if portrait and portrait ~= 0 then japi.FrameSetModelSpeed(portrait, .5) end
end)
return {update = update}
