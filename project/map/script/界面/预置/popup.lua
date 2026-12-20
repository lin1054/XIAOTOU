local tween = util.tween
local popup = {
  popup = function(self, text, x, y, font_size)
    if not self._id then
      return
    end
    if not x then
      x, y = ui.get_mouse_pos()
    end
    if not self._popups then
      self._popups = {}
    end
    local pop
    if #self._popups > 0 then
      pop = table.remove(self._popups, 1)
      pop:set_text(text)
      pop:set_font_size(font_size or 11)
    else
      pop = class.text:builder({
        parent = self,
        text = text,
        font_size = font_size or 11,
        shadow = true,
        align = "auto_width",
        w = 100,
        h = 50,
        x = 0,
        y = 0
      })
    end
    pop:hide()
    local w, h = pop:get_width(), pop.h
    pop:set_control_size(w, h)
    pop:set_real_position(x - w / 2, y - h / 2)
    x, y = pop:get_position()
    pop:set_alpha(1)
    pop:show()
    local v = {y = y, a = 1}
    local vTween = tween.new(2000, v, {
      y = y - 60,
      a = 0.3
    }, tween.easing.outQuad)
    pop._ani_timer = ui.loop_path("script\\界面\\预置\\popup.lua:54")(10, function(timer)
      local flag = vTween:update(timer.interval)
      pop:set_position(x, v.y)
      pop:set_alpha(v.a)
      if flag then
        pop._ani_timer:remove()
        pop._ani_timer = nil
        pop:hide()
        table.insert(self._popups, pop)
      end
    end)
  end,
  popup_img = function(self, path, w, h, x, y)
    if not self._id then
      return
    end
    if not x then
      x, y = ui.get_mouse_pos()
    end
    if not self._popups_img then
      self._popups_img = {}
    end
    local pop
    if #self._popups_img > 0 then
      pop = table.remove(self._popups_img, 1)
      pop:set_normal_image(path or "")
      if w and h then
        pop:set_control_size(w, h)
      end
    else
      pop = class.texture:builder({
        parent = self,
        normal_image = path,
        w = w or 100,
        h = h or 50,
        x = 0,
        y = 0
      })
    end
    pop:hide()
    w, h = pop.w, pop.h
    pop:set_real_position(x - w / 2, y - h / 2)
    x, y = pop:get_position()
    pop:set_alpha(1)
    pop:show()
    local v = {y = y, a = 1}
    local vTween = tween.new(2000, v, {
      y = y - 60,
      a = 0.3
    }, tween.easing.outQuad)
    pop._ani_timer = ui.loop_path("script\\界面\\预置\\popup.lua:116")(10, function(timer)
      local flag = vTween:update(timer.interval)
      pop:set_position(x, v.y)
      pop:set_alpha(v.a)
      if flag then
        pop._ani_timer:remove()
        pop._ani_timer = nil
        pop:hide()
        table.insert(self._popups_img, pop)
      end
    end)
  end
}
for name, func in pairs(popup) do
  class.ui_base[name] = func
end

function UI.popup(...)
  game.ui_base_parent.l10:popup(...)
end

function UI.popupF(...)
  UI.popup(string.format(...))
end

function UI.popup_img(...)
  game.ui_base_parent.l10:popup_img(...)
end

function game.player.__index:popup(...)
  if self:is_self() then
    UI.popup(...)
  end
end

function game.player.__index:popup_img(...)
  if self:is_self() then
    UI.popup_img(...)
  end
end

function game.player.__index:popupF(...)
  if self:is_self() then
    UI.popup(string.format(...))
  end
end
