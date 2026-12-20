
local tween = util.tween
local client = require("ui.client.util")
return {
  ["背景板"] = {
    x = (1920 - 1312 / ui.scalew) / 2,
    y = 140,
    w = 1310,
    h = 800,
    normal_image = "UI\\成就面板\\去上下装饰.tga",
    drop_title = {
      type = "button",
      h = 40.0,
      is_drag = true,
      message_stop = true,
      on_button_update_drag = function(self, icon_button, x, y)
        icon_button:set_control_size(1, 1)
        self.parent:set_position(x, y)
        return false
      end
    }
  },
  ["关闭按钮"] = {
    type = "button",
    px = 0.975,
    y = -20,
    w = 65,
    h = 65,
    normal_image = "UI\\存档图鉴\\x.tga",
    hover_image = "UI\\存档图鉴\\x亮.tga",
    active_image = "UI\\存档图鉴\\x.tga",
    keys = {"ESC"},
    on_button_key_down = function(self, key)
      if key == "ESC" then
        self:event_notify("on_button_clicked")
      end
    end
  },
  ["左侧Tab按钮"] = {
    type = "button",
    x = 11,
    w = 158,
    h = 49,
    show_redpoint = true,
    normal_image = "UI\\存档图鉴\\按键暗2.tga",
    hover_image = "UI\\存档图鉴\\按键悬浮2.tga",
    normal_image_on_active = "",
    normal_image_on_inactive = "UI\\存档图鉴\\按键暗2.tga",
    bgimg = {
      type = "panel",
      _view_port_flag = true,
      level = 1,
      y = -1,
      h = 52,
      x = -3,
      w = 166,
      img = {
        type = "texture",
        x = -166 - 12,
        normal_image = "UI\\存档图鉴\\按键亮3.tga",
        level = 1
      }
    },
    ani_state = "out",
    on_button_active = function(self)
      if self.ani_state:find("in") then
        return
      end
      if self.ani_timer then
        self.ani_timer:remove()
      end
      self.ani_state = "in"
      self:set_normal_image(self.normal_image_on_active)
      local cc = self.text.color
      local tc = self.text.color_on_active
      local h, s, v = RGBtoHSV(cc.r, cc.g, cc.b)
      local th, ts, tv = RGBtoHSV(tc.r, tc.g, tc.b)
      local vc = {
        color_h = h,
        color_s = s,
        color_v = v,
        x = self.bgimg.img.x
      }
      local vt = {
        color_h = th,
        color_s = ts,
        color_v = tv,
        x = 0
      }
      local vTween = tween.new(360, vc, vt, tween.easing.outCubic)
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\成就.lua:87")(16, function(timer)
        if not self._id then
          self.ani_timer:remove()
          self.ani_timer = nil
          return
        end
        local flag = vTween:update(timer.interval)
        local r, g, b = RGBfromHSV(vc.color_h, vc.color_s, vc.color_v)
        self.text:set_color(r, g, b, 255)
        self.bgimg.img:set_position(vc.x, self.bgimg.img.y)
        if flag then
          self.ani_timer:remove()
          self.ani_timer = nil
        end
      end)
    end,
    on_button_inactive = function(self)
      if self.ani_state:find("out") then
        return
      end
      if self.ani_timer then
        self.ani_timer:remove()
      end
      self.ani_state = "out"
      self:set_normal_image(self.normal_image_on_inactive)
      local cc = self.text.color
      local tc = self.text.color_on_inactive
      local h, s, v = RGBtoHSV(cc.r, cc.g, cc.b)
      local th, ts, tv = RGBtoHSV(tc.r, tc.g, tc.b)
      local vc = {
        color_h = h,
        color_s = s,
        color_v = v,
        x = self.bgimg.img.x
      }
      local vt = {
        color_h = th,
        color_s = ts,
        color_v = tv,
        x = -self.bgimg.img.w
      }
      local vTween = tween.new(200, vc, vt, tween.easing.inCubic)
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\成就.lua:125")(16, function(timer)
        if not self._id then
          self.ani_timer:remove()
          self.ani_timer = nil
          return
        end
        local flag = vTween:update(timer.interval)
        local r, g, b = RGBfromHSV(vc.color_h, vc.color_s, vc.color_v)
        self.text:set_color(r, g, b, 255)
        self.bgimg.img:set_position(vc.x, self.bgimg.img.y)
        if flag then
          self.ani_timer:remove()
          self.ani_timer = nil
        end
      end)
    end
  },
  ["左侧Tab按钮内文本"] = {
    type = "text",
    text = "",
    font_size = 16,
    title_font = true,
    shadow = true,
    align = "center",
    level = 2,
    color = color(119, 155, 160, 255),
    color_on_inactive = {
      r = 119,
      g = 155,
      b = 160
    },
    color_on_active = {
      r = 222,
      g = 222,
      b = 222
    }
  },
  ["列表条目"] = {
    ignore_scroll_on_hide = true,
    type = "button",
    normal_image = "UI\\成就面板\\暗底.tga",
    hover_image = "UI\\成就面板\\亮底.tga",
    active_image = "UI\\成就面板\\暗底.tga",
    w = 1072,
    h = 92,
    x = 20,
    icon_bg = {
      type = "texture",
      x = 14.0,
      y = 14.0,
      w = 64,
      h = 64,
      normal_image = "UI\\成就面板\\道具框.tga",
      level = 2
    },
    icon = {
      type = "texture",
      x = 14.0,
      y = 14.0,
      w = 64,
      h = 64,
      normal_image = "UI\\成就面板\\道具底.tga",
      level = 1
    },
    title = {
      type = "text",
      text = "百战成神",
      color = color(224, 199, 138, 255),
      font_size = 13,
      align = "left",
      x = 105,
      y = 12,
      w = 600,
      h = 25,
      level = 3
    },
    tip = {
      type = "text",
      text = "击败****达到1000000次|n奖励:500游戏经验",
      color = color(224, 199, 138, 255),
      font_size = 10,
      align = "left",
      x = 105,
      y = 28,
      w = 955,
      h = 50,
      level = 3
    },
    bar_bg = {
      type = "texture",
      normal_image = "UI\\成就面板\\经验底.tga",
      y = 72,
      x = 106,
      w = 955,
      h = 12,
      level = 1
    },
    bar = {
      y = 72,
      x = 106,
      w = 955,
      h = 12,
      type = "texture",
      level = 2,
      normal_image = "UI\\成就面板\\经验条.tga"
    },
    bar_text = {
      y = 72,
      x = 106,
      w = 955,
      h = 12,
      type = "text",
      text = "500000 / 1000000",
      color = 4292598747,
      font_size = 9,
      align = "center",
      level = 3
    },
    cur_progress = 0,
    complete_mark = false,
    clone_data = function(self, data)
      if not data then
        self.mirror_data = nil
        self:set_position(self.x, 0)
        self:hide()
        return
      end
      self:set_position(self.x, data.y)
      self.icon:set_normal_image(data.icon.normal_image)
      self.title:set_text(data.title.text)
      self.tip:set_text(data.tip.text)
      self.achievement_data = data.achievement_data
      self.icon_id = data.icon_id
      self.cur_progress = data.cur_progress
      self.bar_text:set_text(data.bar_text.text)
      self.complete_mark = data.complete_mark
      if 0 >= self.cur_progress then
        self.bar:hide()
      else
        self.bar:show()
        self.bar:set_width(math.range(self.cur_progress * self.bar_bg.w, 1, self.bar_bg.w))
      end
      self.mirror_data = data
      self:set_progress()
      self:show()
    end,
    set_progress = function(self)
      if not self.achievement_data then
        return
      end
      local v, maxv, text = self.achievement_data:get_progress(game.player.self, false)
      maxv = math.max(maxv, 1)
      if not self.scroll_data then
        self.bar_text:set_text(text or string.format("%.0f / %.0f", v, maxv))
      else
        self.bar_text.text = text or string.format("%.0f / %.0f", v, maxv)
      end
      self.cur_progress = v / maxv
      if not self.scroll_data then
        if self.cur_progress <= 0 then
          self.bar:hide()
        else
          self.bar:show()
          self.bar:set_width(math.range(self.cur_progress * self.bar_bg.w, 1, self.bar_bg.w))
        end
      end
      if game.player.self:get_data("完成的成就") and game.player.self:get_data("完成的成就")[self.achievement_data] and not self.complete_mark then
        self.complete_mark = true
        if not self.scroll_data then
          self.title:set_text("|cffc9ff71[已完成]|r" .. self.title.text)
        else
          self.title.text = "|cffc9ff71[已完成]|r" .. self.title.text
        end
        if self.achievement_data.filter == "隐藏彩蛋" then
          if not self.scroll_data then
            self.tip:set_text(self.achievement_data.tip)
          else
            self.tip.text = self.achievement_data.tip
          end
        end
      end
      if self.achievement_data.filter == "隐藏彩蛋" and not self.complete_mark then
        if not self.scroll_data then
          self.tip:set_text(" ?  ?  ?")
        else
          self.tip.text = " ?  ?  ?"
        end
      end
    end,
    on_button_clicked = function(self)
      if ui.is_holding("K") then
        client.send_message({
          type = "成就存档",
          func_name = "force_success",
          params = {
            self.icon_id
          }
        })
        return
      end
      if self.achievement_data.async_event then
        self.achievement_data:async_event(game.player.self)
      elseif self.achievement_data.sync_event then
        client.send_message({
          type = "成就存档",
          func_name = "sync_event",
          params = {
            self.icon_id
          }
        })
      end
    end
  },
  line1 = {
    level = 3,
    type = "texture",
    x = 182,
    y = 20,
    w = 1123,
    h = 10,
    normal_image = "UI\\image\\过渡黑_上.tga"
  },
  line2 = {
    level = 3,
    type = "texture",
    x = 182,
    y = 786,
    w = 1123,
    h = 10,
    normal_image = "UI\\image\\过渡黑_下.tga"
  },
  ["列表面板"] = {
    type = "panel",
    x = 182,
    y = 21,
    w = 1123,
    h = 775,
    is_scroll = true,
    not_scroll_button = true,
    scroll_ani = true,
    _view_port_flag = true,
    scroll_interval_y = 400,
    get_child_max_y = function(self)
      if #self.scroll_data_showing == 0 then
        return 15
      end
      return self.scroll_data_showing[#self.scroll_data_showing].y + self.scroll_data_showing[#self.scroll_data_showing].h + 75
    end,
    set_scroll_y = function(self, y, not_ani)
      if y == 0 and self.scroll_ani_timer then
        self.scroll_ani_timer:remove()
      end
      local max_y = self:get_child_max_y()
      if y == 0 then
      elseif max_y < y + self.h then
        y = max_y - self.h
      elseif y < 0 then
        y = 0
      end
      if self.scroll_ani and not not_ani and math.abs(self.scroll_y - y) > 1 then
        if self.scroll_ani_timer then
          self.scroll_ani_timer:remove()
        end
        self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\成就.lua:388")(16, function()
          if not self._id then
            self.scroll_ani_timer:remove()
            self.scroll_ani_timer = nil
            return
          end
          if math.abs(self.scroll_y - y) > 1 then
            self:set_scroll_y((y - self.scroll_y) * 0.15 + self.scroll_y, true)
          else
            self.scroll_ani_timer:remove()
            self.scroll_ani_timer = nil
          end
        end)
        return
      end
      self.scroll_y = y
      local showing_data = {}
      for i = 1, class.chengjiu.label_count do
        local control = self["icon" .. i]
        if control.y + control.h >= self.scroll_y and control.y <= self.scroll_y + self.h then
          if control.mirror_data then
            showing_data[control.mirror_data] = true
            control:show()
            control.parent_max_y = max_y
            control:set_position(control.x, control.y)
          else
            control:hide()
          end
        elseif control.mirror_data then
          control:clone_data(nil)
        end
      end
      for index, data in ipairs(self.scroll_data_showing) do
        if not showing_data[data] and data.y + data.h >= self.scroll_y and data.y <= self.scroll_y + self.h then
          showing_data[data] = true
          for i = 1, class.chengjiu.label_count do
            local control = self["icon" .. i]
            if not control.is_show then
              control.parent_max_y = max_y
              control:clone_data(data)
              break
            end
          end
        end
      end
      for key, control in pairs(self.children) do
        if not control.is_scroll_button and not control.is_scroll_static then
          control.parent_max_y = max_y
          control:set_position(control.x, control.y)
        end
      end
      local value = y / (max_y - self.h)
      local button = self.scroll_button
      if button then
        button:set_position(button.x, value * (button.end_y - button.start_y) + button.start_y - button.h / 2)
      end
    end,
    scroll_bg = {
      type = "button",
      x = 1105,
      y = 0,
      w = 8,
      h = 775,
      normal_image = "UI\\存档图鉴\\滚轮槽.tga",
      level = 1,
      is_scroll_static = true,
      message_stop = true,
      is_scroll_button = true,
      tag = "bg",
      on_button_clicked = function(self)
        self.parent.btn_scroll:on_button_update_drag()
      end
    },
    btn_scroll = {
      type = "button",
      x = 1095,
      y = 0,
      w = 28,
      h = 57,
      normal_image = "UI\\存档图鉴\\滚轮.tga",
      hover_image = "UI\\存档图鉴\\滚轮亮.tga",
      start_y = 35,
      end_y = 740,
      level = 2,
      is_scroll_static = true,
      message_stop = true,
      is_scroll_button = true,
      is_drag = true,
      _feedback_clock = -1,
      on_button_update_drag = function(self, icon_button, x, y)
        if os.clock() - self._feedback_clock < 0.03 then
          return false
        end
        self._feedback_clock = os.clock()
        if icon_button then
          icon_button:set_control_size(1, 1)
        end
        local x, y = ui.get_mouse_pos()
        local ox, oy = self.parent:get_real_position()
        y = y - oy
        y = math.range(y, self.start_y, self.end_y)
        local progress = (y - self.start_y) / (self.end_y - self.start_y)
        self.parent:set_scroll_y(progress * (self.parent:get_child_max_y() - self.parent.h))
        return false
      end
    }
  },
  ["敬请期待"] = {
    type = "texture",
    w = 1108,
    h = 139,
    normal_image = "UI\\存档图鉴\\敬请期待.tga"
  }
}
