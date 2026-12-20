local item_view
local showing = {}
local base_x, base_y = 140, 720
local xoffset = -64
local fresh_location = function()
  if 10 < #showing then
    for i = 11, #showing do
      showing[i]:play_hide_ani()
      showing[i] = nil
    end
  end
  for index, value in ipairs(showing) do
    if value.quene_index ~= index then
      value.quene_index = index
      value:set_position(value.x, base_y - (index - 1) * 42)
    end
  end
end
local moving_timer = ui.loop_path("script\\界面\\预置\\聊天栏.lua:33")(16, fresh_location)
local bg = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1,
  parent_id = UI["底板"]
})
item_view = extends(class.panel)({
  icon_moving = false,
  create = function(text, min, callback)
    text = text:gsub("|n", "\n")
    local texts = string.split(text, "\n")
    local line = #texts
    min = min or 10
    local num = #showing + 1
    local self, x, y
    y = base_y
    x = base_x
    local h = 40
    for i = 2, line do
      if i % 2 == 0 then
        h = h + 42
      end
    end
    self = class.button:builder({
      x = x,
      y = y,
      w = 330,
      h = h,
      __index = item_view,
      quene_index = num,
      parent = bg
    })
    self.showing_ani = true
    self.back_texture = self:add_texture('UI\\new\\black_alpha.tga', 0, 0, 330, h)
    self.text = self:add_text(text, 88 + xoffset, 0, 100, h, 13, "left", true)
    self.high_light = self:add_texture('UI\\new\\black_alpha.tga', 0, 19, 330, 2)
    self.text:set_alpha(0)
    self.high_light:set_alpha(0)
    self.back_texture:set_alpha(0)
    self.ui_type = "msg_view"
    table.insert(showing, 1, self)
    for i = 2, line do
      if i % 2 == 0 then
        table.insert(showing, 1, self)
      end
    end
    self:play_show_ani()
    fresh_location()
    self.life_timer = (japi.DzIsWindowActive() and ui or game).wait_path("script\\界面\\预置\\聊天栏.lua:113")(min * 1000, function()
      self:play_hide_ani()
      self.life_timer = nil
    end)
  end,
  play_show_ani = function(self)
    if self.removed then
      return
    end
    if self.show_ani_timer then
      return
    end
    self.show_ani_timer = (japi.DzIsWindowActive() and ui or game).timer_path("script\\界面\\预置\\聊天栏.lua:123")(16, 20, function(timer)
      if timer.looped < 10 then
        self.text:set_position(88 + xoffset + 4 * (timer.looped + 1), self.text.y)
        self.text:set_alpha(0.1 * (timer.looped + 1))
        self.high_light:set_position(self.high_light.x, self.h / 2 - self.h / 20 * (timer.looped + 1))
        self.high_light:set_control_size(330, self.h / 10 * (timer.looped + 1))
      end
      if timer.looped < 8 then
        self.high_light:set_alpha(0.03 * (timer.looped + 1))
      elseif timer.looped < 16 then
        self.high_light:set_alpha(0.24 - 0.03 * (timer.looped - 8))
      elseif timer.looped == 16 then
        self.high_light:hide()
      end
      if timer.looped > 14 then
        self.back_texture:set_alpha(0.06 * (timer.looped - 14))
      end
    end)
    
    function self.show_ani_timer.on_remove()
      if self.show_ani_timer then
        self.show_ani_timer = nil
      end
    end
  end,
  play_hide_ani = function(self)
    if self.removed then
      return
    end
    if self.hide_ani_timer then
      return
    end
    self.hide_ani_timer = (japi.DzIsWindowActive() and ui or game).timer_path("script\\界面\\预置\\聊天栏.lua:162")(16, 6, function(timer)
      if timer.looped < 6 then
        self.back_texture:set_alpha(0.25 - 0.04 * (timer.looped + 1))
        self.back_texture:set_position(self.high_light.x, self.h / 12 * (timer.looped + 1))
        self.back_texture:set_control_size(330, self.h - self.h / 6 * (timer.looped + 1))
        self.text:set_alpha(0.95 - 0.16 * (timer.looped + 1))
        self.text:set_position(88 + xoffset + 40 - 1.6 * (6 - timer.looped), self.text.y)
      end
    end)
    
    function self.hide_ani_timer.on_remove()
      self.hide_ani_timer = nil
      self:remove()
    end
  end,
  remove = function(self, flag)
    if self.removed then
      return
    end
    self.removed = true
    if self.show_ani_timer then
      self.show_ani_timer:remove()
    end
    if self.hide_ani_timer then
      self.hide_ani_timer:remove()
    end
    if self.life_timer then
      self.life_timer:remove()
      self.life_timer = nil
    end
    self:destroy()
  end
})

function game.player.__index:sendNoticeF(text, ...)
  if not self:is_self() then
    return
  end
  item_view.create(text:format(...))
end

function game.player.sendAllNoticeF(text, ...)
  item_view.create(text:format(...))
end

function game.player.__index:sendNotice(text, min)
  if not self:is_self() then
    return
  end
  item_view.create(text, min)
end

function game.player.sendAllNotice(text, min)
  item_view.create(text, min)
end

do return end
local t
local event = {
  on_key_down = function(code)
    local str = KEY_STR[code]
    if str == "O" and not t then
      t = game.loop_path("script\\界面\\预置\\聊天栏.lua:230")(100, function()
        game.player.sendAllNotice(S("物品数量显示文本", "金币", game.rnd.async(1, 10000000)), game.rnd.async(1, 10))
      end)
    end
  end,
  on_key_up = function(code)
    local str = KEY_STR[code]
    if str == "O" and t then
      t:remove()
      t = nil
    end
  end
}
ui.register_event(event)
