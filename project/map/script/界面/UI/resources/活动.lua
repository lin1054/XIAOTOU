
local tween = util.tween
local client = require("ui.client.util")
local redpoint_config = game.load_json_file("redpoint")
local ret_data
ret_data = {
  ["背景板"] = {
    x = (1920 - 1312 / ui.scalew) / 2,
    y = 70,
    w = 1310,
    h = 800,
    normal_image = "UI\\存档图鉴\\底板去箭头.tga",
    drop_title = {
      type = "button",
      h = 40.0,
      is_drag = true,
      message_stop = true,
      on_button_update_drag = function(self, icon_button, x, y)
        icon_button:set_control_size(1, 1)
        self.parent:set_position(x - self.x, y - self.y)
        return false
      end
    }
  },
  ["关闭按钮"] = {
    type = "button",
    px = 0.95,
    py = 0,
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
    to_page = "装备图鉴",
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
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\活动.lua:97")(16, function(timer)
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
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\活动.lua:139")(16, function(timer)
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
    text = "装备图鉴",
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
  ["敬请期待"] = {
    type = "texture",
    w = 1108,
    h = 139,
    normal_image = "UI\\存档图鉴\\敬请期待.tga"
  },
  ["问号"] = {
    type = "button",
    w = 32,
    h = 32,
    normal_image = "UI\\存档图鉴\\问号.tga",
    hover_image = "UI\\存档图鉴\\问号亮.tga",
    tip = "",
    on_button_mouse_enter = function(self)
      self:only_tip(self.tip, "top")
    end
  },
  ["筛选按钮"] = {
    type = "button",
    w = 103,
    h = 48,
    normal_image = "",
    hover_image = "UI\\存档图鉴\\分页暗.tga",
    normal_image_on_active = "UI\\存档图鉴\\分页暗.tga",
    normal_image_on_inactive = "",
    on_button_mouse_enter = function(self)
      if self.is_activing then
        return
      end
      if self.text and self.text.hover_color then
        self.text:set_color(self.text.hover_color)
      end
    end,
    on_button_mouse_leave = function(self)
      if self.is_activing then
        return
      end
      if self.text and self.text.normal_color then
        self.text:set_color(self.text.normal_color)
      end
    end
  },
  ["筛选按钮文本"] = {
    type = "text",
    text = "",
    color = 4287725139,
    disabled_color = 4287725139,
    enabled_color = 4294108097,
    normal_color = 4287725139,
    hover_color = 4294108097,
    font_size_auto = 14,
    align = "center",
    px = -0.05,
    py = 0,
    w = 103,
    h = 48
  },
  line1 = {
    level = 3,
    type = "texture",
    x = 184,
    y = 116,
    w = 1119,
    h = 10,
    normal_image = "UI\\image\\过渡黑_上.tga"
  },
  line2 = {
    level = 3,
    type = "texture",
    x = 184,
    y = 754,
    w = 1119,
    h = 10,
    normal_image = "UI\\image\\过渡黑_下.tga"
  },
  ["通用列表"] = {
    type = "panel",
    x = 185,
    y = 117,
    w = 1121,
    h = 646,
    is_scroll = true,
    not_scroll_button = true,
    scroll_interval_y = 450,
    scroll_ani = true,
    _view_port_flag = true,
    _cur_icon_count = 0,
    get_child_max_y = function(self)
      if not self.scroll_data_showing or #self.scroll_data_showing == 0 then
        return ret_data["活动选项按钮"].h
      end
      return self.scroll_data_showing[#self.scroll_data_showing].y + ret_data["活动选项按钮"].h * 1.6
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
        self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\活动.lua:275")(16, function()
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
      for i = 1, self._cur_icon_count do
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
        if not showing_data[data] and data.y + ret_data["活动选项按钮"].h >= self.scroll_y and data.y <= self.scroll_y + self.h then
          showing_data[data] = true
          local control
          for i = 1, self._cur_icon_count do
            control = self["icon" .. i]
            if not control.is_show then
              control.parent_max_y = max_y
              control:clone_data(data)
              break
            else
              control = nil
            end
          end
          if not control then
            local controldata = table.clone(ret_data["活动选项按钮"])
            controldata.parent = self
            control = class[ret_data["活动选项按钮"].type]:builder(controldata)
            self._cur_icon_count = self._cur_icon_count + 1
            self["icon" .. self._cur_icon_count] = control
            control.parent_max_y = max_y
            control:clone_data(data)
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
    high_light_mask = {
      type = "texture",
      w = 90,
      h = 92,
      normal_image = "UI\\存档图鉴\\77-78光1-3.tga",
      level = 1,
      is_show = false
    },
    scroll_bg = {
      type = "button",
      x = 1103,
      y = 0,
      w = 8,
      h = 646,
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
      x = 1093,
      y = 0,
      w = 28,
      h = 57,
      normal_image = "UI\\存档图鉴\\滚轮.tga",
      hover_image = "UI\\存档图鉴\\滚轮亮.tga",
      start_y = 35,
      end_y = 611,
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
  }
}
ret_data["背景板"]["七天登录"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  is_show = false,
  bg1 = {
    type = "texture",
    normal_image = "UI\\活动\\七天签到\\七天签到大页.tga",
    x = 2,
    y = 19,
    w = 1120,
    h = 89,
    level = 0
  },
  bg2 = {
    type = "texture",
    normal_image = "UI\\活动\\七天签到\\蓝色底.tga",
    x = 0,
    y = 189,
    w = 1121,
    h = 210,
    level = 1
  },
  bg3 = {
    type = "texture",
    normal_image = "UI\\活动\\七天签到\\紫色底.tga",
    x = 0,
    y = 506,
    w = 1121,
    h = 210,
    level = 1
  },
  bg4 = {
    level = 2,
    type = "texture",
    normal_image = "UI\\活动\\七天签到\\普通领取.tga",
    x = 0,
    y = 151,
    w = 158,
    h = 45
  },
  bg5 = {
    level = 2,
    type = "texture",
    normal_image = "UI\\活动\\七天签到\\6元会员礼包.tga",
    x = 0,
    y = 466,
    w = 290,
    h = 40
  },
  by_vip_btn = {
    level = 2,
    type = "button",
    normal_image = "UI\\活动\\七天签到\\点击购买.tga",
    hover_image = "UI\\活动\\七天签到\\点击购买亮.tga",
    x = 299,
    y = 462,
    w = 120,
    h = 42,
    on_button_clicked = function(self)
      if self.vip_item_name then
        client.send_message({
          type = "store",
          func_name = "require_buy",
          params = {
            self.vip_item_name
          }
        })
        self:set_cd(2, 2)
      end
    end
  },
  on_button_clicked = function(self, btn)
    if not btn then
      return
    end
    if not btn.action then
      return
    end
    if btn.action == "七日签到领取" and btn.get_require_arg then
      client.send_message({
        type = "七日签到",
        func_name = "get_item",
        params = btn.get_require_arg
      })
    end
  end
}
for i = 1, 7 do
  ret_data["背景板"]["七天登录"]["day" .. i] = {
    level = 2,
    type = "button",
    action = "七日签到领取",
    normal_image = "UI\\活动\\七天签到\\蓝框底.tga",
    x = 18 + 158.2 * (i - 1),
    y = 207,
    w = 137,
    h = 177,
    toptext = {
      type = "text",
      x = 0,
      y = 6,
      w = 137,
      h = 30,
      shadow = true,
      align = "center",
      color = color(255, 240, 88, 255),
      font_size = 13,
      text = "第" .. i .. "天",
      level = 4
    },
    bottomtext = {
      type = "text",
      x = 0,
      y = 135,
      w = 137,
      h = 30,
      shadow = true,
      align = "center",
      color = color(100, 195, 254, 255),
      font_size = 12,
      text = "名称",
      level = 4
    },
    full_mask = {
      type = "texture",
      normal_image = "UI\\活动\\七天签到\\蓝锁.tga",
      is_show = false,
      level = 3
    },
    icon = {
      type = "texture",
      x = 37,
      y = 57,
      w = 64,
      h = 64,
      normal_image = "",
      mask = {
        type = "texture",
        normal_image = "UI\\活动\\通用\\道具框.tga"
      },
      level = 1
    },
    redpoint_texture = {
      type = "texture",
      x = 118,
      y = -7,
      w = 27,
      h = 27,
      normal_image = "UI\\活动\\七天签到\\!.tga",
      is_show = false,
      level = 5
    },
    show_redpoint = true
  }
  ret_data["背景板"]["七天登录"]["vipday" .. i] = {
    level = 2,
    type = "button",
    action = "七日签到领取",
    normal_image = "UI\\活动\\七天签到\\紫框底.tga",
    x = 18 + 158.2 * (i - 1),
    y = 523,
    w = 137,
    h = 177,
    toptext = {
      type = "text",
      x = 0,
      y = 6,
      w = 137,
      h = 30,
      shadow = true,
      align = "center",
      color = color(255, 240, 88, 255),
      font_size = 13,
      text = "第" .. i .. "天",
      level = 4
    },
    bottomtext = {
      type = "text",
      x = 0,
      y = 135,
      w = 137,
      h = 30,
      shadow = true,
      align = "center",
      color = color(255, 119, 247, 255),
      font_size = 12,
      text = "名称",
      level = 4
    },
    full_mask = {
      type = "texture",
      normal_image = "UI\\活动\\七天签到\\紫色锁.tga",
      is_show = false,
      level = 3
    },
    icon = {
      type = "texture",
      x = 37,
      y = 57,
      w = 64,
      h = 64,
      normal_image = "",
      mask = {
        type = "texture",
        normal_image = "UI\\活动\\七天签到\\紫边框.tga"
      },
      level = 1
    },
    redpoint_texture = {
      type = "texture",
      x = 118,
      y = -7,
      w = 27,
      h = 27,
      normal_image = "UI\\活动\\七天签到\\!.tga",
      is_show = false,
      level = 5
    },
    show_redpoint = true
  }
end
ret_data["背景板"]["通行证"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  is_show = false,
  bg1 = {
    type = "texture",
    x = 134,
    y = 360,
    w = 983,
    h = 151,
    normal_image = "UI\\活动\\通行证\\普通道具底板.tga",
    level = 1
  },
  bg2 = {
    type = "texture",
    x = 134,
    y = 545,
    w = 983,
    h = 151,
    normal_image = "UI\\活动\\通行证\\高级道具底板.tga",
    level = 1
  },
  bg3 = {
    type = "texture",
    x = 2,
    y = 116,
    w = 1120,
    h = 215,
    normal_image = "UI\\活动\\通行证\\上信息大底板分区.tga",
    level = 1
  },
  bg5 = {
    type = "texture",
    x = 62,
    y = 296,
    w = 392,
    h = 16,
    normal_image = "UI\\活动\\通行证\\检验条底.tga",
    level = 2
  },
  bg6 = {
    type = "texture",
    x = 81,
    y = 267,
    w = 31,
    h = 22,
    normal_image = "UI\\活动\\通行证\\Lv..tga",
    level = 2
  },
  lvl_text = {
    type = "text",
    x = 115,
    y = 254,
    w = 111,
    h = 36,
    level = 2,
    font_size = 13,
    shadow = true,
    text = "99",
    color = 4280614497,
    align = "bottomleft"
  },
  bg8 = {
    type = "texture",
    x = 18,
    y = 360,
    w = 100,
    h = 151,
    normal_image = "UI\\活动\\通行证\\普通.tga",
    level = 2
  },
  bg9 = {
    type = "texture",
    x = 18,
    y = 545,
    w = 100,
    h = 151,
    normal_image = "UI\\活动\\通行证\\高级.tga",
    level = 2
  },
  bg10 = {
    type = "texture",
    x = 18,
    y = 717,
    w = 1095,
    h = 40,
    normal_image = "UI\\选择英雄\\拉条.tga",
    level = 1
  },
  help_btn = {
    type = "button",
    x = 483,
    y = 268,
    w = 53,
    h = 53,
    normal_image = "UI\\存档图鉴\\问号.tga",
    hover_image = "UI\\存档图鉴\\问号亮.tga",
    level = 2,
    help_tip = false,
    on_button_mouse_enter = function(self)
      if self.help_tip then
        self:only_tip(self.help_tip, "top")
      end
    end
  },
  season_icon = {
    type = "texture",
    x = 196,
    y = 138,
    w = 124,
    h = 128,
    normal_image = "UI\\活动\\通行证\\徽章.tga",
    level = 2
  },
  exp_bar = {
    type = "texture",
    x = 62,
    y = 296,
    w = 392,
    h = 16,
    fullw = 392,
    normal_image = "UI\\活动\\通行证\\经验条颜色.tga",
    level = 3,
    set_rate = function(self, rate)
      self:set_control_size(math.range(self.fullw * rate, 1, self.fullw), 16)
    end,
    text = {
      type = "text",
      font_size = 9,
      shadow = true,
      align = "center",
      text = ""
    }
  },
  scroll_btn = {
    type = "button",
    x = 154,
    y = 707,
    w = 62,
    h = 61,
    normal_image = "UI\\选择英雄\\拉条键.tga",
    hover_image = "UI\\选择英雄\\拉条键亮.tga",
    level = 2,
    start_x = 154,
    end_x = 980,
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
      x = x - ox
      x = math.range(x, self.start_x, self.end_x)
      local progress = (x - self.start_x) / (self.end_x - self.start_x)
      self:set_position(x - self.w / 2, self.y)
      if self.parent.container.scroll_ani_timer then
        self.parent.container.scroll_ani_timer:remove()
        self.parent.container.scroll_ani_timer = nil
      end
      self.parent.container:set_scroll_x(progress * (self.parent.container:get_child_max_x() - self.parent.container.w), true)
      return false
    end
  },
  arrow_left_btn = {
    type = "button",
    normal_image = "UI\\活动\\通行证\\剪头左.tga",
    hover_image = "UI\\活动\\通行证\\剪头左亮.tga",
    x = 96,
    y = 177,
    w = 66,
    h = 45,
    level = 2,
    action = "pre_season"
  },
  arrow_right_btn = {
    type = "button",
    normal_image = "UI\\活动\\通行证\\剪头右.tga",
    hover_image = "UI\\活动\\通行证\\剪头右亮.tga",
    x = 360,
    y = 177,
    w = 66,
    h = 45,
    level = 2,
    action = "next_season"
  },
  on_panel_active = function(self)
    local player = game.player.self
    local tasks = player:event_dispatch("玩家-获取通行证任务状态", player) or {}
    for i = 1, 5 do
      local task = tasks[i]
      if task then
        self["tasktext" .. i]:set_text(task.tip or "")
        self["taskstate" .. i]:set_text(task.statetip or "")
        if task.is_over then
          self["taskicon" .. i].complete_mask:show()
        else
          self["taskicon" .. i].complete_mask:hide()
        end
      else
        self["tasktext" .. i]:set_text("")
        self["taskstate" .. i]:set_text("")
        self["taskicon" .. i].complete_mask:hide()
      end
    end
    if self.active_season_btn then
      local btn = self.active_season_btn
      local player = game.player.self
      local sdata = btn.sdata
      local hasexp = player:get_save_balance(sdata["经验值数据项"])
      local low = 1
      local high = 80
      local cur_level = 0
      while low <= high do
        local mid = math.floor((low + high) / 2)
        local needexp = sdata["等级经验"](mid)
        if hasexp < needexp then
          high = mid - 1
        else
          cur_level = mid
          low = mid + 1
        end
      end
      if cur_level >= sdata["最大等级"] then
        self.lvl_text:set_text("MAX")
        self.exp_bar.text:set_text("")
        self.exp_bar:set_rate(1)
      else
        self.lvl_text:set_text(tostring(cur_level))
        local next_level = cur_level + 1
        local needexp = sdata["等级经验"](next_level)
        local thisexp = sdata["等级经验"](cur_level)
        self.exp_bar.text:set_text(string.format("%.0f / %.0f", hasexp - thisexp, needexp - thisexp))
        local rate = (hasexp - thisexp) / (needexp - thisexp)
        self.exp_bar:set_rate(rate)
      end
      self.help_btn.help_tip = sdata["帮助文本"]
      local p = self.container
      p.scroll_data_showing = {}
      local showing = p.scroll_data_showing
      local start_x = 18
      local space_x = 135
      local gotox = 0
      for _, cfg in ipairs(XLS["活动_通行证"]) do
        if cfg["通行证期数"] == sdata["期数"] then
          local obj = {xls = cfg, is_show = true}
          obj.x = start_x + (cfg["解锁等级"] - 1) * space_x
          if cfg.VIP then
            obj.y = 209
          else
            obj.y = 24
          end
          showing[#showing + 1] = obj
          local needexp = sdata["等级经验"](cfg["解锁等级"])
          if hasexp > needexp then
            gotox = math.max(gotox, obj.x - space_x - start_x)
          end
        end
      end
      for i = 1, p._cur_icon_count do
        local icon = p["icon" .. i]
        if icon then
          icon:clone_data(nil)
        end
      end
      p:set_scroll_x(gotox, true)
    end
  end,
  init_season_tabs = function(self)
    local season_list = game.instance:event_dispatch("活动-获取通行证配置")
    if season_list then
      for i, sdata in ipairs(season_list) do
        self["season_btn" .. i] = class.button:builder({
          parent = self,
          type = "button",
          x = 0 + (i - 1) * 115,
          y = 68,
          w = 134,
          h = 44,
          polygon_pos = {
            {0, 0},
            {110, 0},
            {132, 20},
            {108, 42},
            {0, 41},
            {24, 19}
          },
          normal_image = "UI\\活动\\七天签到\\小页签.tga",
          hover_image = "UI\\活动\\七天签到\\小页签亮.tga",
          text = {
            type = "text",
            x = 24,
            y = 2,
            w = 86,
            h = 39,
            shadow = true,
            align = "center",
            font_size = 13,
            text = "S" .. sdata["期数"]
          },
          show_redpoint = true,
          redpoint_texture = {
            type = "texture",
            x = 85,
            y = -7,
            w = 18,
            h = 18,
            normal_image = "UI\\活动\\七天签到\\!.tga",
            is_show = false,
            level = 3
          },
          to_season = i,
          sdata = sdata,
          level = 2
        })
      end
    end
    if self.season_btn1 then
      self:on_button_clicked(self.season_btn1)
    end
    if season_list then
      for i, sdata in ipairs(season_list) do
        if not redpoint_config["通行证" .. sdata["期数"]] then
          self["season_btn" .. i]:set_redpoint_parent(UI["活动面板"]["通行证按钮"])
          self["season_btn" .. i]:add_redpoint()
          self["season_btn" .. i]:event_on_clear_redpoint(function(btn)
            redpoint_config["通行证" .. sdata["期数"]] = true
            redpoint_config:save()
          end, true)
        end
      end
    end
    self.container.scroll_button_sub = self.scroll_btn
  end,
  on_button_clicked = function(self, btn)
    if not btn then
      return
    end
    if btn.has_redpoint and btn:has_redpoint() then
      btn:clear_redpoint()
    end
    if btn.action == "next_season" then
      if not self.active_season_btn then
        return
      end
      btn = self["season_btn" .. self.active_season_btn.to_season + 1]
      if not btn then
        return
      end
    elseif btn.action == "pre_season" then
      if not self.active_season_btn then
        return
      end
      btn = self["season_btn" .. self.active_season_btn.to_season - 1]
      if not btn then
        return
      end
    end
    if btn.to_season then
      if self.active_season_btn then
        self.active_season_btn:set_normal_image("UI\\活动\\七天签到\\小页签.tga")
        self.active_season_btn.normal_image = "UI\\活动\\七天签到\\小页签.tga"
      end
      self.active_season_btn = btn
      btn:set_normal_image("UI\\活动\\七天签到\\小页签亮.tga")
      btn.normal_image = "UI\\活动\\七天签到\\小页签亮.tga"
      self:on_panel_active()
    end
  end
}
for i = 1, 5 do
  ret_data["背景板"]["通行证"]["taskbg" .. i] = {
    type = "texture",
    x = 580,
    y = 123 + (i - 1) * 41,
    w = 533,
    h = 34,
    normal_image = "UI\\活动\\通行证\\任务信息底板.tga",
    level = 2
  }
  ret_data["背景板"]["通行证"]["tasktext" .. i] = {
    type = "text",
    x = 580,
    y = 123 + (i - 1) * 41,
    w = 533,
    h = 34,
    text = "任务文本内容任务文本内容(49/50)",
    align = "left",
    font_size = 11,
    shadow = true,
    level = 3
  }
  ret_data["背景板"]["通行证"]["taskstate" .. i] = {
    type = "text",
    x = 580,
    y = 123 + (i - 1) * 41,
    w = 533,
    h = 34,
    text = "经验+1000(进行中)",
    align = "right",
    font_size = 11,
    shadow = true,
    level = 4
  }
  ret_data["背景板"]["通行证"]["taskicon" .. i] = {
    type = "texture",
    x = 546,
    y = 123 + (i - 1) * 41,
    w = 34,
    h = 34,
    normal_image = "UI\\活动\\通行证\\！.tga",
    level = 2,
    complete_mask = {
      type = "texture",
      normal_image = "UI\\选择英雄\\选择英雄\\已出战.tga"
    }
  }
end
local icondata = {
  type = "button",
  w = 106,
  h = 124,
  level = 3,
  top_text = {
    type = "text",
    x = 5,
    y = 5,
    w = 95,
    h = 23,
    text = "lv.99",
    color = 4294967295,
    align = "center",
    shadow = true,
    font_size = 11,
    level = 4
  },
  text = {
    type = "text",
    x = 5,
    y = 96,
    w = 95,
    h = 23,
    text = "lv.99",
    color = 4294967295,
    align = "center",
    shadow = true,
    font_size = 11,
    level = 4
  },
  icon = {
    type = "texture",
    x = 21,
    y = 30,
    w = 64,
    h = 64,
    normal_image = "",
    level = 1
  },
  icon_mask = {
    type = "texture",
    x = 21,
    y = 30,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\通行证\\蓝道具框.tga",
    level = 2
  },
  mask = {
    type = "texture",
    normal_image = "",
    level = 3
  },
  message_stop = true,
  clone_data = function(self, data)
    if not data then
      self.mirror_data = nil
      self:set_position(0, 0)
      self.is_show = false
      self:hide()
      return
    end
    self.mirror_data = data
    self.is_show = true
    self:refresh_data()
    self:show()
  end,
  refresh_data = function(self)
    if not self.mirror_data then
      return
    end
    local data = self.mirror_data
    self:set_position(data.x, data.y)
    local xls = data.xls
    if xls.VIP then
      self:set_normal_image("UI\\活动\\通行证\\高级道具小底板.tga")
      self.icon_mask:set_normal_image("UI\\活动\\通行证\\紫色道具框.tga")
    else
      self:set_normal_image("UI\\活动\\通行证\\普通道具小底板.tga")
      self.icon_mask:set_normal_image("UI\\活动\\通行证\\蓝道具框.tga")
    end
    self.icon:set_normal_image(xls["图标"])
    self.top_text:set_text("lv." .. xls["解锁等级"])
    self.text:set_text(xls["标题"])
    if game.player.self:event_dispatch("玩家-是否解锁通行证", game.player.self, xls) then
      self.mask:set_normal_image("UI\\活动\\七天签到\\已领取.tga")
    elseif xls.VIP then
      self.mask:set_normal_image("UI\\活动\\七天签到\\紫色锁.tga")
    else
      self.mask:set_normal_image("UI\\活动\\七天签到\\蓝锁.tga")
    end
  end,
  on_button_mouse_enter = function(self)
    if self.showing_ani_timer then
      return
    end
    local player = game.player.self
    local data = self.mirror_data
    local xls = data and data.xls
    if not xls then
      return
    end
    local tip = {}
    if xls["描述"] and #xls["描述"] > 0 then
      tip[#tip + 1] = xls["描述"]
    end
    if xls["属性名"] and 0 < #xls["属性名"] then
      local loot = game.loot.get("开局属性:" .. xls["属性名"] .. "=" .. xls["属性值"])
      if loot then
        tip[#tip + 1] = loot:get_loots_info()
      end
    end
    local v = xls["积分值"]
    if xls["积分名"] and 0 < #xls["积分名"] then
      if xls["积分名"] == "梦华" then
        local t, v = game.get_attr_val_fmt("梦华", v)
        tip[#tip + 1] = t .. " x " .. v
      elseif game.is_save_balance(xls["积分名"]) then
        local t, v = game.get_attr_val_fmt(xls["积分名"], v)
        tip[#tip + 1] = t .. " x " .. v
      else
        log.warn("未找到通行证发放的积分项:" .. xls["积分名"])
        if Debug then
          tip[#tip + 1] = "|cffc95959<积分名错误:" .. xls["积分名"] .. ">|r"
        end
      end
    end
    if xls["解锁装扮"] and 0 < #xls["解锁装扮"] then
      local data = XLS["装扮配置By名称"][xls["解锁装扮"]]
      if not data then
        if Debug then
          tip[#tip + 1] = "|cffc95959<装扮名错误:" .. xls["解锁装扮"] .. ">|r"
        end
      else
        local tooltip_data = {
          title = data["标题"],
          tip = data["描述"],
          art = data["图标"],
          sub_title = "|cffafafaf游戏装扮"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
        return
      end
    end
    local tooltip_data = {
      title = xls["标题"],
      tip = table.concat(tip, "|n"),
      art = xls["图标"],
      icon_mask = nil,
      sub_title = "|cffafafaf通行证S" .. xls["通行证期数"]
    }
    self:extooltip(tooltip_data, "skill_icon", "top")
  end
}
ret_data["背景板"]["通行证"].container = {
  type = "panel",
  x = 134,
  y = 350,
  w = 983,
  h = 356,
  level = 2,
  is_scroll = true,
  not_scroll_button = true,
  scroll_interval_x = 450,
  scroll_ani = true,
  _view_port_flag = true,
  _cur_icon_count = 0,
  get_child_max_x = function(self)
    if not self.scroll_data_showing or #self.scroll_data_showing == 0 then
      return icondata.w
    end
    return self.scroll_data_showing[#self.scroll_data_showing].x + icondata.w * 1.6
  end,
  on_panel_scroll_fix = function(self)
    self:set_scroll_x(self.wheel_scroll_x or self.scroll_x)
  end,
  set_scroll_x = function(self, x, not_ani)
    if x == 0 and self.scroll_ani_timer then
      self.scroll_ani_timer:remove()
    end
    local max_x = self:get_child_max_x()
    if x == 0 then
    elseif max_x < x + self.w then
      x = max_x - self.w
    elseif x < 0 then
      x = 0
    end
    if self.scroll_ani and not not_ani and math.abs(self.scroll_x - x) > 1 then
      if self.scroll_ani_timer then
        self.scroll_ani_timer:remove()
      end
      self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\活动.lua:1270")(16, function()
        if not self._id then
          self.scroll_ani_timer:remove()
          self.scroll_ani_timer = nil
          return
        end
        if math.abs(self.scroll_x - x) > 1 then
          self:set_scroll_x((x - self.scroll_x) * 0.15 + self.scroll_x, true)
        else
          self.scroll_ani_timer:remove()
          self.scroll_ani_timer = nil
        end
      end)
      return
    end
    self.scroll_x = x
    local showing_data = {}
    for i = 1, self._cur_icon_count do
      local control = self["icon" .. i]
      if control.x + control.w >= self.scroll_x and control.x <= self.scroll_x + self.w then
        if control.mirror_data then
          showing_data[control.mirror_data] = true
          control:show()
          control.parent_max_x = max_x
          control:set_position(control.x, control.y)
        else
          control:hide()
        end
      elseif control.mirror_data then
        control:clone_data(nil)
      end
    end
    for index, data in ipairs(self.scroll_data_showing or {}) do
      if not showing_data[data] and data.x + icondata.w >= self.scroll_x and data.x <= self.scroll_x + self.w then
        showing_data[data] = true
        local control
        for i = 1, self._cur_icon_count do
          control = self["icon" .. i]
          if not control.is_show then
            control.parent_max_x = max_x
            control:clone_data(data)
            break
          else
            control = nil
          end
        end
        if not control then
          local controldata = table.clone(icondata)
          controldata.parent = self
          control = class.button:builder(controldata)
          self._cur_icon_count = self._cur_icon_count + 1
          self["icon" .. self._cur_icon_count] = control
          control.parent_max_x = max_x
          control:clone_data(data)
        end
      end
    end
    for key, control in pairs(self.children) do
      if not control.is_scroll_button and not control.is_scroll_static then
        control.parent_max_x = max_x
        control:set_position(control.x, control.y)
      end
    end
    local value = x / (max_x - self.w)
    local button = self.scroll_button_sub
    if button then
      button:set_position(value * (button.end_x - button.start_x) + button.start_x - button.w / 2, button.y)
    end
  end
}
ret_data["背景板"]["元旦福利"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  is_show = false,
  banner = {
    type = "texture",
    x = 2,
    y = 25,
    w = 1120,
    h = 89,
    normal_image = "UI\\活动\\元旦福利\\banner.tga",
    level = 1
  },
  bg1 = {
    type = "texture",
    x = -1,
    y = 126,
    w = 1127,
    h = 466,
    normal_image = "UI\\活动\\元旦福利\\大底板.tga",
    level = 1
  },
  bg2 = {
    type = "texture",
    x = -1,
    y = 598,
    w = 1120,
    h = 172,
    normal_image = "UI\\活动\\元旦福利\\小底板.tga",
    level = 1
  },
  bg3 = {
    type = "texture",
    x = 32,
    y = 208,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\元旦福利\\饺子.tga",
    level = 2
  },
  bg4 = {
    type = "texture",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    normal_image = "core\\黑.blp",
    level = 2
  },
  bg5 = {
    type = "texture",
    x = 226,
    y = 298,
    w = 2,
    h = 133,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮长线.tga",
    level = 2
  },
  bg6 = {
    type = "texture",
    x = 101,
    y = 298,
    w = 2,
    h = 38,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮短线.tga",
    level = 2
  },
  bg7 = {
    type = "texture",
    x = 844,
    y = 298,
    w = 2,
    h = 133,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮长线.tga",
    level = 2
  },
  bg8 = {
    type = "texture",
    x = 542,
    y = 298,
    w = 2,
    h = 133,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮长线.tga",
    level = 2
  },
  bg9 = {
    type = "texture",
    x = 1920,
    y = 298,
    w = 2,
    h = 38,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮短线.tga",
    level = 2
  },
  bg10 = {
    type = "texture",
    x = 701,
    y = 298,
    w = 2,
    h = 38,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮短线.tga",
    level = 2
  },
  bg11 = {
    type = "texture",
    x = 385,
    y = 298,
    w = 2,
    h = 38,
    normal_image = "UI\\活动\\元旦福利\\灯笼亮短线.tga",
    level = 2
  },
  bg12 = {
    type = "text",
    x = 25,
    y = 139,
    w = 851,
    h = 65,
    shadow = true,
    font_size = 12,
    align = "left",
    text = "活动1 : 集饺子\n击杀金币怪有概率获得饺子积分,获得指定数量饺子后自动激活以下奖励",
    level = 2
  },
  bg13 = {
    type = "text",
    x = 110,
    y = 613,
    w = 851,
    h = 149,
    shadow = true,
    font_size = 12,
    align = "left",
    text = "活动2 : 炫年糕\n击杀进攻BOSS后每位玩家获得1个年糕,炫掉年糕可以获得随机属性或资源奖励\n炫年糕时有几率直接获得商城道具:SSR超级年糕",
    level = 2
  },
  bg14 = {
    type = "button",
    x = 32,
    y = 652,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\元旦福利\\年糕.tga",
    message_stop = true,
    on_button_mouse_enter = function(self)
      local skl = game.async_create_skill("SSR超级年糕")
      if skl then
        self:extooltip(skl, "skill_icon", "top")
      end
    end,
    level = 3
  },
  exp_bar = {
    type = "texture",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    normal_image = "UI\\活动\\元旦福利\\经验颜色.tga",
    level = 3,
    stage_pos = {
      71,
      196,
      355,
      512,
      671,
      814,
      994
    }
  },
  exp_text = {
    type = "text",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    shadow = true,
    font_size = 11,
    align = "center",
    text = "88888/88888",
    color = color(90, 226, 78, 255),
    level = 4
  },
  text_cur = {
    type = "text",
    x = 106,
    y = 212,
    w = 182,
    h = 55,
    text = "99999",
    font_size = 12,
    shadow = true,
    align = "bottomleft",
    level = 5,
    color = color(255, 217, 83, 255)
  },
  text_req1 = {
    type = "text",
    x = 44,
    y = 443,
    w = 116,
    h = 32,
    text = "1000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req2 = {
    type = "text",
    x = 170,
    y = 531,
    w = 116,
    h = 32,
    text = "2000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req3 = {
    type = "text",
    x = 328,
    y = 443,
    w = 116,
    h = 32,
    text = "3000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req4 = {
    type = "text",
    x = 486,
    y = 531,
    w = 116,
    h = 32,
    text = "4000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req5 = {
    type = "text",
    x = 644,
    y = 443,
    w = 116,
    h = 32,
    text = "5000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req6 = {
    type = "text",
    x = 787,
    y = 531,
    w = 116,
    h = 32,
    text = "6000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req7 = {
    type = "text",
    x = 968,
    y = 478,
    w = 116,
    h = 32,
    text = "7000领取",
    color = color(255, 217, 83, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  reward_btn1 = {
    type = "texture",
    x = 42,
    y = 336,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\饺子奖励暗1.tga",
      action = "show_tip",
      reward_id = 1
    }
  },
  reward_btn2 = {
    type = "texture",
    x = 168,
    y = 431,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\饺子奖励暗2.tga",
      action = "show_tip",
      reward_id = 2
    }
  },
  reward_btn3 = {
    type = "texture",
    x = 326,
    y = 336,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\饺子奖励暗3.tga",
      action = "show_tip",
      reward_id = 3
    }
  },
  reward_btn4 = {
    type = "texture",
    x = 484,
    y = 431,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\饺子奖励暗4.tga",
      action = "show_tip",
      reward_id = 4
    }
  },
  reward_btn5 = {
    type = "texture",
    x = 642,
    y = 336,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\饺子奖励暗5.tga",
      action = "show_tip",
      reward_id = 5
    }
  },
  reward_btn6 = {
    type = "texture",
    x = 787,
    y = 431,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\饺子奖励暗6.tga",
      action = "show_tip",
      reward_id = 6
    }
  },
  reward_btn7 = {
    type = "texture",
    x = 944,
    y = 336,
    w = 165,
    h = 139,
    normal_image = "UI\\活动\\元旦福利\\小灯笼暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 51,
      y = 38,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元旦福利\\超级饺子暗.tga",
      action = "show_tip",
      reward_id = 7
    }
  },
  on_panel_active = function(self)
    local list = game.player.self:event_dispatch("玩家-获取元旦饺子奖励列表", game.player.self)
    if list then
      self.text_cur:set_text(tostring(list.cur_count))
      local stage = 0
      local pc = 0
      local nc, maxc
      for i = 1, #list do
        local data = list[i]
        local icon = self["reward_btn" .. i]
        if data.enable then
          stage = i
          pc = data.require_score
        else
          nc = nc or data.require_score
        end
        maxc = data.require_score
        if icon and data.enable then
          icon:set_normal_image("UI\\活动\\元旦福利\\小灯笼亮.tga")
          if i == 7 then
            icon.icon:set_normal_image("UI\\活动\\元旦福利\\超级饺子2.tga")
          else
            icon.icon:set_normal_image("UI\\活动\\元旦福利\\饺子奖励" .. i .. ".tga")
          end
        end
        local text = self["text_req" .. i]
        if text then
          text:set_text(data.require_score .. "领取")
        end
      end
      if stage == #list then
        self.exp_bar:set_control_size(self.exp_bar.stage_pos[stage], self.exp_bar.h)
      else
        local rate = (list.cur_count - pc) / (nc - pc)
        local w = 0
        w = self.exp_bar.stage_pos[stage] or 0
        local nw = self.exp_bar.stage_pos[stage + 1]
        w = w + (nw - w) * rate
        self.exp_bar:set_control_size(math.range(w, 1, self.exp_bar.stage_pos[#self.exp_bar.stage_pos]), self.exp_bar.h)
      end
      self.exp_text:set_text(string.format("%d / %d", list.cur_count, maxc))
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not btn then
      return
    end
    if btn.action == "show_tip" and btn.reward_id then
      local list = game.player.self:event_dispatch("玩家-获取元旦饺子奖励列表", game.player.self)
      local data = list[btn.reward_id]
      if not data then
        return
      end
      local tip
      if data.loot then
        local loot = game.loot.get(data.loot)
        tip = loot and loot:get_loots_info()
      else
        tip = data.tip
      end
      local tooltip_data = {
        title = data.title,
        tip = tip,
        art = data.art,
        icon_mask = false,
        sub_title = "|cffafafaf元旦福利"
      }
      btn:extooltip(tooltip_data, "skill_icon", "top")
    end
  end
}
ret_data["背景板"]["冰雪奇缘"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  is_show = false,
  banner = {
    type = "texture",
    x = 2,
    y = 25,
    w = 1120,
    h = 89,
    normal_image = "UI\\活动\\冰雪奇缘\\banner.tga",
    level = 1
  },
  bg1 = {
    type = "texture",
    x = 0,
    y = 113,
    w = 1123,
    h = 656,
    normal_image = "UI\\活动\\冰雪奇缘\\底板.tga",
    level = 1
  },
  bg2 = {
    type = "texture",
    x = 202,
    y = 615,
    w = 823,
    h = 118,
    normal_image = "UI\\活动\\冰雪奇缘\\小底板.tga",
    level = 2
  },
  bg3 = {
    type = "texture",
    x = 32,
    y = 208,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\冰雪奇缘\\冰块图标.tga",
    level = 2
  },
  bg4 = {
    type = "texture",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    normal_image = "core\\黑.blp",
    level = 2
  },
  bg5 = {
    type = "texture",
    x = 226,
    y = 298,
    w = 2,
    h = 144,
    normal_image = "UI\\活动\\冰雪奇缘\\长线亮.tga",
    level = 2
  },
  bg6 = {
    type = "texture",
    x = 101,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\冰雪奇缘\\短线亮.tga",
    level = 2
  },
  bg7 = {
    type = "texture",
    x = 844,
    y = 298,
    w = 2,
    h = 144,
    normal_image = "UI\\活动\\冰雪奇缘\\长线亮.tga",
    level = 2
  },
  bg8 = {
    type = "texture",
    x = 542,
    y = 298,
    w = 2,
    h = 144,
    normal_image = "UI\\活动\\冰雪奇缘\\长线亮.tga",
    level = 2
  },
  bg9 = {
    type = "texture",
    x = 1920,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\冰雪奇缘\\短线亮.tga",
    level = 2
  },
  bg10 = {
    type = "texture",
    x = 701,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\冰雪奇缘\\短线亮.tga",
    level = 2
  },
  bg11 = {
    type = "texture",
    x = 385,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\冰雪奇缘\\短线亮.tga",
    level = 2
  },
  bg12 = {
    type = "text",
    x = 25,
    y = 139,
    w = 851,
    h = 65,
    shadow = true,
    font_size = 12,
    align = "left",
    text = "活动1 : 集冰花\n击杀金币怪有概率获得冰花积分,获得指定数量冰花后自动激活以下奖励",
    level = 3
  },
  bg13 = {
    type = "text",
    x = 300,
    y = 625,
    w = 697,
    h = 94,
    shadow = true,
    font_size = 11,
    align = "left",
    text = "活动2 : 打雪仗\n击杀进攻BOSS后每位玩家获得1个雪球,砸掉雪球可以获得随机属性或资源奖励\n砸雪球时有几率直接获得商城道具:SSR超级雪球",
    level = 3
  },
  bg14 = {
    type = "button",
    x = 229,
    y = 642,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\冰雪奇缘\\超级冰块.tga",
    message_stop = true,
    on_button_mouse_enter = function(self)
      local skl = game.async_create_skill("SSR超级冰块")
      if skl then
        self:extooltip(skl, "skill_icon", "top")
      end
    end,
    level = 3
  },
  exp_bar = {
    type = "texture",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    normal_image = "UI\\活动\\冰雪奇缘\\进度条填充.tga",
    level = 3,
    stage_pos = {
      71,
      196,
      355,
      512,
      671,
      814,
      994
    }
  },
  exp_text = {
    type = "text",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    shadow = true,
    font_size = 11,
    align = "center",
    text = "88888/88888",
    color = color(226, 216, 78, 255),
    level = 4
  },
  text_cur = {
    type = "text",
    x = 106,
    y = 212,
    w = 182,
    h = 55,
    text = "99999",
    font_size = 12,
    shadow = true,
    align = "bottomleft",
    level = 5,
    color = color(106, 206, 189, 255)
  },
  text_req1 = {
    type = "text",
    x = 44,
    y = 443,
    w = 116,
    h = 32,
    text = "1000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req2 = {
    type = "text",
    x = 170,
    y = 531,
    w = 116,
    h = 32,
    text = "2000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req3 = {
    type = "text",
    x = 328,
    y = 443,
    w = 116,
    h = 32,
    text = "3000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req4 = {
    type = "text",
    x = 486,
    y = 531,
    w = 116,
    h = 32,
    text = "4000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req5 = {
    type = "text",
    x = 644,
    y = 443,
    w = 116,
    h = 32,
    text = "5000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req6 = {
    type = "text",
    x = 787,
    y = 531,
    w = 116,
    h = 32,
    text = "6000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req7 = {
    type = "text",
    x = 968,
    y = 478,
    w = 116,
    h = 32,
    text = "7000领取",
    color = color(106, 206, 189, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  reward_btn1 = {
    type = "texture",
    x = 42,
    y = 336,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\冰块图标暗.tga",
      action = "show_tip",
      reward_id = 1
    }
  },
  reward_btn2 = {
    type = "texture",
    x = 168,
    y = 431,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\冰块图标暗.tga",
      action = "show_tip",
      reward_id = 2
    }
  },
  reward_btn3 = {
    type = "texture",
    x = 326,
    y = 336,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\冰块图标暗.tga",
      action = "show_tip",
      reward_id = 3
    }
  },
  reward_btn4 = {
    type = "texture",
    x = 484,
    y = 431,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\冰块图标暗.tga",
      action = "show_tip",
      reward_id = 4
    }
  },
  reward_btn5 = {
    type = "texture",
    x = 642,
    y = 336,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\冰块图标暗.tga",
      action = "show_tip",
      reward_id = 5
    }
  },
  reward_btn6 = {
    type = "texture",
    x = 787,
    y = 431,
    w = 118,
    h = 99,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\冰块图标暗.tga",
      action = "show_tip",
      reward_id = 6
    }
  },
  reward_btn7 = {
    type = "texture",
    x = 944,
    y = 336,
    w = 165,
    h = 139,
    normal_image = "UI\\活动\\冰雪奇缘\\大冰块暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 51,
      y = 38,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\冰雪奇缘\\超级冰块暗.tga",
      action = "show_tip",
      reward_id = 7
    }
  },
  on_panel_active = function(self)
    local list = game.player.self:event_dispatch("玩家-获取冰雪奇缘冰块奖励列表", game.player.self)
    if list then
      self.text_cur:set_text(tostring(list.cur_count))
      local stage = 0
      local pc = 0
      local nc, maxc
      for i = 1, #list do
        local data = list[i]
        local icon = self["reward_btn" .. i]
        if data.enable then
          stage = i
          pc = data.require_score
        else
          nc = nc or data.require_score
        end
        maxc = data.require_score
        if icon and data.enable then
          icon:set_normal_image("UI\\活动\\冰雪奇缘\\大冰块亮选中.tga")
          if i == 7 then
            icon.icon:set_normal_image("UI\\活动\\冰雪奇缘\\超级冰块.tga")
          else
            icon.icon:set_normal_image("UI\\活动\\冰雪奇缘\\冰块图标.tga")
          end
        end
        local text = self["text_req" .. i]
        if text then
          text:set_text(data.require_score .. "领取")
        end
      end
      if stage == #list then
        self.exp_bar:set_control_size(self.exp_bar.stage_pos[stage], self.exp_bar.h)
      else
        local rate = (list.cur_count - pc) / (nc - pc)
        local w = 0
        w = self.exp_bar.stage_pos[stage] or 0
        local nw = self.exp_bar.stage_pos[stage + 1]
        w = w + (nw - w) * rate
        self.exp_bar:set_control_size(math.range(w, 1, self.exp_bar.stage_pos[#self.exp_bar.stage_pos]), self.exp_bar.h)
      end
      self.exp_text:set_text(string.format("%d / %d", list.cur_count, maxc))
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not btn then
      return
    end
    if btn.action == "show_tip" and btn.reward_id then
      local list = game.player.self:event_dispatch("玩家-获取冰雪奇缘冰块奖励列表", game.player.self)
      local data = list[btn.reward_id]
      if not data then
        return
      end
      local tip
      if data.loot then
        local loot = game.loot.get(data.loot)
        tip = loot and loot:get_loots_info()
      else
        tip = data.tip
      end
      local tooltip_data = {
        title = data.title,
        tip = tip,
        art = data.art,
        icon_mask = false,
        sub_title = "|cffafafaf冰雪奇缘"
      }
      btn:extooltip(tooltip_data, "skill_icon", "top")
    end
  end
}
ret_data["背景板"]["魔女传承TAB"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  level = 1,
  help_btn = {
    type = "button",
    x = 0,
    y = 64,
    w = 53,
    h = 53,
    normal_image = "UI\\存档图鉴\\问号.tga",
    hover_image = "UI\\存档图鉴\\问号亮.tga",
    level = 2,
    on_button_mouse_enter = function(self)
      self:only_tip("|cff00ff00魔女传承玩法说明:|r\nN3及以上难度通关时,若在场玩家中有任意一位新晋魔女(|cff8aeb3bｪ|r),\n则所有玩家获得|cff4cddf0魔力点|r奖励,并且魔女导师(|cffffaf1bｩ|r)额外获得|cff4cddf0传承点|r奖励\n若在平台获得了游戏道具,在该玩法中兑换商城道具所消耗的|cff4cddf0魔力点|r和|cff4cddf0传承点|r将100%返还!\n\n|r新晋魔女(|cff8aeb3bｪ|r):尚未获得导师资格证*的玩家\n|r魔女导师(|cffffaf1bｩ|r):已经获得导师资格证*的玩家\n\n*导师资格证:在本页面使用魔力点即可兑换,要求地图等级高于15或存档战力高于5万,兑换后不可移除", "right")
    end
  },
  banner = {
    type = "texture",
    w = 1121,
    h = 54,
    x = 3,
    y = 4,
    normal_image = "UI\\活动\\通用\\魔女传承头标.tga"
  },
  tag1 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 971,
    y = 67,
    w = 140,
    h = 40,
    resource_name = "魔力点",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("魔力点"),
      y = 5,
      x = 10,
      w = 30,
      h = 30
    },
    value = {
      x = 42,
      w = 98,
      type = "text",
      text = "9988万",
      align = "left",
      font_size = 11
    }
  },
  tag2 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 821,
    y = 67,
    w = 140,
    h = 40,
    resource_name = "传承点",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("传承点"),
      y = 5,
      x = 10,
      w = 30,
      h = 30
    },
    value = {
      x = 42,
      w = 98,
      type = "text",
      text = "9988万",
      align = "left",
      font_size = 11
    }
  },
  refresh_panel = function(self)
    local player = game.player.self
    local tag1 = self.tag1
    local tag2 = self.tag2
    if tag1 then
      tag1.value:set_text(string.conver_number(player:get_save_balance("魔力点")))
    end
    if tag2 then
      tag2.value:set_text(string.conver_number(player:get_save_balance("传承点")))
    end
  end,
  on_button_clicked = function(self, btn)
    if not btn or not btn.action then
      return
    end
    if btn.action == "add_resource" and game.config.admin and ui.is_holding("K") then
      client.send_message({
        type = "快捷指令",
        func_name = "cmd",
        params = {
          "add_sb " .. btn.resource_name .. " 10000"
        }
      })
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not btn then
      return
    end
    local hero = game.player.self.hero
    if btn.resource_name then
      local tip = game.get_resource_tip(btn.resource_name)
      if tip and #tip == 0 then
        if Debug then
          tip = "[未填写描述]"
        else
          tip = nil
        end
      end
      local str = {tip}
      local p = game.player.self.selected and game.player.self.selected:get_owner()
      if p ~= game.player.self and p:is_player() then
        str[#str + 1] = "[" .. p:get_name() .. "]拥有:" .. p:get_save_balance(btn.resource_name)
      end
      if game.config.admin then
        str[#str + 1] = "[K+左键为选中玩家或自己添加10000点]"
      end
      btn:only_tip(table.concat(str, "|n"), "top")
    end
  end
}
ret_data["活动选项按钮"] = {
  type = "button",
  w = 117,
  h = 149,
  normal_image = "UI\\活动\\通用\\道具底板.tga",
  icon = {
    type = "button",
    normal_image = "",
    x = 27,
    y = 43,
    w = 64,
    h = 64,
    mask = {
      type = "texture",
      normal_image = "UI\\活动\\通用\\道具框.tga"
    },
    card_action = "tooltip_icon"
  },
  title_bg = {
    type = "texture",
    level = 1,
    x = 1,
    y = 4,
    w = 115,
    h = 33,
    normal_image = "core\\黑50.blp"
  },
  title = {
    type = "text",
    level = 2,
    x = 1,
    y = 4,
    w = 115,
    h = 33,
    text = "项目名称",
    font_size = 11,
    align = "center",
    shadow = true
  },
  btn = {
    type = "button",
    x = 11,
    y = 112,
    w = 96,
    h = 30,
    normal_image = "UI\\活动\\通用\\未拥有底板.tga",
    card_action = "exchange",
    level = 1
  },
  btn_text = {
    type = "text",
    x = 11,
    y = 112,
    w = 96,
    h = 30,
    text = "兑换",
    font_size = 11,
    align = "center",
    shadow = true,
    level = 2
  },
  clone_data = function(self, data)
    if not data then
      self.mirror_data = nil
      self:set_position(0, 0)
      self.is_show = false
      self:hide()
      return
    end
    self.mirror_data = data
    self.is_show = true
    self:refresh_data()
    self:show()
  end,
  refresh_data = function(self)
    if not self.mirror_data then
      self:hide()
      return
    end
    local data = self.mirror_data
    self:set_position(data.x, data.y)
    if data.on_refresh_data then
      data:on_refresh_data(self)
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not self.mirror_data then
      return
    end
    if self.showing_ani_timer then
      return
    end
    if not btn then
      return
    end
    local player = game.player.self
    local data = self.mirror_data
    if data.on_tooltip_icon and btn.card_action == "tooltip_icon" then
      data:on_tooltip_icon(self, btn)
    end
    if data.on_tooltip_exchange and btn.card_action == "exchange" then
      data:on_tooltip_exchange(self, btn)
    end
  end,
  on_button_clicked = function(self, btn)
    if not self.mirror_data then
      return
    end
    if self.showing_ani_timer then
      return
    end
    if not btn then
      return
    end
    local is_super = game.config.admin and ui.is_holding("K")
    local data = self.mirror_data
    if data.on_exchange_clicked and btn.card_action == "exchange" then
      data:on_exchange_clicked(self, btn)
    end
  end
}
ret_data["背景板"]["春节赠礼"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  is_show = false,
  banner = {
    type = "texture",
    w = 1120,
    h = 89,
    x = 3,
    y = 16,
    normal_image = "UI\\活动\\春节赠礼\\春节欢乐领奖.tga",
    level = 1
  },
  bg1 = {
    type = "texture",
    x = 0,
    y = 120,
    w = 1122,
    h = 677,
    normal_image = "UI\\活动\\春节赠礼\\红底.tga",
    level = 1
  },
  bg2 = {
    type = "texture",
    x = 14,
    y = 278,
    w = 1094,
    h = 168,
    normal_image = "UI\\活动\\通行证\\高级道具底板.tga",
    level = 2
  },
  bg3 = {
    type = "texture",
    x = 14,
    y = 573,
    w = 1094,
    h = 168,
    normal_image = "UI\\活动\\通行证\\高级道具底板.tga",
    level = 2
  },
  bg4 = {
    type = "texture",
    x = 16,
    y = 241,
    w = 1095,
    h = 26,
    normal_image = "UI\\活动\\通行证\\检验条底.tga",
    level = 2
  },
  bg5 = {
    type = "texture",
    x = 16,
    y = 536,
    w = 1095,
    h = 26,
    normal_image = "UI\\活动\\通行证\\检验条底.tga",
    level = 2
  },
  exp_bar1 = {
    type = "texture",
    x = 16,
    y = 241,
    w = 1095,
    h = 26,
    normal_image = "UI\\活动\\春节赠礼\\紫色经验色块.tga",
    level = 3
  },
  exp_bar2 = {
    type = "texture",
    x = 16,
    y = 536,
    w = 1095,
    h = 26,
    normal_image = "UI\\活动\\春节赠礼\\紫色经验色块.tga",
    level = 3
  },
  exp_text1 = {
    type = "text",
    x = 16,
    y = 241,
    w = 1095,
    h = 26,
    level = 4,
    text = "",
    color = 4293716549,
    shadow = true,
    align = "center",
    font_size = 12
  },
  exp_text2 = {
    type = "text",
    x = 16,
    y = 536,
    w = 1095,
    h = 26,
    level = 4,
    text = "",
    color = 4293716549,
    shadow = true,
    align = "center",
    font_size = 12
  },
  info_text1 = {
    type = "text",
    x = 16,
    y = 163,
    w = 1092,
    h = 72,
    level = 4,
    text = "活动一 累计通关\n开始时间:2024年1月31日\n通关次数达到指定数量后\n自动获取下列奖励:",
    color = 4293716549,
    shadow = true,
    align = "left",
    font_size = 12
  },
  info_text2 = {
    type = "text",
    x = 16,
    y = 459,
    w = 1092,
    h = 72,
    level = 4,
    text = "活动二 累计在线\n开始时间:2024年1月31日\n在线时间达到指定分钟后\n自动获取下列奖励:",
    color = 4293716549,
    shadow = true,
    align = "left",
    font_size = 12
  },
  on_panel_active = function(self)
    self:refresh_panel()
  end,
  refresh_panel = function(self)
    local player = game.player.self
    local cur, max = player:get_save_balance("春节通关次数"), 50
    self.exp_bar1:set_control_size(math.range(cur / max * self.bg4.w, 1, self.bg4.w), self.exp_bar1.h)
    self.exp_text1:set_text(string.format("%d/%d", cur, max))
    local cur, max = player:get_save_balance("春节在线时间"), 5000
    self.exp_bar2:set_control_size(math.range(cur / max * self.bg4.w, 1, self.bg4.w), self.exp_bar2.h)
    self.exp_text2:set_text(string.format("%d/%d", cur, max))
    local data = XLS["活动_春节活动通用By名称"]
    for i = 1, 7 do
      local icon = self["icon" .. i]
      local xls = data["通关" .. i]
      if xls then
        icon.icon:set_normal_image(xls["图标"])
        icon.title:set_text(xls["标题"])
        if player:get_save_balance(xls["判定存档项"]) >= xls["需求数量"] and (xls["VIP道具名"] == "" or player:is_unlock_store_item(xls["VIP道具名"])) then
          icon.mask:set_normal_image("")
        else
          icon.mask:set_normal_image("UI\\活动\\七天签到\\紫色锁.tga")
        end
        local str = {}
        local j = 1
        while xls["属性名" .. j] do
          local name = xls["属性名" .. j]
          local value = xls["属性值" .. j]
          if 0 < #name then
            str[#str + 1] = game.get_attr_add_fmt(name, value)
          end
          j = j + 1
        end
        icon.tooltip_text = xls["描述"] .. "|n" .. table.concat(str, "|n")
      end
      local icon = self["iconvip" .. i]
      local xls = data["在线" .. i]
      if xls then
        icon.icon:set_normal_image(xls["图标"])
        icon.title:set_text(xls["标题"])
        if player:get_save_balance(xls["判定存档项"]) >= xls["需求数量"] and (xls["VIP道具名"] == "" or player:is_unlock_store_item(xls["VIP道具名"])) then
          icon.mask:set_normal_image("")
        else
          icon.mask:set_normal_image("UI\\活动\\七天签到\\紫色锁.tga")
        end
        local str = {}
        local j = 1
        while xls["属性名" .. j] do
          local name = xls["属性名" .. j]
          local value = xls["属性值" .. j]
          if 0 < #name then
            str[#str + 1] = game.get_attr_add_fmt(name, value)
          end
          j = j + 1
        end
        icon.tooltip_text = xls["描述"] .. "|n" .. table.concat(str, "|n")
      end
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not btn then
      return
    end
    if not btn.tooltip_text then
      return
    end
    local tooltip_data = {
      title = btn.title:get_text(),
      tip = btn.tooltip_text,
      art = btn.icon.normal_image,
      icon_mask = false,
      sub_title = "|cffafafaf存档奖励"
    }
    btn:extooltip(tooltip_data, "skill_icon", "top")
  end
}
for i = 1, 7 do
  ret_data["背景板"]["春节赠礼"]["icon" .. i] = {
    level = 2,
    type = "button",
    x = 41 + 154.7 * (i - 1),
    y = 287,
    w = 117,
    h = 149,
    normal_image = "UI\\活动\\通用\\道具底板.tga",
    icon = {
      type = "texture",
      normal_image = "",
      x = 27,
      y = 43,
      w = 64,
      h = 64,
      mask = {
        type = "texture",
        normal_image = "UI\\活动\\通用\\道具框.tga"
      },
      card_action = "tooltip_icon"
    },
    title_bg = {
      type = "texture",
      level = 1,
      x = 1,
      y = 4,
      w = 115,
      h = 33,
      normal_image = "core\\黑50.blp"
    },
    title = {
      type = "text",
      level = 2,
      x = 1,
      y = 4,
      w = 115,
      h = 33,
      text = "项目名称",
      font_size = 11,
      align = "center",
      shadow = true
    },
    mask = {
      type = "texture",
      normal_image = "",
      level = 3
    }
  }
  ret_data["背景板"]["春节赠礼"]["iconvip" .. i] = {
    level = 2,
    type = "button",
    x = 41 + 154.7 * (i - 1),
    y = 582,
    w = 117,
    h = 149,
    normal_image = "UI\\活动\\通用\\道具底板.tga",
    icon = {
      type = "texture",
      normal_image = "",
      x = 27,
      y = 43,
      w = 64,
      h = 64,
      mask = {
        type = "texture",
        normal_image = "UI\\活动\\通用\\道具框.tga"
      },
      card_action = "tooltip_icon"
    },
    title_bg = {
      type = "texture",
      level = 1,
      x = 1,
      y = 4,
      w = 115,
      h = 33,
      normal_image = "core\\黑50.blp"
    },
    title = {
      type = "text",
      level = 2,
      x = 1,
      y = 4,
      w = 115,
      h = 33,
      text = "项目名称",
      font_size = 11,
      align = "center",
      shadow = true
    },
    mask = {
      type = "texture",
      normal_image = "",
      level = 3
    }
  }
end
ret_data["背景板"]["讨伐年兽"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  is_show = false,
  banner = {
    type = "texture",
    w = 1120,
    h = 89,
    x = 3,
    y = 16,
    normal_image = "UI\\活动\\春节赠礼\\春节欢乐领奖.tga",
    level = 1
  },
  bg1 = {
    type = "texture",
    x = 0,
    y = 120,
    w = 1122,
    h = 677,
    normal_image = "UI\\活动\\春节赠礼\\红底.tga",
    level = 1
  },
  bg2 = {
    type = "texture",
    x = 4,
    y = 125,
    w = 1120,
    h = 215,
    normal_image = "UI\\活动\\通行证\\上信息大底板分区.tga",
    level = 2
  },
  bg3 = {
    type = "texture",
    x = 16,
    y = 398,
    w = 99,
    h = 151,
    normal_image = "UI\\活动\\讨伐年兽\\普通.tga",
    level = 2
  },
  bg4 = {
    type = "texture",
    x = 16,
    y = 597,
    w = 99,
    h = 151,
    normal_image = "UI\\活动\\讨伐年兽\\高级.tga",
    level = 2
  },
  bg5 = {
    type = "texture",
    x = 128,
    y = 398,
    w = 983,
    h = 151,
    normal_image = "UI\\活动\\通行证\\普通道具底板.tga",
    level = 2
  },
  bg6 = {
    type = "texture",
    x = 128,
    y = 597,
    w = 983,
    h = 151,
    normal_image = "UI\\活动\\通行证\\高级道具底板.tga",
    level = 2
  },
  bg7 = {
    type = "texture",
    x = 16,
    y = 360,
    w = 1095,
    h = 26,
    normal_image = "UI\\活动\\通行证\\检验条底.tga",
    level = 2
  },
  exp_bar = {
    type = "texture",
    x = 16,
    y = 360,
    w = 1095,
    h = 26,
    normal_image = "UI\\活动\\春节赠礼\\紫色经验色块.tga",
    level = 3
  },
  exp_text = {
    type = "text",
    x = 16,
    y = 360,
    w = 1095,
    h = 26,
    level = 4,
    text = "",
    color = 4293716549,
    shadow = true,
    align = "center",
    font_size = 12
  },
  info_text1 = {
    type = "text",
    x = 13,
    y = 135,
    w = 1098,
    h = 195,
    level = 4,
    text = "活动三 讨伐年兽\n开始时间:2024年1月31日\n通关N6及以上难度后,基地右侧开启活动副本传送门\n进入传送门后召唤并击败年兽可获得<年兽碎片>\nN8及以上难度通关副本可激活SSR<征讨年兽奖励>\n收集年兽碎片可获得以下奖励",
    color = 4293716549,
    shadow = true,
    align = "left",
    font_size = 12
  },
  info_text2 = {
    type = "text",
    x = 16,
    y = 554,
    w = 565,
    h = 37,
    level = 4,
    text = "激活商城道具<新春高级版>后,可额外获得以下奖励",
    color = 4293716549,
    shadow = true,
    align = "left",
    font_size = 12
  },
  info_text3 = {
    type = "text",
    x = 13,
    y = 135,
    w = 1098,
    h = 195,
    level = 4,
    text = "活动四 新春集字\n开始时间:2024年1月31日\n击败任意进攻BOSS后,全员获得随机<春节大礼包>道具\n收集道具可获得大量叠加属性\n集全<春节大礼包>后更可激活节日限定SSR<新春快乐>\n|cffa1a1a1该活动奖励<图鉴-商城道具>中查看",
    color = 4293716549,
    shadow = true,
    align = "right",
    font_size = 12
  },
  on_panel_active = function(self)
    self:refresh_panel()
  end,
  refresh_panel = function(self)
    local player = game.player.self
    local cur, max = player:get_save_balance("年兽碎片"), 600
    self.exp_bar:set_control_size(math.range(cur / max * self.bg7.w, 1, self.bg7.w), self.exp_bar.h)
    self.exp_text:set_text(string.format("%d/%d", cur, max))
    local data = XLS["活动_春节活动通用By名称"]
    for i = 1, 7 do
      local icon = self["icon" .. i]
      local xls = data["年兽碎片" .. i]
      if xls then
        icon.icon:set_normal_image(xls["图标"])
        icon.title:set_text(xls["标题"])
        if player:get_save_balance(xls["判定存档项"]) >= xls["需求数量"] and (xls["VIP道具名"] == "" or player:is_unlock_store_item(xls["VIP道具名"])) then
          icon.mask:set_normal_image("")
        else
          icon.mask:set_normal_image("UI\\活动\\七天签到\\紫色锁.tga")
        end
        local str = {}
        local j = 1
        while xls["属性名" .. j] do
          local name = xls["属性名" .. j]
          local value = xls["属性值" .. j]
          if 0 < #name then
            str[#str + 1] = game.get_attr_add_fmt(name, value)
          end
          j = j + 1
        end
        icon.tooltip_text = xls["描述"] .. "|n" .. table.concat(str, "|n")
      end
      local icon = self["iconvip" .. i]
      local xls = data["年兽碎片VIP" .. i]
      if xls then
        icon.icon:set_normal_image(xls["图标"])
        icon.title:set_text(xls["标题"])
        if player:get_save_balance(xls["判定存档项"]) >= xls["需求数量"] and (xls["VIP道具名"] == "" or player:is_unlock_store_item(xls["VIP道具名"])) then
          icon.mask:set_normal_image("")
        else
          icon.mask:set_normal_image("UI\\活动\\七天签到\\紫色锁.tga")
        end
        local str = {}
        local j = 1
        while xls["属性名" .. j] do
          local name = xls["属性名" .. j]
          local value = xls["属性值" .. j]
          if 0 < #name then
            str[#str + 1] = game.get_attr_add_fmt(name, value)
          end
          j = j + 1
        end
        icon.tooltip_text = xls["描述"] .. "|n" .. table.concat(str, "|n")
      end
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not btn then
      return
    end
    if not btn.tooltip_text then
      return
    end
    local tooltip_data = {
      title = btn.title:get_text(),
      tip = btn.tooltip_text,
      art = btn.icon.normal_image,
      icon_mask = false,
      sub_title = "|cffafafaf存档奖励"
    }
    btn:extooltip(tooltip_data, "skill_icon", "top")
  end
}
for i = 1, 7 do
  ret_data["背景板"]["讨伐年兽"]["icon" .. i] = {
    type = "button",
    x = 147 + 140.7 * (i - 1),
    y = 412,
    w = 106,
    h = 124,
    level = 3,
    normal_image = "UI\\活动\\通行证\\普通道具小底板.tga",
    title = {
      type = "text",
      x = 5,
      y = 96,
      w = 95,
      h = 23,
      text = "lv.99",
      color = 4294967295,
      align = "center",
      shadow = true,
      font_size = 11,
      level = 4
    },
    icon = {
      type = "texture",
      x = 21,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "",
      level = 1
    },
    icon_mask = {
      type = "texture",
      x = 21,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\通行证\\蓝道具框.tga",
      level = 2
    },
    mask = {
      type = "texture",
      normal_image = "",
      level = 3
    }
  }
  ret_data["背景板"]["讨伐年兽"]["iconvip" .. i] = {
    type = "button",
    x = 147 + 140.7 * (i - 1),
    y = 611,
    w = 106,
    h = 124,
    level = 3,
    normal_image = "UI\\活动\\通行证\\高级道具小底板.tga",
    title = {
      type = "text",
      x = 5,
      y = 96,
      w = 95,
      h = 23,
      text = "lv.99",
      color = 4294967295,
      align = "center",
      shadow = true,
      font_size = 11,
      level = 4
    },
    icon = {
      type = "texture",
      x = 21,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "",
      level = 1
    },
    icon_mask = {
      type = "texture",
      x = 21,
      y = 18,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\通行证\\紫色道具框.tga",
      level = 2
    },
    mask = {
      type = "texture",
      normal_image = "",
      level = 3
    }
  }
end
ret_data["背景板"]["元宵活动"] = {
  type = "panel",
  x = 183,
  y = 0,
  w = 1127,
  h = 800,
  banner = {
    type = "texture",
    x = 2,
    y = 25,
    w = 1120,
    h = 89,
    normal_image = "UI\\活动\\元宵活动\\banner.tga",
    level = 1
  },
  bg1 = {
    type = "texture",
    x = 0,
    y = 113,
    w = 1123,
    h = 660,
    normal_image = "UI\\活动\\元宵活动\\底板.tga",
    level = 1
  },
  bg2 = {
    type = "texture",
    x = 202,
    y = 615,
    w = 823,
    h = 118,
    normal_image = "core\\黑.blp",
    alpha = 0.3,
    level = 2
  },
  bg3 = {
    type = "texture",
    x = 32,
    y = 208,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\元宵活动\\花灯图标.tga",
    level = 2
  },
  bg4 = {
    type = "texture",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    normal_image = "core\\黑.blp",
    level = 2
  },
  bg5 = {
    type = "texture",
    x = 226,
    y = 298,
    w = 2,
    h = 144,
    normal_image = "UI\\活动\\元宵活动\\长线亮.tga",
    level = 2
  },
  bg6 = {
    type = "texture",
    x = 101,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\元宵活动\\短线亮.tga",
    level = 2
  },
  bg7 = {
    type = "texture",
    x = 844,
    y = 298,
    w = 2,
    h = 144,
    normal_image = "UI\\活动\\元宵活动\\长线亮.tga",
    level = 2
  },
  bg8 = {
    type = "texture",
    x = 542,
    y = 298,
    w = 2,
    h = 144,
    normal_image = "UI\\活动\\元宵活动\\长线亮.tga",
    level = 2
  },
  bg9 = {
    type = "texture",
    x = 1920,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\元宵活动\\短线亮.tga",
    level = 2
  },
  bg10 = {
    type = "texture",
    x = 701,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\元宵活动\\短线亮.tga",
    level = 2
  },
  bg11 = {
    type = "texture",
    x = 385,
    y = 298,
    w = 2,
    h = 49,
    normal_image = "UI\\活动\\元宵活动\\短线亮.tga",
    level = 2
  },
  bg12 = {
    type = "text",
    x = 25,
    y = 139,
    w = 851,
    h = 65,
    shadow = true,
    font_size = 12,
    align = "left",
    text = "活动1 : 集花灯\n击杀金币怪有概率获得花灯,获得指定数量花灯后自动激活以下奖励",
    level = 3
  },
  bg13 = {
    type = "text",
    x = 300,
    y = 625,
    w = 697,
    h = 94,
    shadow = true,
    font_size = 11,
    align = "left",
    text = "活动2 : 炫汤圆\n击杀进攻BOSS后每位玩家获得1个汤圆,炫掉汤圆可以获得随机属性或资源奖励\n炫汤圆时有几率直接获得商城道具:SSR超级汤圆",
    level = 3
  },
  bg14 = {
    type = "button",
    x = 229,
    y = 642,
    w = 64,
    h = 64,
    normal_image = "UI\\活动\\元宵活动\\超级花灯.tga",
    message_stop = true,
    on_button_mouse_enter = function(self)
      local skl = game.async_create_skill("SSR超级花灯")
      if skl then
        self:extooltip(skl, "skill_icon", "top")
      end
    end,
    level = 3
  },
  exp_bar = {
    type = "texture",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    normal_image = "UI\\活动\\元宵活动\\进度条填充.tga",
    level = 3,
    stage_pos = {
      71,
      196,
      355,
      512,
      671,
      814,
      994
    }
  },
  exp_text = {
    type = "text",
    x = 32,
    y = 272,
    w = 994,
    h = 26,
    shadow = true,
    font_size = 11,
    align = "center",
    text = "88888/88888",
    color = color(226, 216, 78, 255),
    level = 4
  },
  text_cur = {
    type = "text",
    x = 106,
    y = 212,
    w = 182,
    h = 55,
    text = "99999",
    font_size = 12,
    shadow = true,
    align = "bottomleft",
    level = 5,
    color = color(106, 206, 189, 255)
  },
  text_req1 = {
    type = "text",
    x = 44,
    y = 453,
    w = 116,
    h = 32,
    text = "1000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req2 = {
    type = "text",
    x = 170,
    y = 541,
    w = 116,
    h = 32,
    text = "2000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req3 = {
    type = "text",
    x = 328,
    y = 453,
    w = 116,
    h = 32,
    text = "3000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req4 = {
    type = "text",
    x = 486,
    y = 541,
    w = 116,
    h = 32,
    text = "4000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req5 = {
    type = "text",
    x = 644,
    y = 453,
    w = 116,
    h = 32,
    text = "5000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req6 = {
    type = "text",
    x = 787,
    y = 541,
    w = 116,
    h = 32,
    text = "6000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  text_req7 = {
    type = "text",
    x = 968,
    y = 488,
    w = 116,
    h = 32,
    text = "7000领取",
    color = color(209, 169, 82, 255),
    font_size = 11,
    shadow = true,
    align = "center",
    level = 5
  },
  reward_btn1 = {
    type = "texture",
    x = 42,
    y = 336,
    w = 118,
    h = 165,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 32,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\花灯图标暗.tga",
      action = "show_tip",
      reward_id = 1
    }
  },
  reward_btn2 = {
    type = "texture",
    x = 168,
    y = 431,
    w = 118,
    h = 165,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 32,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\花灯图标暗.tga",
      action = "show_tip",
      reward_id = 2
    }
  },
  reward_btn3 = {
    type = "texture",
    x = 326,
    y = 336,
    w = 118,
    h = 165,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 32,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\花灯图标暗.tga",
      action = "show_tip",
      reward_id = 3
    }
  },
  reward_btn4 = {
    type = "texture",
    x = 484,
    y = 431,
    w = 118,
    h = 165,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 32,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\花灯图标暗.tga",
      action = "show_tip",
      reward_id = 4
    }
  },
  reward_btn5 = {
    type = "texture",
    x = 642,
    y = 336,
    w = 118,
    h = 165,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 32,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\花灯图标暗.tga",
      action = "show_tip",
      reward_id = 5
    }
  },
  reward_btn6 = {
    type = "texture",
    x = 787,
    y = 431,
    w = 118,
    h = 165,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 27,
      y = 32,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\花灯图标暗.tga",
      action = "show_tip",
      reward_id = 6
    }
  },
  reward_btn7 = {
    type = "texture",
    x = 944,
    y = 336,
    w = 165,
    h = 231,
    normal_image = "UI\\活动\\元宵活动\\大花灯暗.tga",
    level = 3,
    icon = {
      type = "button",
      x = 51,
      y = 50,
      w = 64,
      h = 64,
      normal_image = "UI\\活动\\元宵活动\\超级花灯暗.tga",
      action = "show_tip",
      reward_id = 7
    }
  },
  on_panel_active = function(self)
    local list = game.player.self:event_dispatch("玩家-获取元宵活动花灯奖励列表", game.player.self)
    if list then
      self.text_cur:set_text(tostring(list.cur_count))
      local stage = 0
      local pc = 0
      local nc, maxc
      for i = 1, #list do
        local data = list[i]
        local icon = self["reward_btn" .. i]
        if data.enable then
          stage = i
          pc = data.require_score
        else
          nc = nc or data.require_score
        end
        maxc = data.require_score
        if icon and data.enable then
          icon:set_normal_image("UI\\活动\\元宵活动\\大花灯亮选中.tga")
          if i == 7 then
            icon.icon:set_normal_image("UI\\活动\\元宵活动\\超级花灯.tga")
          else
            icon.icon:set_normal_image("UI\\活动\\元宵活动\\花灯图标.tga")
          end
        end
        local text = self["text_req" .. i]
        if text then
          text:set_text(data.require_score .. "领取")
        end
      end
      if stage == #list then
        self.exp_bar:set_control_size(self.exp_bar.stage_pos[stage], self.exp_bar.h)
      else
        local rate = (list.cur_count - pc) / (nc - pc)
        local w = 0
        w = self.exp_bar.stage_pos[stage] or 0
        local nw = self.exp_bar.stage_pos[stage + 1]
        w = w + (nw - w) * rate
        self.exp_bar:set_control_size(math.range(w, 1, self.exp_bar.stage_pos[#self.exp_bar.stage_pos]), self.exp_bar.h)
      end
      self.exp_text:set_text(string.format("%d / %d", list.cur_count, maxc))
    end
  end,
  on_button_mouse_enter = function(self, btn)
    if not btn then
      return
    end
    if btn.action == "show_tip" and btn.reward_id then
      local list = game.player.self:event_dispatch("玩家-获取元宵活动花灯奖励列表", game.player.self)
      local data = list[btn.reward_id]
      if not data then
        return
      end
      local tip
      if data.loot then
        local loot = game.loot.get(data.loot)
        tip = loot and loot:get_loots_info()
      else
        tip = data.tip
      end
      local tooltip_data = {
        title = data.title,
        tip = tip,
        art = data.art,
        icon_mask = false,
        sub_title = "|cffafafaf元宵活动"
      }
      btn:extooltip(tooltip_data, "skill_icon", "top")
    end
  end
}
return ret_data
