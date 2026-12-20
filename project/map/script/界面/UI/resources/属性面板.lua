
return {
  ["背景板"] = {
    x = 589.5,
    y = 300,
    w = 741,
    h = 658,
    normal_image = "UI\\panel\\属性\\UI_SelectAwaken_BG.tga",
    title = {
      type = "button",
      normal_image = "UI\\panel\\属性\\属性文字底框.tga",
      px = 0.315,
      py = -0.058,
      w = 295,
      h = 89,
      text = {
        type = "texture",
        normal_image = "UI\\panel\\属性\\UI_Property_Title.tga",
        px = 0.26,
        py = 0.28,
        w = 151,
        h = 60
      },
      message_stop = true,
      is_drag = true,
      is_scroll_static = true,
      level = 1,
      on_button_update_drag = function(self, icon_button, x, y)
        icon_button:set_control_size(1, 1)
        self.parent:set_position(x - self.x, y - self.y)
        return false
      end
    }
  },
  ["关闭按钮"] = {
    type = "button",
    px = 0.91,
    py = -0.01,
    w = 65,
    h = 65,
    normal_image = "UI\\panel\\通用素材\\UI_Button_Close_light.tga",
    hover_image = "UI\\panel\\通用素材\\UI_Button_Close_dark.tga",
    active_image = "UI\\panel\\通用素材\\UI_Button_Close_light.tga",
    keys = {"ESC"},
    on_button_key_down = function(self, key)
      if key == "ESC" then
        self:event_notify("on_button_clicked")
      end
    end
  },
  ["滚动面板"] = {
    type = "panel",
    px = 0.006747638326585695,
    py = 0.08430232558139535,
    w = 731,
    h = 536,
    alpha = 0.5,
    is_scroll = true,
    not_scroll_button = true,
    scroll_interval_y = 200,
    scroll_ani = true,
    scroll_bg = {
      type = "button",
      px = 0.9784075573549258,
      py = -3 / 536,
      w = 16,
      h = 542,
      normal_image = "UI\\panel\\属性\\UI_VScrollBar_BG.tga",
      level = 2,
      is_scroll_static = true,
      message_stop = true,
      is_scroll_button = true,
      tag = "bg",
      on_button_clicked = function(self)
        local x, y = ui.get_mouse_pos()
        local btn = self.parent.btn_scroll
        x, y = x - btn.w / 2, y - btn.h / 2
        local px, py = self.parent:get_real_position()
        y = y - py
        local value = math.min(1, y / (self.parent.h - btn.h / 2))
        local sy = value * (self.parent:get_child_max_y() - btn.h / 2)
        self.parent:set_scroll_y(sy)
      end
    },
    btn_scroll = {
      type = "button",
      px = 0.9824561403508771,
      py = 0.005597014925373134,
      w = 10,
      h = 64,
      normal_image = "UI\\panel\\属性\\UI_VScrollBar_Progress.tga",
      level = 3,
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
        local px, py = self.parent:get_real_position()
        y = y - py
        local value = math.min(1, y / (self.parent.h - self.h / 2))
        local sy = value * (self.parent:get_child_max_y() - self.h / 2)
        self.parent:set_scroll_y(sy)
        return false
      end
    }
  },
  ["分类栏"] = {
    type = "texture",
    x = 0,
    w = 715,
    h = 36,
    normal_image = "UI\\panel\\属性\\UI_Property_Desframe.tga"
  },
  ["分类栏文字"] = {
    type = "text",
    px = 0.06,
    w = 300,
    text = "******aaa啊啊啊",
    font_size_auto = 15,
    align = "left",
    color = 4294567335
  },
  ["属性标签"] = {
    type = "attr_panel_label",
    w = 200,
    h = 30,
    text_name = "属性名",
    text_value = "9999万",
    font_size_auto = 12
  },
  ["属性标签高亮"] = {
    type = "texture",
    px = -0.1,
    py = -0.125,
    w = 240,
    h = 35,
    normal_image = "UI\\panel\\属性\\悬浮指示.tga"
  }
}
