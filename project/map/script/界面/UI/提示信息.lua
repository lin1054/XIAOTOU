local screenw, screenh = japi.GetWindowWidth(), japi.GetWindowHeight()
screenw = math.range(screenw, screenh * 1.25, screenh * 2)
local scalew = math.min(1920 / screenw, 1029 / screenh)
local scaleh = math.max(1920 / screenw, 1029 / screenh)
if 1.7877777777777777 < screenw / screenh then
  scalew, scaleh = scaleh, scalew
end
if game.data.cfg["UI设置"]["缩放模式"] == 2 and scalew < scaleh or scalew > scaleh then
  scalew = scalew / scaleh
  scaleh = 1
else
  scaleh = scaleh / scalew
  scalew = 1
end
local tween = util.tween
local y_pos = 700
local text = class.panel:builder({
  parent = game.ui_base_parent.l8,
  level = 1,
  text = {
    normal_image = "UI\\Widgets\\EscMenu\\Human\\editbox-background.blp",
    y = 4,
    type = "text",
    text = "",
    fontsize = math.floor(0.5 + 13 / scaleh),
    align = "bottomleft",
    shadow = true
  },
  x = 400,
  y = y_pos,
  is_show = false
})
class.simple_message = extends(class.panel)({
  new = function(str, time)
    time = time or 3
    if class.simple_message.instance then
      if class.simple_message.instance.str == str then
        class.simple_message.instance:set_life_time(time)
        class.simple_message.instance:shake()
        return
      else
        class.simple_message.instance:hide_ani()
      end
    end
    local panel = class.simple_message:builder({
      parent = game.ui_base_parent.l8,
      normal_image = 'UI\\new\\black_alpha.tga',
      str = str,
      text = {
        type = "text",
        text = str,
        fontsize = math.floor(0.5 + 13 / scaleh),
        align = "auto_size",
        shadow = true,
        dont_resize_parent = true
      },
      x = 400,
      y = y_pos
    })
    local w, h = panel.text:get_width(), panel.text:get_height()
    panel:set_control_size(w + 50, h + 12)
    panel.text:set_position(25, 6)
    class.simple_message.instance = panel
    panel:show_ani()
    panel.time = time or 3
    return panel
  end,
  shake = function(self)
    if self.ani_timer then
      return
    end
    local wave = 7
    local duration = 75
    local count = 4
    
    local function do_shake()
      local v = {
        x = self.x
      }
      local t = {
        x = 960.0 - self.w / 2 + (-1) ^ count * wave
      }
      if count == 0 then
        t.x = 960.0 - self.w / 2
      end
      self:set_position(v.x, self.y)
      local vTween = tween.new(duration, v, t, tween.easing.inOutQuad)
      self.ani_timer = ui.loop_path("script\\界面\\预置\\提示信息.lua:85")(16, function(timer)
        local f = vTween:update(timer.interval or 16)
        self:set_position(v.x, self.y)
        if f then
          timer:remove()
          self.ani_timer = nil
          count = count - 1
          if 0 <= count then
            do_shake()
          end
        end
      end)
    end
    
    do_shake()
  end,
  hide_ani = function(self)
    if self.hiding then
      return
    end
    self.hiding = true
    if class.simple_message.instance == self then
      class.simple_message.instance = nil
    end
    if self.ani_timer then
      self.ani_timer:remove()
    end
    local v = {
      x = self.x,
      a = self:get_alpha()
    }
    self:set_position(v.x, self.y)
    self:set_alpha(v.a)
    local vTween = tween.new(300, v, {x = 1920, a = 0}, tween.easing.outQuad)
    self.ani_timer = ui.loop_path("script\\界面\\预置\\提示信息.lua:113")(16, function(timer)
      local f = vTween:update(timer.interval or 16)
      self:set_position(v.x, self.y)
      self:set_alpha(v.a)
      if f then
        timer:remove()
        self.ani_timer = nil
        self:destroy()
      end
    end)
  end,
  show_ani = function(self)
    if self.ani_timer then
      self.ani_timer:remove()
    end
    local v = {x = 0, a = 0}
    self:set_position(v.x, self.y)
    self:set_alpha(v.a)
    local vTween = tween.new(300, v, {
      x = 960.0 - self.w / 2,
      a = 1
    }, tween.easing.outQuad)
    self.ani_timer = ui.loop_path("script\\界面\\预置\\提示信息.lua:132")(16, function(timer)
      local f = vTween:update(timer.interval or 16)
      self:set_position(v.x, self.y)
      self:set_alpha(v.a)
      if f then
        timer:remove()
        self.ani_timer = nil
        self:set_life_time(self.time or 3)
      end
    end)
  end,
  set_life_time = function(self, time)
    if self.life_timer then
      self.life_timer:remove()
    end
    self.life_timer = ui.wait_path("script\\界面\\预置\\提示信息.lua:147")(time * 1000, function()
      self:hide_ani()
    end)
  end
})
local text_timer

function game.UI_show_simple_text(str, time)
  time = math.max(tonumber(time) or 3, 1)
  if text_timer then
    text_timer:remove()
  end
  text.text:set_text(tostring(str))
  text:set_alpha(1)
  text:show()
  local count = math.ceil(time / 0.016)
  text_timer = game.timer_path("script\\界面\\预置\\提示信息.lua:164")(16, count, function(timer)
    if timer.looped > count - 60 then
      text:set_alpha((count - 1 - timer.looped) * 0.016)
    end
  end)
  
  function text_timer.on_remove()
    text:hide()
    text_timer = nil
  end
end

function game.player.__index:show_simple_message(str, min)
  if not self:is_self() then
    return
  end
  class.simple_message.new(str, min)
end
