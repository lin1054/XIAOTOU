
local tween = util.tween
local client = require("ui.client.util")
local ret_data
local msgcd = -1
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
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:97")(16, function(timer)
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
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:139")(16, function(timer)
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
  ["进度条"] = {
    type = "texture",
    x = 190,
    y = 70,
    w = 1112,
    h = 35,
    normal_image = "UI\\存档图鉴\\经验框.tga",
    bar = {
      type = "panel",
      w = 556.0,
      h = 31,
      y = 2,
      _view_port_flag = true,
      show_bar = {
        type = "texture",
        x = 3,
        w = 1110,
        h = 32,
        normal_image = "UI\\存档图鉴\\经验颜色.tga",
        level = 2
      },
      level = 1
    },
    text = {
      type = "text",
      text = "已解锁15/30",
      color = 4294108097,
      font_size_auto = 12,
      align = "center",
      level = 5
    }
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
        return ret_data["技能图标"].h
      end
      return self.scroll_data_showing[#self.scroll_data_showing].y + ret_data["技能图标"].h * 1.6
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
        self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:313")(16, function()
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
        if not showing_data[data] and data.y + ret_data["技能图标"].h >= self.scroll_y and data.y <= self.scroll_y + self.h then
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
            local controldata = table.clone(ret_data["技能图标"])
            controldata.parent = self
            control = class[ret_data["技能图标"].type]:builder(controldata)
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
  },
  ["通关积分兑换TAB"] = {
    type = "panel",
    _type = "tooltip_backdrop2",
    x = 185,
    y = 127,
    w = 345,
    h = 626,
    icon = {
      type = "button",
      x = 20,
      y = 20,
      w = 72,
      h = 72,
      normal_image = "UI\\存档图鉴\\道具框.tga",
      art = {
        type = "texture",
        x = 4,
        y = 4,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\blend\\5星.blp"
      }
    },
    title = {
      type = "text",
      align = "left",
      shadow = true,
      font_size = 13,
      text = "",
      x = 100,
      y = 20,
      w = 240,
      h = 72
    },
    tip = {
      type = "text",
      align = "auto_newline",
      shadow = true,
      font_size = 11,
      text = "在右侧列表选择要兑换的道具|n消耗通关积分兑换该道具|n大幅提升存档属性",
      x = 10,
      y = 100,
      w = 325,
      h = 350
    },
    cost_tip = {
      type = "text",
      align = "center",
      shadow = true,
      font_size = 11,
      text = "兑换消耗<通关积分>",
      x = 50,
      y = 461,
      w = 290,
      h = 65
    },
    tag1 = {
      type = "button",
      normal_image = "UI\\控制台底板\\资源.tga",
      x = 10,
      y = 531,
      w = 140,
      h = 40,
      resource_name = "通关积分",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("通关积分"),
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
    confirm_btn = {
      type = "button",
      action = "confirm",
      x = 193.5,
      y = 528,
      w = 118,
      h = 58,
      normal_image = "UI\\存档图鉴\\魔女灌注\\兑换.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\兑换亮.tga"
    },
    extra_text = {
      type = "text",
      align = "top",
      shadow = true,
      font_size = 11,
      text = "",
      x = 160,
      y = 591,
      w = 175,
      h = 30
    },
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
    end,
    on_button_mousedown = function(self, btn)
      if not btn or not btn.action then
        return
      end
      if btn.action == "confirm" then
        local skl = self.choose_skl
        if not skl then
          return
        end
        if not skl._is_async and skl.level >= skl.max_level then
          UI.popup("无剩余兑换次数")
          return
        end
        local can_upgrade = game.player.self:get_save_balance("通关积分") >= skl.score_cost
        if not can_upgrade then
          UI.popup("积分不足,无法兑换")
          return
        end
        client.send_message({
          type = "通关积分",
          func_name = "upgrade_timer",
          params = {
            skl.name,
            game.config.admin and ui.is_holding("K")
          }
        })
        self.stop_upgrade_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:615")(10, function()
          local x, y = ui.get_mouse_pos()
          if not btn:point_in_rect(x, y) then
            self.stop_upgrade_timer:remove()
          end
        end)
        
        function self.stop_upgrade_timer.on_remove()
          self.stop_upgrade_timer = nil
          client.send_message({
            type = "通关积分",
            func_name = "upgrade_timer",
            params = {
              skl.name,
              game.config.admin and ui.is_holding("K"),
              true
            }
          })
        end
      end
    end,
    on_button_mouseup = function(self, btn)
      if not btn or not btn.action then
        return
      end
      if btn.action == "confirm" and self.stop_upgrade_timer then
        self.stop_upgrade_timer:remove()
      end
    end,
    on_panel_active = function(self)
      if not self.choose_skl then
        local name = "通关积分_破碎徽章"
        local open_level = game.config["通关积分开放至难度"] or 99
        for i = 1, #XLS["存档_通关积分"] do
          local data = XLS["存档_通关积分"][i]
          if data["所属难度"] and open_level >= data["所属难度"] then
            local skl = game.player.self.hero:find_skill(data["名称"], "通关积分")
            if not skl or skl.level < skl.max_level then
              name = data["名称"]
              break
            end
          end
        end
        self:event_notify("on_set_active_skill", name)
      end
    end,
    on_set_active_skill = function(self, name)
      local skl = game.player.self.hero:find_skill(name, "通关积分")
      skl = skl or game.async_create_skill(name)
      self.choose_skl = skl
      self:event_notify("refresh_panel")
    end,
    refresh_panel = function(self)
      local player = game.player.self
      for i = 1, 2 do
        local tag = self["tag" .. i]
        if tag then
          local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
          tag.value:set_text(value)
        end
      end
      local skl = self.choose_skl
      if skl and skl._is_async then
        self.choose_skl = player.hero:find_skill(skl.name, "通关积分") or self.choose_skl
        skl = self.choose_skl
      end
      if skl then
        self.icon.art:set_normal_image(skl:get_ui_art())
        self.title:set_text(skl:get_title())
        self.tip:set_text(skl:get_tip())
        local cost_str = {}
        local can_upgrade = true
        local lnidata = game.data.skill[skl.name]
        local level = player:get_save_balance(lnidata.bind_save)
        local need = lnidata.score_cost
        if 1 < lnidata.max_level then
          need = lnidata.score_cost[level + 1] or lnidata.score_cost[#lnidata.score_cost]
        end
        local name = "通关积分"
        if need and 0 < need then
          local have = player:get_save_balance(name)
          local rname, nrv = game.get_attr_val_fmt(name, need)
          local _, hrv = game.get_attr_val_fmt(name, have)
          if need <= have then
            cost_str[#cost_str + 1] = rname .. ":|cff00ff00" .. nrv .. "/" .. hrv .. "|r"
          else
            cost_str[#cost_str + 1] = rname .. ":|cffcc3737" .. nrv .. "/" .. hrv .. "|r"
            can_upgrade = false
          end
        end
        cost_str = table.concat(cost_str, "|n    ")
        self.cost_tip:set_text("兑换需求:|n    " .. cost_str)
        if not can_upgrade then
          self.extra_text:set_text("|cffb14545兑换需求不足")
        else
          local v = 0
          if skl._is_async then
            v = skl.max_level
          else
            v = skl.max_level - skl.level
          end
          self.extra_text:set_text(string.format("剩余兑换:%d次", v))
        end
      end
    end
  },
  ["副本套装强化TAB"] = {
    type = "panel",
    _type = "tooltip_backdrop2",
    x = 185,
    y = 127,
    w = 345,
    h = 626,
    icon = {
      type = "button",
      x = 20,
      y = 20,
      w = 72,
      h = 72,
      normal_image = "UI\\存档图鉴\\道具框.tga",
      art = {
        type = "texture",
        x = 4,
        y = 4,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\blend\\5星.blp"
      }
    },
    title = {
      type = "text",
      align = "left",
      shadow = true,
      font_size = 13,
      text = "",
      x = 100,
      y = 20,
      w = 240,
      h = 72
    },
    tip = {
      type = "text",
      align = "auto_newline",
      shadow = true,
      font_size = 11,
      text = "在右侧列表选中<套装核心>|n可以消耗存档资源强化提升等级|n高等级套装核心可以大幅提升存档套装的属性",
      x = 10,
      y = 100,
      w = 325,
      h = 350
    },
    cost_tip = {
      type = "text",
      align = "center",
      shadow = true,
      font_size = 11,
      text = "强化消耗<物理魔尘>和<法术魔尘>",
      x = 50,
      y = 461,
      w = 290,
      h = 65
    },
    tag1 = {
      type = "button",
      normal_image = "UI\\控制台底板\\资源.tga",
      x = 10,
      y = 531,
      w = 140,
      h = 40,
      resource_name = "物理魔尘",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("物理魔尘"),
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
      x = 10,
      y = 576,
      w = 140,
      h = 40,
      resource_name = "法术魔尘",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("法术魔尘"),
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
    confirm_btn = {
      type = "button",
      action = "confirm",
      x = 193.5,
      y = 528,
      w = 118,
      h = 58,
      normal_image = "UI\\存档图鉴\\魔女灌注\\强化.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\强化亮.tga"
    },
    extra_text = {
      type = "text",
      align = "top",
      shadow = true,
      font_size = 11,
      text = "",
      x = 160,
      y = 591,
      w = 175,
      h = 30
    },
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
    end,
    on_button_mousedown = function(self, btn)
      if not btn or not btn.action then
        return
      end
      if btn.action == "confirm" then
        local skl = self.choose_skl
        if not skl then
          return
        end
        if skl.level >= skl.max_level then
          UI.popup("无法升级")
          return
        end
        local can_upgrade = true
        local i = 1
        while skl["强化材料名" .. i] do
          local need = skl._is_async and skl["解锁数量" .. i] or skl["材料数量" .. i]
          local name = skl["强化材料名" .. i]
          if need and 0 < need then
            local have = game.player.self:get_save_balance(skl["强化材料名" .. i])
            if need <= have then
            else
              can_upgrade = false
            end
          end
          i = i + 1
        end
        if not can_upgrade then
          UI.popup("强化素材不足")
          return
        end
        client.send_message({
          type = "副本套装",
          func_name = "upgrade_timer",
          params = {
            skl.name,
            game.config.admin and ui.is_holding("K")
          }
        })
        self.stop_upgrade_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:933")(10, function()
          local x, y = ui.get_mouse_pos()
          if not btn:point_in_rect(x, y) then
            self.stop_upgrade_timer:remove()
          end
        end)
        
        function self.stop_upgrade_timer.on_remove()
          self.stop_upgrade_timer = nil
          client.send_message({
            type = "副本套装",
            func_name = "upgrade_timer",
            params = {
              skl.name,
              game.config.admin and ui.is_holding("K"),
              true
            }
          })
        end
      end
    end,
    on_button_mouseup = function(self, btn)
      if not btn or not btn.action then
        return
      end
      if btn.action == "confirm" and self.stop_upgrade_timer then
        self.stop_upgrade_timer:remove()
      end
    end,
    on_panel_active = function(self)
      if not self.choose_skl then
        local name = "N3核心"
        for i = 1, #XLS["存档_套装核心"] do
          local data = XLS["存档_套装核心"][i]
          if data["所属难度"] <= (game.config["套装核心开放至难度"] or 99) then
            local skl = game.player.self.hero:find_skill(data["名称"], "副本套装")
            if not skl or skl.level < skl.max_level then
              name = data["名称"]
              break
            end
          end
        end
        self:event_notify("on_set_active_skill", name)
      end
    end,
    on_set_active_skill = function(self, name)
      local skl = game.player.self.hero:find_skill(name, "副本套装")
      skl = skl or game.async_create_skill(name)
      self.choose_skl = skl
      self:event_notify("refresh_panel")
    end,
    refresh_panel = function(self)
      local player = game.player.self
      for i = 1, 2 do
        local tag = self["tag" .. i]
        if tag then
          local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
          tag.value:set_text(value)
        end
      end
      local skl = self.choose_skl
      if skl and skl._is_async then
        self.choose_skl = player.hero:find_skill(skl.name, "副本套装") or self.choose_skl
        skl = self.choose_skl
      end
      if skl then
        self.icon.art:set_normal_image(skl:get_ui_art())
        self.title:set_text(skl:get_title())
        local tip = {
          "|cff969696可升至:|cffffffffLv." .. skl.max_level,
          skl:get_tip()
        }
        self.tip:set_text(table.concat(tip, "|n"))
        local cost_str = {}
        local can_upgrade = true
        local i = 1
        while skl["强化材料名" .. i] do
          local need = skl._is_async and skl["解锁数量" .. i] or skl["材料数量" .. i]
          local name = skl["强化材料名" .. i]
          if need and 0 < need then
            local have = player:get_save_balance(skl["强化材料名" .. i])
            local rname, nrv = game.get_attr_val_fmt(name, need)
            local _, hrv = game.get_attr_val_fmt(name, have)
            if need <= have then
              cost_str[#cost_str + 1] = rname .. ":|cff00ff00" .. nrv .. "/" .. hrv .. "|r"
            else
              cost_str[#cost_str + 1] = rname .. ":|cffcc3737" .. nrv .. "/" .. hrv .. "|r"
              can_upgrade = false
            end
          end
          i = i + 1
        end
        cost_str = table.concat(cost_str, "|n    ")
        self.cost_tip:set_text((skl._is_async and "解锁" or "强化") .. "素材:|n    " .. cost_str)
        if not can_upgrade then
          self.extra_text:set_text("|cffb14545强化素材不足")
        else
          self.extra_text:set_text(string.format("成功率：%.1f%%", 100))
        end
      end
    end
  },
  ["魔女装备"] = {
    type = "panel",
    x = 185,
    y = 0,
    w = 1121,
    h = 800
  },
  ["魔女灌注"] = {
    type = "panel",
    x = 185,
    y = 117,
    w = 1121,
    h = 646,
    bg_model = {
      x = 0,
      y = 0,
      w = 600,
      h = 600,
      type = "model2",
      model = "UI\\effect\\aura.mdx",
      level = 1,
      panimation = "Stand",
      point = {
        0,
        0,
        0
      },
      camera_source = {
        1,
        0,
        300
      },
      camera_target = {
        0,
        0,
        0
      }
    },
    icon1 = {
      slot = "魔能灌注",
      skl_name = "存档_魔女核心",
      type = "button",
      x = 256.5,
      y = 256.5,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\魔女魔能核心.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    icon2 = {
      slot = "魔能灌注",
      skl_name = "存档_力量魔能灌注",
      type = "button",
      x = 156.5,
      y = 83.30000000000001,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\力量魔能灌注.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    icon3 = {
      slot = "魔能灌注",
      skl_name = "存档_敏捷魔能灌注",
      type = "button",
      x = 356.5,
      y = 83.30000000000001,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\敏捷魔能灌注.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    icon4 = {
      slot = "魔能灌注",
      skl_name = "存档_智力魔能灌注",
      type = "button",
      x = 56.5,
      y = 256.5,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\智力魔能灌注.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    icon5 = {
      slot = "魔能灌注",
      skl_name = "存档_生命魔能灌注",
      type = "button",
      x = 456.5,
      y = 256.5,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\生命魔能灌注.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    icon6 = {
      slot = "魔能灌注",
      skl_name = "存档_护甲魔能灌注",
      type = "button",
      x = 156.5,
      y = 429.7,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\护甲魔能灌注.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    icon7 = {
      slot = "魔能灌注",
      skl_name = "存档_主属性魔能灌注",
      type = "button",
      x = 356.5,
      y = 429.7,
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女灌注\\道具框.tga",
      hover_image = "UI\\存档图鉴\\魔女灌注\\道具框选中.tga",
      art = {
        type = "texture",
        x = 11,
        y = 12,
        w = 64,
        h = 64,
        normal_image = "UI\\ICONS\\存档\\各种材料\\主属性魔能灌注.blp"
      },
      level = 2,
      action = "select_skl",
      text = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 13,
        text = "lv.1",
        x = 0,
        y = 74,
        w = 72,
        h = 25
      }
    },
    tag1 = {
      type = "button",
      normal_image = "UI\\控制台底板\\资源.tga",
      x = 350,
      y = -50,
      w = 140,
      h = 40,
      resource_name = "力量魔能精华",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("力量魔能精华"),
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
      x = 500,
      y = -50,
      w = 140,
      h = 40,
      resource_name = "敏捷魔能精华",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("敏捷魔能精华"),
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
    tag3 = {
      type = "button",
      normal_image = "UI\\控制台底板\\资源.tga",
      x = 650,
      y = -50,
      w = 140,
      h = 40,
      resource_name = "智力魔能精华",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("智力魔能精华"),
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
    tag4 = {
      type = "button",
      normal_image = "UI\\控制台底板\\资源.tga",
      x = 800,
      y = -50,
      w = 140,
      h = 40,
      resource_name = "魔能粉尘",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("魔能粉尘"),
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
    tag5 = {
      type = "button",
      normal_image = "UI\\控制台底板\\资源.tga",
      x = 950,
      y = -50,
      w = 140,
      h = 40,
      resource_name = "魔能碎片",
      action = "add_resource",
      icon = {
        type = "texture",
        normal_image = game.get_resource_art("魔能碎片"),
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
    panel1 = {
      type = "panel",
      w = 442,
      h = 424,
      normal_image = "UI\\存档图鉴\\魔女灌注\\右大.tga",
      x = 669,
      y = 0,
      icon = {
        type = "button",
        x = 185,
        y = 15,
        w = 72,
        h = 72,
        normal_image = "UI\\存档图鉴\\道具框.tga",
        art = {
          type = "texture",
          x = 4,
          y = 4,
          w = 64,
          h = 64,
          normal_image = "core\\红.blp"
        }
      },
      title = {
        type = "text",
        align = "center",
        shadow = true,
        font_size = 13,
        text = "标题文本",
        x = 124,
        y = 91,
        w = 194,
        h = 31
      },
      text1 = {
        type = "text",
        align = "topright",
        shadow = true,
        font_size = 11,
        text = "描述1|n描述11111",
        x = 17,
        y = 122,
        w = 167,
        h = 314
      },
      text2 = {
        type = "text",
        align = "topleft",
        shadow = true,
        font_size = 11,
        text = "描述2|n描述22222",
        x = 258,
        y = 122,
        w = 167,
        h = 314
      },
      text3 = {
        type = "text",
        align = "top",
        shadow = true,
        font_size = 11,
        text = "描述3|n描述33333333",
        x = 137,
        y = 122,
        w = 167,
        h = 314,
        is_show = false
      },
      arrow = {
        type = "texture",
        normal_image = "UI\\存档图鉴\\魔女灌注\\大箭头.tga",
        x = 189,
        y = 122,
        w = 64,
        h = 44
      }
    },
    panel2 = {
      type = "panel",
      w = 442,
      h = 190,
      normal_image = "UI\\存档图鉴\\魔女灌注\\右小.tga",
      x = 669,
      y = 429,
      extra_text = {
        type = "text",
        align = "left",
        shadow = true,
        font_size = 11,
        text = "额外文本",
        x = 290,
        y = 136,
        w = 137,
        h = 44
      },
      text = {
        type = "text",
        align = "center",
        shadow = true,
        font_size = 11,
        text = "升级消耗显示",
        x = 0,
        y = 0,
        h = 160
      },
      confirm_btn = {
        type = "button",
        action = "confirm",
        x = 162,
        y = 129,
        w = 118,
        h = 58,
        normal_image = "UI\\存档图鉴\\魔女灌注\\强化.tga",
        hover_image = "UI\\存档图鉴\\魔女灌注\\强化亮.tga"
      },
      help_btn = {
        type = "button",
        x = 105,
        y = 139,
        w = 39,
        h = 39,
        normal_image = "UI\\存档图鉴\\魔女灌注\\！.tga",
        hover_image = "UI\\存档图鉴\\魔女灌注\\！亮.tga",
        action = "get_result",
        on_button_mouse_enter = function(self)
          self:only_tip("|cffffff00按住强化按钮即可连续强化|n|cff00ff00每强化至|cff00ffff10|cff00ff00级，则成功率重置为|cff00ffff100%|cff00ff00成功！" .. (game.config.admin and "|n[点击预言本次强化结果]" or ""), "top")
        end
      }
    },
    on_panel_active = function(self)
      self:refresh_panel()
      if not self.choose_skl then
        self:event_notify("on_button_clicked", self.icon2)
      end
    end,
    refresh_panel = function(self)
      local player = game.player.self
      for i = 1, 5 do
        local tag = self["tag" .. i]
        if tag then
          local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
          tag.value:set_text(value)
        end
      end
      local hero = player.hero
      if hero then
        for i = 1, 7 do
          local icon = self["icon" .. i]
          if icon then
            local skl = hero:find_skill(icon.skl_name, icon.slot)
            if skl then
              icon.art:set_normal_image(skl:get_ui_art())
              icon.text:set_text("lv." .. skl.level)
            else
              icon.art:set_normal_image("")
              icon.text:set_text("")
            end
          end
        end
      end
      local skl = self.choose_skl
      if skl then
        self.panel1.icon.art:set_normal_image(skl:get_ui_art())
        if skl.name == "存档_魔女核心" or skl.level >= skl.max_level then
          self.panel1.title:set_text(skl:get_title())
          self.panel1.text3:set_text(skl:get_tip())
          self.panel1.text1:hide()
          self.panel1.text2:hide()
          self.panel1.text3:show()
          self.panel1.arrow:hide()
          self.panel2.text:set_text("|cff00ff00周围的魔能灌注每全部升|cff00ffff5|cff00ff00级，魔女核心自动升|cff00ffff1|cff00ff00级")
          self.panel2.extra_text:set_text("")
          self.panel2.confirm_btn:set_enable(false, true)
        else
          local async_skl = game.async_create_skill(skl.name, {
            level = skl.level + 1
          })
          self.panel1.title:set_text(skl:get_title())
          self.panel1.text1:set_text(skl:get_tip())
          self.panel1.text2:set_text(async_skl and async_skl:get_tip() or "下一级数据获取失败")
          self.panel1.text1:show()
          self.panel1.text2:show()
          self.panel1.text3:hide()
          self.panel1.arrow:show()
          local can_upgrade = true
          local cost_str = {}
          for _, name in ipairs({
            "力量魔能精华",
            "敏捷魔能精华",
            "智力魔能精华",
            "魔能粉尘",
            "魔能碎片"
          }) do
            local need = skl["cost_" .. name]
            if 0 < need then
              local have = game.player.self:get_save_balance(name)
              local rname, nrv = game.get_attr_val_fmt(name, need)
              local _, hrv = game.get_attr_val_fmt(name, have)
              if need <= have then
                cost_str[#cost_str + 1] = rname .. ":|cff00ff00" .. nrv .. "/" .. hrv .. "|r"
              else
                cost_str[#cost_str + 1] = rname .. ":|cffcc3737" .. nrv .. "/" .. hrv .. "|r"
                can_upgrade = false
              end
            end
          end
          cost_str = table.concat(cost_str, "|n    ")
          self.panel2.text:set_text("强化素材:|n    " .. cost_str)
          if not can_upgrade then
            self.panel2.extra_text:set_text("|cffb14545强化素材不足")
          else
            local ex = game.player.self:get_data("魔能灌注额外成功率", 0)
            if ex == 0 then
              self.panel2.extra_text:set_text(string.format("成功率：%.1f%%", skl.success_chance))
            else
              self.panel2.extra_text:set_text(string.format("成功率：%.1f%%(+%.1f%%)", skl.success_chance, ex))
            end
          end
        end
      end
    end,
    on_button_mouse_enter = function(self, btn)
      if not btn then
        return
      end
      local hero = game.player.self.hero
      if btn.slot and btn.skl_name and hero then
        local skl = hero:find_skill(btn.skl_name, btn.slot)
        if not skl then
          return
        end
        btn:extooltip(skl, "skill", "right")
      elseif btn.resource_name then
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
      elseif btn.action == "get_result" then
        if not game.config.admin then
          return
        end
        for i = 2, 7 do
          local icon = self["icon" .. i]
          local flag = game.player.self:event_dispatch("玩家-模拟魔能灌注强化", game.player.self, (icon.skl_name:gsub("^存档_", "")))
          icon.text:set_text(flag and "|cff00ff00成功!" or "|cffcc3737失败")
        end
      elseif btn.action == "select_skl" then
        local hero = game.player.self.hero
        if btn.slot and btn.skl_name and hero then
          local skl = hero:find_skill(btn.skl_name, btn.slot)
          if not skl then
            return
          end
          for i = 1, 7 do
            local icon = self["icon" .. i]
            icon:set_normal_image((icon.hover_image:gsub("选中", "")))
          end
          btn:set_normal_image(btn.hover_image)
          self.choose_skl = skl
          self.panel1.icon.art:set_normal_image(skl:get_ui_art())
          if btn.skl_name == "存档_魔女核心" or skl.level >= skl.max_level or skl.level >= game.config["魔能灌注开放至等级"] then
            self.panel1.title:set_text(skl:get_title())
            self.panel1.text3:set_text(skl:get_tip())
            self.panel1.text1:hide()
            self.panel1.text2:hide()
            self.panel1.text3:show()
            self.panel1.arrow:hide()
            self.panel2.text:set_text("不可升级")
            self.panel2.extra_text:set_text("")
            self.panel2.confirm_btn:set_enable(false, true)
          else
            local async_skl = game.async_create_skill(btn.skl_name, {
              level = skl.level + 1
            })
            self.panel1.title:set_text(skl:get_title())
            self.panel1.text1:set_text(skl:get_tip())
            self.panel1.text2:set_text(async_skl and async_skl:get_tip() or "下一级数据获取失败")
            self.panel1.text1:show()
            self.panel1.text2:show()
            self.panel1.text3:hide()
            self.panel1.arrow:show()
            local can_upgrade = true
            local cost_str = {}
            for _, name in ipairs({
              "力量魔能精华",
              "敏捷魔能精华",
              "智力魔能精华",
              "魔能粉尘",
              "魔能碎片"
            }) do
              local need = skl["cost_" .. name]
              if 0 < need then
                local have = game.player.self:get_save_balance(name)
                local rname, nrv = game.get_attr_val_fmt(name, need)
                local _, hrv = game.get_attr_val_fmt(name, have)
                if need <= have then
                  cost_str[#cost_str + 1] = rname .. ":|cff00ff00" .. nrv .. "/" .. hrv .. "|r"
                else
                  cost_str[#cost_str + 1] = rname .. ":|cffcc3737" .. nrv .. "/" .. hrv .. "|r"
                  can_upgrade = false
                end
              end
            end
            cost_str = table.concat(cost_str, "|n    ")
            self.panel2.text:set_text("强化素材:|n    " .. cost_str)
            if not can_upgrade then
              self.panel2.extra_text:set_text("|cffb14545强化素材不足")
            else
              local ex = game.player.self:get_data("魔能灌注额外成功率", 0)
              if ex == 0 then
                self.panel2.extra_text:set_text(string.format("成功率：%.1f%%", skl.success_chance))
              else
                self.panel2.extra_text:set_text(string.format("成功率：%.1f%%(+%.1f%%)", skl.success_chance, ex))
              end
            end
          end
        end
      end
    end,
    on_button_mousedown = function(self, btn)
      if not btn or not btn.action then
        return
      end
      if btn.action == "confirm" then
        local skl = self.choose_skl
        if not skl then
          return
        end
        if skl.name == "存档_魔女核心" or skl.level >= skl.max_level or skl.level >= game.config["魔能灌注开放至等级"] then
          UI.popup("无法升级")
          return
        end
        local can_upgrade = true
        for _, name in ipairs({
          "力量魔能精华",
          "敏捷魔能精华",
          "智力魔能精华",
          "魔能粉尘",
          "魔能碎片"
        }) do
          local need = skl["cost_" .. name]
          if 0 < need then
            local have = game.player.self:get_save_balance(name)
            if need > have then
              can_upgrade = false
              break
            end
          end
        end
        if not can_upgrade then
          UI.popup("强化素材不足")
          return
        end
        client.send_message({
          type = "魔女灌注",
          func_name = "upgrade_timer",
          params = {
            skl.name:gsub("^存档_", ""),
            game.config.admin and ui.is_holding("K")
          }
        })
        self.stop_upgrade_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:1795")(10, function()
          local x, y = ui.get_mouse_pos()
          if not btn:point_in_rect(x, y) then
            self.stop_upgrade_timer:remove()
          end
        end)
        
        function self.stop_upgrade_timer.on_remove()
          self.stop_upgrade_timer = nil
          client.send_message({
            type = "魔女灌注",
            func_name = "upgrade_timer",
            params = {
              skl.name:gsub("^存档_", ""),
              game.config.admin and ui.is_holding("K"),
              true
            }
          })
        end
      end
    end,
    on_button_mouseup = function(self, btn)
      if not btn or not btn.action then
        return
      end
      if btn.action == "confirm" and self.stop_upgrade_timer then
        self.stop_upgrade_timer:remove()
      end
    end
  }
}
ret_data["技能图标"] = {
  type = "button",
  w = 77,
  h = 110,
  level = 2,
  bg = {
    type = "texture",
    w = 77,
    h = 78,
    normal_image = "UI\\存档图鉴\\道具框.tga",
    normal_image_on_active = "UI\\存档图鉴\\道具框.tga",
    normal_image_on_inactive = "UI\\存档图鉴\\道具框黑白.tga",
    level = 1
  },
  text = {
    type = "text",
    text = "111名字111",
    color = 4294967295,
    disabled_color = 4283386431,
    enabled_color = 4294967295,
    font_size_auto = 10,
    align = "center",
    px = 0,
    py = 0.8,
    h = 22,
    level = 4
  },
  icon = {
    type = "texture",
    px = 0.07792207792207792,
    py = 0.0641025641025641,
    w = 64,
    h = 64,
    normal_image = "",
    level = 2
  },
  sub_text = {
    type = "text",
    text = "",
    color = 4294967295,
    disabled_color = 4283386431,
    enabled_color = 4294967295,
    font_size_auto = 9,
    align = "bottom",
    shadow = true,
    px = 0.07792207792207792,
    py = 0.0641025641025641,
    w = 64,
    h = 64,
    level = 5
  },
  mask_icon = {
    type = "texture",
    px = 0.07792207792207792,
    py = 0.0641025641025641,
    w = 64,
    h = 64,
    normal_image = "",
    level = 3,
    is_show = false,
    alpha = 1
  },
  lock_icon = {
    type = "texture",
    px = 0.07792207792207792,
    py = 0.0641025641025641,
    w = 64,
    h = 64,
    normal_image = "UI\\存档图鉴\\锁.tga",
    level = 4,
    is_show = true,
    alpha = 0.75
  },
  message_stop = true,
  clone_data = function(self, data)
    if not data then
      self.mirror_data = nil
      self:set_position(0, 0)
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
    if data.on_icon_refresh and data:on_icon_refresh(self) then
      return
    end
    self.icon:set_normal_image(data.icon.normal_image)
    self.text:set_text(data.text.text)
    if data.mask_image then
      self.mask_icon:set_normal_image(data.mask_image)
      self.mask_icon:show()
    else
      self.mask_icon:hide()
    end
    if data.stext then
      self.sub_text:set_text(data.stext)
      self.sub_text:show()
    else
      self.sub_text:hide()
    end
    if data.lock_icon.is_show then
      self.lock_icon:show()
    else
      self.lock_icon:hide()
    end
  end,
  on_button_mouse_enter = function(self)
    if self.showing_ani_timer then
      return
    end
    if self.parent.high_light_mask then
      self.parent.high_light_mask:show()
      self.parent.high_light_mask:set_position(self.x - (self.parent.high_light_mask.w - self.bg.w) / 2, self.y - (self.parent.high_light_mask.h - self.bg.h) / 2)
    end
    local player = game.player.self
    local data = self.mirror_data or {}
    if data.on_icon_tooltip and data:on_icon_tooltip(self) then
      return
    end
    if data.hero_skill then
      local skl = player.hero and player.hero:find_skill(data.hero_skill, data.hero_skill_slot)
      if skl then
        self:extooltip(skl, "skill_icon", "top")
      end
    elseif data["地图等级数据"] then
      local cfg = data["地图等级数据"]
      local loot = game.loot.get(cfg["收获品"])
      local loot_tip = loot and loot:get_tip()
      local tooltip_data = {
        title = cfg["标题"],
        tip = cfg["描述"],
        art = cfg["图标"],
        icon_mask = false,
        sub_title = "|cffafafaf地图等级奖励"
      }
      self:extooltip(tooltip_data, "skill_icon", "top")
    elseif data["存档装备数据"] then
      local cfg = data["存档装备数据"]
      local skl = player.hero and player.hero:find_skill(cfg["名称"], "存档装备")
      local unlock = true
      if not skl then
        unlock = false
        skl = game.async_create_skill(cfg["名称"], {level = 1, max_level = 1})
      end
      if skl then
        local tip = {
          skl:get_tip(),
          S("隔断")
        }
        if unlock then
          tip[#tip + 1] = "|cff969696装备存档等级:|cffffffff" .. player:get_save_balance(cfg["关联数据项"])
          if skl.extra_max_level then
            tip[#tip + 1] = "|cff969696最大生效等级:|cffffffff" .. skl.max_level .. "|cff92f07a (+" .. skl.extra_max_level .. ")"
          else
            tip[#tip + 1] = "|cff969696最大生效等级:|cffffffff" .. skl.max_level
          end
          tip[#tip + 1] = "|cff969696获取了高于生效等级的装备可以正常存档,但属性按最大生效等级计算|r"
        else
          tip[#tip + 1] = "|cff969696装备尚未解锁,获得通关宝箱时概率掉落存档装备|r"
        end
        if game.config.admin then
          tip[#tip + 1] = "[K+左键升级(数据项:" .. cfg["关联数据项"] .. ")]"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = false,
          sub_title = "|cffafafaf存档装备,通关宝箱获得"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    elseif data["副本套装数据"] then
      local cfg = data["副本套装数据"]
      local skl = player.hero and player.hero:find_skill(cfg["名称"], "副本套装")
      local unlock = true
      if not skl then
        unlock = false
        skl = game.async_create_skill(cfg["名称"], {level = 1})
      end
      if skl then
        local tip = {
          skl:get_tip()
        }
        tip[#tip + 1] = "|cff969696最大等级:|cffffffff" .. skl.max_level
        if unlock then
        else
          tip[#tip + 1] = "|cff969696装备尚未解锁,通关存档副本时概率掉落该道具|r"
        end
        if game.config.admin and #cfg["关联数据项"] > 0 then
          tip[#tip + 1] = "[K+左键升级(数据项:" .. cfg["关联数据项"] .. ")]"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = false,
          sub_title = #cfg["关联数据项"] == 0 and "|cffafafaf套装属性,凑齐部件自动激活" or "|cffafafaf套装部件,存档副本掉落"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    elseif data["套装核心数据"] then
      local cfg = data["套装核心数据"]
      local skl = player.hero and player.hero:find_skill(cfg["名称"], "副本套装")
      local unlock = true
      if not skl then
        unlock = false
        skl = game.async_create_skill(cfg["名称"], {level = 1, max_level = 1})
      end
      if skl then
        local tip = {
          skl:get_tip()
        }
        tip[#tip + 1] = "|cff969696最大等级:|cffffffff" .. skl.max_level
        if unlock then
        else
          tip[#tip + 1] = "|cff969696装备尚未解锁,首次强化该装备即可解锁|r"
        end
        if game.config.admin and #cfg["关联数据项"] > 0 then
          tip[#tip + 1] = "[K+左键升级(数据项:" .. cfg["关联数据项"] .. ")]"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = false,
          sub_title = "|cffafafaf套装核心,可强化"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    elseif data["通关积分数据"] then
      local cfg = data["通关积分数据"]
      local skl = player.hero and player.hero:find_skill(cfg["名称"], "通关积分")
      local unlock = true
      if not skl then
        unlock = false
        skl = game.async_create_skill(cfg["名称"], {level = 1})
      end
      if skl then
        local tip = {
          skl:get_tip()
        }
        if game.config.admin and #cfg["关联数据项"] > 0 then
          tip[#tip + 1] = "[K+左键升级(数据项:" .. cfg["关联数据项"] .. ")]"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = false,
          sub_title = "通关积分兑换"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    elseif data["命运之塔数据"] then
      local cfg = data["命运之塔数据"]
      local skl = game.async_create_skill(cfg.name)
      if skl then
        local tip = {
          skl:get_tip()
        }
        if game.config.admin then
          tip[#tip + 1] = "[K+左键跳到该层]"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = false,
          sub_title = "命运之塔奖励"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    elseif data["神境试炼数据"] then
      local cfg = data["神境试炼数据"]
      local sklname = "神境试炼_" .. cfg["名称"]
      local skl = player.hero and player.hero:find_skill(sklname, "神境试炼")
      local unlock = true
      if not skl then
        unlock = false
        skl = game.async_create_skill(sklname, {level = 1})
      end
      if skl then
        local tip = {
          skl:get_tip()
        }
        if game.config.admin and 0 < #cfg["绑定数据项"] then
          tip[#tip + 1] = "[K+左键升级(数据项:" .. cfg["绑定数据项"] .. ")]"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = false,
          sub_title = "神境试炼奖励"
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    end
  end,
  on_button_mouse_leave = function(self)
    if self.parent.high_light_mask then
      self.parent.high_light_mask:hide()
    end
  end,
  on_button_clicked = function(self)
    if self.showing_ani_timer then
      return
    end
    local data = self.mirror_data
    if data.on_icon_clicked then
      data:on_icon_clicked(self)
    end
    if game.config.admin and ui.is_holding("K") then
      if data.equipment_name then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "loot 物品:" .. data.equipment_name
          }
        })
      elseif data.skill_name then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "loot 技能书:" .. data.skill_name
          }
        })
      elseif data.rune_name then
        local lni = game.data.skill[data.rune_name]
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "loot 符文:" .. data.rune_name .. "=" .. lni.max_level
          }
        })
      elseif data["存档装备数据"] then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "add_sb " .. data["存档装备数据"]["关联数据项"] .. " 1"
          }
        })
      elseif data["副本套装数据"] and #data["副本套装数据"]["关联数据项"] > 0 then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "add_sb " .. data["副本套装数据"]["关联数据项"] .. " 1"
          }
        })
      elseif data["套装核心数据"] then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "add_sb " .. data["套装核心数据"]["关联数据项"] .. " 1"
          }
        })
      elseif data["通关积分数据"] and 0 < #data["通关积分数据"]["关联数据项"] then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "add_sb " .. data["通关积分数据"]["关联数据项"] .. " 1"
          }
        })
      elseif data["命运之塔数据"] then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "set_sb 命运之塔层数 " .. (data["命运之塔数据"].save_level or 0)
          }
        })
      elseif data["神境试炼数据"] and 0 < #data["神境试炼数据"]["绑定数据项"] then
        client.send_message({
          type = "快捷指令",
          func_name = "cmd",
          params = {
            "add_sb " .. data["神境试炼数据"]["绑定数据项"] .. " 1"
          }
        })
      end
    else
      if ui.is_holding("ALT") then
        if game.clock() < msgcd then
          UI.popup("操作太快了~")
        else
          msgcd = game.clock() + 1000
          local skl
          local player = game.player.self
          if data["存档装备数据"] then
            local cfg = data["存档装备数据"]
            skl = player.hero and player.hero:find_skill(cfg["名称"], "存档装备")
            local unlock = true
            if not skl then
              unlock = false
              skl = game.async_create_skill(cfg["名称"], {level = 1, max_level = 1})
            end
          elseif data["副本套装数据"] then
            local cfg = data["副本套装数据"]
            skl = player.hero and player.hero:find_skill(cfg["名称"], "副本套装")
            local unlock = true
            if not skl then
              unlock = false
              skl = game.async_create_skill(cfg["名称"], {level = 1})
            end
          elseif data["套装核心数据"] then
            local cfg = data["套装核心数据"]
            skl = player.hero and player.hero:find_skill(cfg["名称"], "副本套装")
            local unlock = true
            if not skl then
              unlock = false
              skl = game.async_create_skill(cfg["名称"], {level = 1, max_level = 1})
            end
          elseif data["通关积分数据"] then
            local cfg = data["通关积分数据"]
            skl = player.hero and player.hero:find_skill(cfg["名称"], "通关积分")
            local unlock = true
            if not skl then
              unlock = false
              skl = game.async_create_skill(cfg["名称"], {level = 1})
            end
          elseif data["命运之塔数据"] then
            local cfg = data["命运之塔数据"]
            skl = game.async_create_skill(cfg.name)
          end
          if skl then
            if skl.uuid then
              client.send_message({
                type = "聊天",
                func_name = "show_skill",
                params = {
                  "展示:",
                  skl.uuid
                }
              })
            else
              client.send_message({
                type = "聊天",
                func_name = "show_async_skill",
                params = {
                  "展示:",
                  skl.name,
                  skl.level,
                  skl.data_seed
                }
              })
            end
          end
        end
      end
      if data["副本套装数据"] then
        UI.popup("只有套装核心可以手动强化")
      elseif data["套装核心数据"] then
        UI["存档面板"]["副本套装强化TAB"]:event_notify("on_set_active_skill", data["套装核心数据"]["名称"])
      elseif data["通关积分数据"] then
        UI["存档面板"]["通关积分兑换TAB"]:event_notify("on_set_active_skill", data["通关积分数据"]["名称"])
      elseif not data["地图等级数据"] or game.clock() < msgcd then
      else
        msgcd = game.clock() + 1000
        client.send_message({
          type = "地图等级",
          func_name = "update",
          params = {}
        })
      end
    end
  end
}
ret_data["魔女装备"].tag1 = {
  type = "button",
  normal_image = "UI\\控制台底板\\资源.tga",
  x = 971,
  y = 67,
  w = 140,
  h = 40,
  resource_name = "装备强化卷轴",
  action = "add_resource",
  icon = {
    type = "texture",
    normal_image = game.get_resource_art("装备强化卷轴"),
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
}
ret_data["魔女装备"].tag2 = {
  type = "button",
  normal_image = "UI\\控制台底板\\资源.tga",
  x = 821,
  y = 67,
  w = 140,
  h = 40,
  resource_name = "饰品强化卷轴",
  action = "add_resource",
  icon = {
    type = "texture",
    normal_image = game.get_resource_art("饰品强化卷轴"),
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
}
ret_data["魔女装备"].tag3 = {
  type = "button",
  normal_image = "UI\\控制台底板\\资源.tga",
  x = 671,
  y = 67,
  w = 140,
  h = 40,
  resource_name = "圣物强化卷轴",
  action = "add_resource",
  icon = {
    type = "texture",
    normal_image = game.get_resource_art("圣物强化卷轴"),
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
}
ret_data["魔女装备"].tag4 = {
  type = "button",
  normal_image = "UI\\控制台底板\\资源.tga",
  x = 521,
  y = 67,
  w = 140,
  h = 40,
  resource_name = "梦华",
  action = "add_score",
  icon = {
    type = "texture",
    normal_image = game.get_resource_art("梦华"),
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
}
ret_data["魔女装备"]["TAB按钮_强化"] = {
  type = "button",
  x = 212,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "强化 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "强化面板",
    "装备面板"
  },
  level = 0
}
ret_data["魔女装备"]["TAB按钮_宝石"] = {
  type = "button",
  x = 107,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "宝石 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "背包面板",
    "宝石面板"
  },
  level = 0
}
ret_data["魔女装备"]["TAB按钮_装备"] = {
  type = "button",
  x = 2,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "装备 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "背包面板",
    "装备面板"
  },
  level = 1
}
ret_data["魔女装备"]["TAB按钮_合成"] = {
  type = "button",
  x = 317,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "合成 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "合成面板",
    "背包面板"
  },
  level = 0
}
ret_data["魔女装备"]["TAB按钮_转换"] = {
  type = "button",
  x = 422,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "转换 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "转换面板",
    "背包面板"
  },
  level = 0
}
ret_data["魔女装备"]["合成面板"] = {
  type = "panel",
  w = 594,
  is_show = false,
  bg_img = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\暗底1-1.tga",
    x = 128,
    y = 194,
    w = 315,
    h = 327,
    level = 0
  },
  bg_model = {
    x = 52,
    y = 109,
    w = 515,
    h = 527,
    type = "model2",
    model = "632958767ab2325b00db0b996419a48e.mdx",
    level = 5,
    panimation = "Stand",
    point = {
      0,
      0,
      0
    },
    camera_source = {
      1,
      0,
      500
    },
    camera_target = {
      0,
      0,
      0
    }
  },
  tip_texture = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\放入3件相同装备.tga",
    x = 66,
    y = 526,
    w = 437,
    h = 37,
    level = 0
  },
  help_btn = {
    type = "button",
    normal_image = "UI\\存档图鉴\\问号.tga",
    hover_image = "UI\\存档图鉴\\问号亮.tga",
    x = 499,
    y = 704,
    w = 53,
    h = 53,
    message_stop = true,
    on_button_mouse_enter = function(self)
      self:only_tip("普通合成模式:\n3颗等级和颜色相同的宝石可以合成为1颗等级更高的颜色相同的宝石\n如果3个宝石的类型也相同,则合成出的宝石也是该类型\n\n幻彩合成模式:\n3颗等级相同的宝石加一定数量的<幻彩水晶>\n可以合成为1颗更高等级的幻彩宝石\n幻彩合成时可以使用<宝石粉尘>来代替至多2颗不足的宝石", "top")
    end,
    is_show = false
  },
  checkbox1 = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\宝石\\没选.tga",
    w = 100,
    h = 25,
    is_check = false,
    x = 20,
    y = 683,
    message_stop = true,
    is_show = false,
    on_button_clicked = function(self)
      if self.is_check then
        self.is_check = false
        self:set_normal_image("UI\\存档图鉴\\魔女装备\\宝石\\没选.tga")
      else
        self.is_check = true
        self:set_normal_image("UI\\存档图鉴\\魔女装备\\宝石\\选.tga")
      end
      self.parent:event_notify("refresh_panel")
      self.parent:event_notify("refresh_cost_val")
    end,
    text = {
      type = "text",
      x = 25,
      y = 2,
      w = 300,
      h = 21,
      text = "幻彩宝石合成",
      font_size = 11,
      align = "left",
      shadow = true
    }
  },
  tag1 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 412,
    y = 122,
    w = 140,
    h = 40,
    is_show = false,
    resource_name = "幻彩水晶",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("幻彩水晶"),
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
    x = 412,
    y = 172,
    w = 140,
    h = 40,
    is_show = false,
    resource_name = "宝石粉尘",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("宝石粉尘"),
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
  cost_title = {
    type = "text",
    text = "合成消耗:",
    color = color(120, 199, 231, 255),
    shadow = true,
    font_size = 13,
    x = 87,
    y = 573,
    w = 256,
    h = 40,
    align = "auto_height",
    dont_resize_parent = true
  },
  confirm_btn = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\合成.tga",
    hover_image = "UI\\存档图鉴\\魔女装备\\合成亮.tga",
    x = 207,
    y = 628,
    w = 156,
    h = 82,
    level = 2,
    action = "合成"
  },
  high_light_1 = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\上亮.tga",
    x = 156,
    y = 171,
    w = 260,
    h = 166,
    level = 1,
    is_show = false
  },
  high_light_2 = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\左下亮.tga",
    x = 101,
    y = 300,
    w = 185,
    h = 229,
    level = 1,
    is_show = false
  },
  high_light_3 = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\右下亮.tga",
    x = 282,
    y = 301,
    w = 186,
    h = 227,
    level = 1,
    is_show = false
  },
  btn1 = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\添加道具底.tga",
    x = 247,
    y = 201,
    w = 72,
    h = 72,
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level = 2
  },
  btn2 = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\添加道具底.tga",
    x = 134,
    y = 408,
    w = 72,
    h = 72,
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level = 2
  },
  btn3 = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\添加道具底.tga",
    x = 365,
    y = 408,
    w = 72,
    h = 72,
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level = 2
  },
  btn4 = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\道具框.tga",
    alpha = 0.7,
    x = 247,
    y = 339,
    w = 72,
    h = 72,
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level = 2
  }
}
ret_data["魔女装备"]["转换面板"] = {
  type = "panel",
  w = 594,
  is_show = false,
  bg_img = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\暗底1-1.tga",
    x = 128,
    y = 194,
    w = 315,
    h = 327,
    level = 0
  },
  bg_model = {
    x = 52,
    y = 109,
    w = 515,
    h = 527,
    type = "model2",
    model = "632958767ab2325b00db0b996419a48e.mdx",
    level = 5,
    panimation = "Stand",
    point = {
      0,
      0,
      0
    },
    camera_source = {
      1,
      0,
      500
    },
    camera_target = {
      0,
      0,
      0
    }
  },
  help_btn = {
    type = "button",
    normal_image = "UI\\存档图鉴\\问号.tga",
    hover_image = "UI\\存档图鉴\\问号亮.tga",
    x = 499,
    y = 704,
    w = 53,
    h = 53,
    message_stop = true,
    on_button_mouse_enter = function(self)
      self:only_tip("普通合成模式:\n3颗等级和颜色相同的宝石可以合成为1颗等级更高的颜色相同的宝石\n如果3个宝石的类型也相同,则合成出的宝石也是该类型\n\n幻彩合成模式:\n3颗等级相同的宝石加一定数量的<幻彩水晶>\n可以合成为1颗更高等级的幻彩宝石\n幻彩合成时可以使用<宝石粉尘>来代替至多2颗不足的宝石", "top")
    end
  },
  tag1 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 412,
    y = 122,
    w = 140,
    h = 40,
    resource_name = "转换水晶",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("转换水晶"),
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
  cost_title = {
    type = "text",
    text = "转换消耗:",
    color = color(120, 199, 231, 255),
    shadow = true,
    font_size = 13,
    x = 87,
    y = 573,
    w = 256,
    h = 40,
    align = "auto_height",
    dont_resize_parent = true
  },
  confirm_btn = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\转换.tga",
    hover_image = "UI\\存档图鉴\\魔女装备\\转换亮.tga",
    x = 207,
    y = 628,
    w = 156,
    h = 82,
    level = 2,
    action = "转换"
  },
  btn1 = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\道具框.tga",
    alpha = 0.7,
    x = 247,
    y = 339,
    w = 72,
    h = 72,
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level = 2
  }
}
ret_data["魔女装备"]["背包面板"] = {
  type = "panel",
  x = 569,
  y = 164,
  w = 522,
  h = 595,
  normal_image = "UI\\存档图鉴\\魔女装备\\装备底板.tga",
  ["筛选按钮_装备"] = {
    type = "button",
    x = 2,
    y = -37,
    w = 76,
    h = 34,
    normal_image = "UI\\存档图鉴\\魔女装备\\小切页暗.tga",
    hover_image = "UI\\存档图鉴\\魔女装备\\小切页亮.tga",
    auto_text = {
      type = "text",
      text = "装备 ",
      color = color(192, 210, 218, 255),
      normal_color = color(192, 210, 218, 255),
      hover_color = color(253, 234, 68, 255),
      font_size = 12,
      align = "center"
    },
    action = "背包筛选",
    item_filter = "装备",
    level = 0
  },
  ["筛选按钮_宝石"] = {
    type = "button",
    x = 81,
    y = -37,
    w = 76,
    h = 34,
    normal_image = "UI\\存档图鉴\\魔女装备\\小切页暗.tga",
    hover_image = "UI\\存档图鉴\\魔女装备\\小切页亮.tga",
    auto_text = {
      type = "text",
      text = "宝石 ",
      color = color(192, 210, 218, 255),
      normal_color = color(192, 210, 218, 255),
      hover_color = color(253, 234, 68, 255),
      font_size = 12,
      align = "center"
    },
    action = "背包筛选",
    item_filter = "宝石",
    level = 0
  },
  scroll_bg = {
    type = "button",
    x = 536,
    y = -49,
    w = 8,
    h = 646,
    normal_image = "UI\\存档图鉴\\滚轮槽.tga",
    level = 1,
    is_scroll_static = true,
    message_stop = true,
    is_scroll_button = true,
    tag = "bg",
    on_button_clicked = function(self)
      self.parent.btn_scroll:event_notify("on_button_update_drag")
    end
  },
  btn_scroll = {
    type = "button",
    x = 526,
    y = -49,
    w = 28,
    h = 57,
    normal_image = "UI\\存档图鉴\\滚轮.tga",
    hover_image = "UI\\存档图鉴\\滚轮亮.tga",
    start_y = -49 + 35,
    end_y = -49 + 646 - 35,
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
      local container = self.parent.container
      local ox, oy = container:get_real_position()
      y = y - oy
      y = math.range(y, self.start_y, self.end_y)
      local progress = (y - self.start_y) / (self.end_y - self.start_y)
      container:set_scroll_y(progress * (container:get_child_max_y() - container.h))
      return false
    end
  },
  container = {
    type = "panel",
    x = 2,
    y = 2,
    w = 518,
    h = 591,
    icon_count = 40,
    scroll_data_showing = {},
    is_scroll = true,
    not_scroll_button = true,
    scroll_interval_y = 400,
    scroll_ani = true,
    _view_port_flag = true,
    reset_showing = function(self, list, not_ani)
      if self.high_light_mask then
        self.high_light_mask:hide()
      end
      self.scroll_data_showing = list
      for index = 1, self.icon_count do
        local btn = self["icon" .. index]
        btn:clone_data(nil)
      end
      for i, obj in ipairs(list) do
        obj.bag_id = i
        obj.x = 14 + (i - 1) % 5 * 104
        obj.y = 14 + (i - 1) // 5 * 104
        obj.w = 72
        obj.h = 72
        obj.is_show = true
        if not obj.mask_image then
          if obj["使用中"] then
            obj.mask_image = "blend\\frame\\使用中.tga"
          elseif obj["收藏"] then
            obj.mask_image = "blend\\frame\\装备中.tga"
          elseif obj.is_new then
            obj.mask_image = "blend\\frame\\new.tga"
          end
        end
      end
      self:set_scroll_y(0, true)
      for index = 1, self.icon_count do
        local btn = self["icon" .. index]
        local sdata = list[index]
        if sdata then
          btn:clone_data(list[index])
          if btn.showing_ani_timer then
            btn.showing_ani_timer:remove()
          end
          if not not_ani then
            local tx = btn.x
            local v = {
              x = tx - btn.w * 0.5,
              a = 0
            }
            local vTween = tween.new(190, v, {x = tx, a = 1}, tween.easing.inCubic)
            btn:set_position(v.x, btn.y)
            btn:set_alpha(v.a)
            btn:show()
            btn.showing_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:3100")(16, function(timer)
              local f = vTween:update(timer.interval or 16)
              btn:set_position(v.x, btn.y)
              btn:set_alpha(v.a)
              if f then
                btn.showing_ani_timer:remove()
                btn.showing_ani_timer = nil
              end
            end)
          end
        else
          btn:clone_data(nil)
        end
      end
      self:set_scroll_y(0, true)
    end,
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
        self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:3137")(16, function()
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
      for i = 1, self.icon_count do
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
          local flag
          for i = 1, self.icon_count do
            local control = self["icon" .. i]
            if not control.is_show then
              control.parent_max_y = max_y
              control:clone_data(data)
              flag = true
              break
            end
          end
          if not flag then
            log.warn("没有足够的control来显示列表内容", data.bag_id, data.y, self.scroll_y, data)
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
      local button = self.parent.btn_scroll
      if button then
        button:set_position(button.x, value * (button.end_y - button.start_y) + button.start_y - button.h / 2)
      end
    end,
    high_light_mask = {
      type = "texture",
      w = 87,
      h = 87,
      normal_image = "UI\\存档图鉴\\魔女装备\\装备属性\\道具选中框.tga",
      level = 1,
      is_show = false
    }
  },
  extra_text = {
    type = "text",
    text = "背包容量:1111/1111",
    color = color(120, 199, 231, 255),
    shadow = true,
    font_size = 11,
    align = "right",
    x = 0,
    y = 605,
    w = 540,
    h = 22
  }
}
ret_data["魔女装备"]["装备面板"] = {
  type = "panel",
  w = 594,
  model_bg = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\装备属性\\角色框.tga",
    x = 124,
    y = 164,
    w = 278,
    h = 457,
    model = {
      type = "model2",
      model = "",
      level = 1,
      panimation = "stand",
      point = {
        0,
        0,
        -80
      },
      camera_source = {
        150,
        0,
        25
      },
      camera_target = {
        0,
        0,
        25
      }
    }
  },
  text_bg = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\装备属性\\装备实力带字.tga",
    x = 32,
    y = 637,
    w = 463,
    h = 70,
    text = {
      type = "text",
      font_size = 15,
      align = "left",
      shadow = true,
      text = "计算中...",
      color = color(48, 213, 251, 255),
      x = 239,
      y = 6,
      w = 208,
      h = 46
    }
  }
}
ret_data["魔女装备"]["强化面板"] = {
  type = "panel",
  x = 569,
  y = 164,
  w = 522,
  h = 595,
  normal_image = "UI\\存档图鉴\\魔女装备\\装备底板.tga",
  is_show = false,
  icon = {
    type = "button",
    x = 91,
    y = 42,
    w = 72,
    h = 72,
    normal_image = "UI\\存档图鉴\\魔女装备\\道具框.tga",
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level = 2
  },
  title = {
    type = "text",
    align = "left",
    shadow = true,
    font_size = 13,
    text = "选择左侧装备图标进行强化",
    x = 173,
    y = 42,
    w = 200,
    h = 72
  },
  text1 = {
    type = "text",
    align = "topright",
    shadow = true,
    font_size = 11,
    text = "描述1|n描述11111",
    x = 2,
    y = 132,
    w = 212,
    h = 300,
    is_show = false
  },
  text2 = {
    type = "text",
    align = "topleft",
    shadow = true,
    font_size = 11,
    text = "描述2|n描述22222",
    x = 308,
    y = 132,
    w = 212,
    h = 300,
    is_show = false
  },
  text3 = {
    type = "text",
    align = "top",
    shadow = true,
    font_size = 11,
    text = "描述3|n描述33333333",
    x = 155.0,
    y = 132,
    w = 212,
    h = 300,
    is_show = false
  },
  arrow = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女灌注\\大箭头.tga",
    x = 229,
    y = 132,
    w = 64,
    h = 44,
    is_show = false
  },
  cost_title = {
    type = "text",
    text = "强化消耗:",
    color = color(120, 199, 231, 255),
    shadow = true,
    font_size = 14,
    x = 70,
    y = 526,
    w = 156,
    h = 40,
    align = "auto_height",
    dont_resize_parent = true,
    is_show = false
  },
  confirm_btn = {
    type = "button",
    x = 183,
    y = 503,
    w = 156,
    h = 82,
    normal_image = "UI\\存档图鉴\\魔女装备\\格子强化\\强化.tga",
    hover_image = "UI\\存档图鉴\\魔女装备\\格子强化\\强化亮.tga",
    action = "格子强化"
  }
}
ret_data["魔女装备"]["宝石面板"] = {
  type = "panel",
  w = 594,
  is_show = false,
  bg = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\魔女装备\\宝石\\宝石底.tga",
    y = 114,
    w = 566,
    h = 646,
    level = 1
  },
  on_sub_panel_show = function(self)
    local i = 9
    local lp
    local center = game.point(self.bg.x + self.bg.w / 2, self.bg.y + self.bg.h / 2)
    local curdlt = {90, 60}
    local self_level = game.player.self:get_data("魔女宝石槽位解锁数", 0)
    local showed_count = 0
    while self["icon" .. i] do
      local icon = self["icon" .. i]
      local cfg = XLS["存档_宝石槽位配置By槽位号"][i]
      local is_unlock = self_level >= cfg["解锁等级"]
      local is_show = is_unlock or self_level + 1 >= cfg["解锁等级"] or showed_count < 9
      if is_show then
        showed_count = showed_count + 1
        local pos = center - curdlt
        if not lp then
          lp = pos
        elseif i % 3 ~= 0 then
          local dlt = {
            curdlt[1] + 120 * (i % 3),
            curdlt[2]
          }
          pos = center - dlt
        else
          while lp * pos < 70 do
            curdlt[1] = curdlt[1] - 1
            curdlt[2] = curdlt[2] + 0.75
            local dlt = {
              curdlt[1] + 120 * (i % 3),
              curdlt[2]
            }
            pos = center - dlt
          end
          lp = pos
        end
        icon.ani_end_point = pos
        local v = {
          a = 90 + 120 * (i % 3),
          d = 60
        }
        local tw = util.tween.new(300, v, {
          a = curdlt[1] + 120 * (i % 3),
          d = curdlt[2]
        }, util.tween.easing.outCirc)
        icon:set_position((center - {
          v.a,
          v.d
        }):getXY())
        if icon.ani_timer then
          icon.ani_timer:remove()
        end
        icon.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:3450")(16, function(t)
          local flag = tw:update(t.interval or 16)
          icon:set_position((center - {
            v.a,
            v.d
          }):getXY())
          if flag then
            icon.ani_timer:remove()
            icon.ani_timer = nil
          end
        end)
        icon.icon:set_normal_image("UI\\存档图鉴\\魔女装备\\宝石\\圆\\" .. cfg["槽位类型"] .. ".tga")
        icon:show()
      else
        icon:hide()
      end
      i = i + 1
    end
  end
}
ret_data["魔女装备"].refresh_panel = function(self)
  local player = game.player.self
  for i = 1, 4 do
    local tag = self["tag" .. i]
    if tag then
      local have
      if tag.resource_name == "梦华" then
        have = player:get_score(tag.resource_name)
      else
        have = player:get_save_balance(tag.resource_name)
      end
      local name, value = game.get_attr_val_fmt(tag.resource_name, have)
      tag.value:set_text(value)
    end
  end
  self["强化面板"]:refresh_showing()
end
ret_data["魔女装备"].on_button_mouse_enter = function(self, btn)
  if not btn then
    return
  end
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
ret_data["魔女装备"].on_button_clicked = function(self, btn)
  if not btn then
    return
  end
  if btn.action == "切换TAB" then
    self["合成面板"]:hide()
    self["背包面板"]:hide()
    self["装备面板"]:hide()
    self["强化面板"]:hide()
    self["宝石面板"]:hide()
    self["转换面板"]:hide()
    for _, tabname in ipairs(btn.TAB_NAME) do
      if self[tabname] then
        local show_event = not self[tabname].is_show
        self[tabname]:show()
        if show_event then
          self[tabname]:event_notify("on_sub_panel_show")
        end
        self[tabname]:event_notify("refresh_panel")
      end
    end
    self.showing_tabs = btn.TAB_NAME
    if self.cur_tab_btn then
      self.cur_tab_btn:set_normal_image("UI\\存档图鉴\\魔女装备\\切页暗.tga")
      self.cur_tab_btn.auto_text.normal_color, self.cur_tab_btn.auto_text.hover_color = self.cur_tab_btn.auto_text.hover_color, self.cur_tab_btn.auto_text.normal_color
      self.cur_tab_btn.auto_text:set_color(self.cur_tab_btn.auto_text.normal_color)
    end
    self.cur_tab_btn = btn
    btn:set_normal_image("UI\\存档图鉴\\魔女装备\\切页亮.tga")
    btn.auto_text.normal_color, btn.auto_text.hover_color = btn.auto_text.hover_color, btn.auto_text.normal_color
    btn.auto_text:set_color(btn.auto_text.normal_color)
    self:event_notify("refresh_panel", true)
  elseif btn.action == "add_resource" and game.config.admin and ui.is_holding("K") then
    client.send_message({
      type = "快捷指令",
      func_name = "cmd",
      params = {
        "add_sb " .. btn.resource_name .. " 10000"
      }
    })
  elseif btn.action == "add_score" and game.config.admin and ui.is_holding("K") then
    client.send_message({
      type = "快捷指令",
      func_name = "cmd",
      params = {
        "add_score " .. btn.resource_name .. " 10000"
      }
    })
  end
end
ret_data["魔女装备"]["强化面板"].on_button_mousedown = function(self, btn)
  if not btn or not btn.action then
    return
  end
  local slot_id = self.showing_slot_id
  if not slot_id then
    return
  end
  if btn.action == "格子强化" then
    local skl = game.player.self:event_dispatch("玩家-获取装备格子技能", game.player.self, slot_id)
    if not skl then
      return
    end
    if skl.level >= skl.max_level or skl.level >= (game.config["装备格子强化开放至等级"] or 999) then
      UI.popup("无法升级")
      return
    end
    local can_upgrade = true
    for _, name in ipairs({
      "梦华",
      "圣物强化卷轴",
      "饰品强化卷轴",
      "装备强化卷轴"
    }) do
      local need = skl:get("cost_" .. name, 0)
      if 0 < need then
        local have
        if name == "梦华" then
          have = game.player.self:get_score(name)
        else
          have = game.player.self:get_save_balance(name)
        end
        if need > have then
          can_upgrade = false
          break
        end
      end
    end
    if not can_upgrade then
      UI.popup("强化素材不足")
      return
    end
    client.send_message({
      type = "格子强化",
      func_name = "upgrade_timer",
      params = {
        slot_id,
        game.config.admin and ui.is_holding("K")
      }
    })
    self.stop_upgrade_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:3598")(10, function()
      local x, y = ui.get_mouse_pos()
      if not btn:point_in_rect(x, y) then
        self.stop_upgrade_timer:remove()
      end
    end)
    
    function self.stop_upgrade_timer.on_remove()
      self.stop_upgrade_timer = nil
      client.send_message({
        type = "格子强化",
        func_name = "upgrade_timer",
        params = {
          slot_id,
          game.config.admin and ui.is_holding("K"),
          true
        }
      })
    end
  end
end
ret_data["魔女装备"]["强化面板"].on_button_mouseup = function(self, btn)
  if not btn or not btn.action then
    return
  end
  if btn.action == "格子强化" and self.stop_upgrade_timer then
    self.stop_upgrade_timer:remove()
  end
end
ret_data["魔女装备"]["强化面板"].refresh_panel = function(self)
  self:refresh_showing()
end
ret_data["魔女装备"]["强化面板"].refresh_showing = function(self)
  local slot_id = self.showing_slot_id
  if not slot_id then
    self.title:set_text("选择左侧装备图标进行强化")
    self.text1:hide()
    self.text2:hide()
    self.text3:hide()
    self.arrow:hide()
    self.cost_title:hide()
    for i = 1, 5 do
      if self["cost_icon" .. i] then
        self["cost_icon" .. i]:hide()
        self["cost_text" .. i]:hide()
      end
    end
    return
  else
    local skl = game.player.self:event_dispatch("玩家-获取装备格子技能", game.player.self, slot_id)
    if skl then
      local slot_skl = game.player.self:event_dispatch("玩家-获取槽位的魔女装备", game.player.self, slot_id)
      self.icon.icon:set_normal_image(slot_skl and slot_skl:get_ui_art() or skl:get_ui_art())
      if skl.level >= skl.max_level or skl.level >= (game.config["装备格子强化开放至等级"] or 999) then
        self.title:set_text(skl:get_title() .. " |cffd1c05d已满级")
        self.text3:show()
        self.text1:hide()
        self.text2:hide()
        self.text3:set_text(skl:get_attr_tip())
        self.arrow:hide()
      else
        self.title:set_text(skl:get_base_title() .. "lv." .. skl:get_show_level() .. " → " .. skl:get_show_level() + 1)
        self.text3:hide()
        self.text1:show()
        self.text2:show()
        self.text1:set_text(skl:get_attr_tip())
        local skl2 = game.async_create_skill(skl.name, {
          item_seed = skl.item_seed,
          owner_player = game.player.self,
          level = skl.level + 1
        })
        if skl2 then
          self.text2:set_text(skl2:get_attr_tip())
        elseif Debug then
          self.text2:set_text("[下一级技能创建失败]")
        end
        self.arrow:show()
        local names = {
          "梦华",
          "圣物强化卷轴",
          "饰品强化卷轴",
          "装备强化卷轴"
        }
        local cost_list = {}
        for i = #names, 1, -1 do
          local name = names[i]
          local count = skl:get("cost_" .. name, 0)
          if 0 < count then
            cost_list[#cost_list + 1] = {name = name, count = count}
          end
        end
        local basex = self.cost_title.x + 30
        local curx = basex
        local cury = self.confirm_btn.y
        for index, data in ipairs(cost_list) do
          cury = cury - 32 - 3
          local icon = self["cost_icon" .. index]
          if not icon then
            icon = class.texture:builder({
              type = "texture",
              x = curx,
              y = cury,
              w = 32,
              h = 32,
              normal_image = game.get_resource_art(data.name),
              level = 2,
              parent = self
            })
            self["cost_icon" .. index] = icon
          end
          icon:set_normal_image(game.get_resource_art(data.name))
          icon:set_position(curx, cury)
          icon:show()
          curx = curx + 32 + 5
          local text = self["cost_text" .. index]
          if not text then
            text = class.text:builder({
              type = "text",
              text = data.count,
              color = color(255, 255, 255, 255),
              font_size = 12,
              align = "left",
              x = curx,
              y = cury,
              w = 100,
              h = 32,
              level = 2,
              parent = self
            })
            self["cost_text" .. index] = text
          end
          local fn, fv = game.get_attr_val_fmt(data.name, data.count)
          local has_count
          if data.name == "梦华" then
            has_count = game.player.self:get_score(data.name)
          else
            has_count = game.player.self:get_save_balance(data.name)
          end
          local _, has = game.get_attr_val_fmt(data.name, has_count)
          text:set_text(string.format("%s x %s (持有 %s)", fn, fv, has))
          text:set_position(curx, cury)
          text:show()
          curx = basex
        end
        self.cost_title:set_position(self.cost_title.x, cury - self.cost_title:get_height() - 5)
        self.cost_title:show()
      end
    end
  end
end
ret_data["魔女装备"]["强化面板"].try_add_item = function(self, slot_id)
  if not slot_id then
    return
  end
  self.showing_slot_id = slot_id
  self:event_notify("refresh_panel")
end
for i = 1, ret_data["魔女装备"]["背包面板"].container.icon_count do
  ret_data["魔女装备"]["背包面板"].container["icon" .. i] = {
    type = "button",
    normal_image = "UI\\存档图鉴\\魔女装备\\道具框.tga",
    x = 14 + (i - 1) % 5 * 104,
    y = 14 + (i - 1) // 5 * 104,
    w = 72,
    h = 72,
    level = 2,
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    lock_icon = {
      type = "texture",
      x = 4,
      y = 4,
      w = 64,
      h = 64,
      normal_image = "UI\\存档图鉴\\锁.tga",
      level = 4,
      is_show = false,
      alpha = 0.75
    },
    sub_text = {
      type = "text",
      text = "",
      color = 4294967295,
      disabled_color = 4283386431,
      enabled_color = 4294967295,
      font_size_auto = 9,
      align = "bottom",
      shadow = true,
      x = 4,
      y = 4,
      w = 64,
      h = 64,
      level = 5
    },
    mask_icon = {
      type = "texture",
      x = 4,
      y = 4,
      w = 64,
      h = 64,
      normal_image = "",
      level = 3,
      is_show = false,
      alpha = 1
    },
    message_stop = true,
    on_button_mouse_enter = function(self)
      if self.showing_ani_timer then
        return
      end
      local player = game.player.self
      if self.parent.high_light_mask then
        self.parent.high_light_mask:show()
        self.parent.high_light_mask:set_position(self.x - (self.parent.high_light_mask.w - self.w) / 2, self.y - (self.parent.high_light_mask.h - self.h) / 2)
      end
      local data = self.mirror_data
      if not data then
        return
      end
      if data.is_new then
        game.instance:event_notify("本地玩家-移除魔女装备新获取标记", data["格子号"])
        data.is_new = nil
        self.mask_icon:hide()
      end
      local XLSdata = data.XLSdata
      if XLSdata then
        local skl = game.async_create_skill(XLSdata["名称"], {
          item_seed = data["物品种子"],
          owner_player = player
        })
        if not skl then
          return
        end
        local tip = {
          skl:get_tip()
        }
        if data["使用中"] then
          tip[#tip + 1] = "|r<使用中>"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = skl.icon_mask,
          sub_title = "|cffafafaf" .. table.concat(XLSdata["可装备部位"], ",")
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      end
    end,
    on_button_clicked = function(self)
      local panel = self.parent.parent.parent
      if panel["装备面板"].is_show or panel["宝石面板"].is_show then
        if self.lock_icon.is_show then
          UI.popup("临时背包物品无法装备")
          return
        end
        local data = self.mirror_data
        if not data then
          return
        end
        local XLSdata = data.XLSdata
        if XLSdata and data["格子号"] then
          client.send_message({
            type = "魔女装备",
            func_name = "wear",
            params = {
              data["格子号"]
            }
          })
        end
        self:set_enable(false, true)
        ui.wait_path("script\\界面\\UI\\resources\\存档.lua:3866")(1000, function()
          self:set_enable(true, true)
        end)
      elseif panel["合成面板"].is_show then
        local data = self.mirror_data
        if not data then
          return
        end
        local XLSdata = data.XLSdata
        if not XLSdata then
          return
        end
        if data["使用中"] then
          UI.popup("无法置入使用中的物品")
          return
        end
        if self.lock_icon.is_show then
          UI.popup("临时背包物品无法参与合成")
          return
        end
        panel["合成面板"]:event_notify("try_add_item", data, self)
      elseif panel["转换面板"].is_show then
        local data = self.mirror_data
        if not data then
          return
        end
        local XLSdata = data.XLSdata
        if not XLSdata then
          return
        end
        if data["使用中"] then
          UI.popup("无法置入使用中的物品")
          return
        end
        if self.lock_icon.is_show then
          UI.popup("临时背包物品无法进行该操作")
          return
        end
        panel["转换面板"]:event_notify("try_add_item", data, self)
      end
    end,
    clone_data = function(self, data)
      local XLSdata = data and data.XLSdata
      if data then
        if data.mask_image then
          self.mask_icon:set_normal_image(data.mask_image)
          self.mask_icon:show()
        else
          self.mask_icon:hide()
        end
        if data.stext then
          self.sub_text:set_text(data.stext)
          self.sub_text:show()
        else
          self.sub_text:hide()
        end
      end
      if XLSdata then
        if data.x then
          self:set_position(data.x, data.y)
        end
        if self.mirror_data then
          self.mirror_data.showing_btn = nil
        end
        self.mirror_data = data
        data.showing_btn = self
        self.icon:set_normal_image(XLSdata["图标"])
        if data.lock_icon and data.lock_icon.is_show then
          self.lock_icon:show()
        else
          self.lock_icon:hide()
        end
        self:show()
      elseif data then
        if data.x then
          self:set_position(data.x, data.y)
        end
        if self.mirror_data then
          self.mirror_data.showing_btn = nil
        end
        self.mirror_data = data
        data.showing_btn = self
        self.icon:set_normal_image(data.icon or "")
        if data.lock_icon and data.lock_icon.is_show then
          self.lock_icon:show()
        else
          self.lock_icon:hide()
        end
        self:show()
      else
        if self.mirror_data then
          self.mirror_data.showing_btn = nil
        end
        self.mirror_data = nil
        self:set_position(0, 0)
        self:hide()
      end
    end
  }
end
for i = 1, 8 do
  ret_data["魔女装备"]["装备面板"]["icon" .. i] = {
    type = "button",
    x = 32 + 391 * ((i - 1) % 2),
    y = 190 + 109 * ((i - 1) // 2),
    w = 72,
    h = 72,
    normal_image = "UI\\存档图鉴\\魔女装备\\道具框.tga",
    icon = {
      type = "texture",
      normal_image = "",
      x = 4,
      y = 4,
      w = 64,
      h = 64
    },
    level_text = {
      type = "text",
      text = "lv.1",
      color = color(95, 193, 211, 255),
      shadow = true,
      font_size = 10,
      align = "center",
      x = 0,
      y = 74,
      w = 72,
      h = 20,
      level = 2
    },
    level = 2,
    slot_id = i,
    on_button_clicked = function(self)
      local panel = self.parent.parent
      if self.showing_skill and panel["背包面板"].is_show then
        client.send_message({
          type = "魔女装备",
          func_name = "pick",
          params = {
            self.slot_id
          }
        })
        self:set_enable(false, true)
        ui.wait_path("script\\界面\\UI\\resources\\存档.lua:4002")(1000, function()
          self:set_enable(true, true)
        end)
      elseif panel["背包面板"].is_show then
        local list = game.player.self:event_dispatch("玩家-获取魔女背包物品", game.player.self)
        if not list then
          return
        end
        local slot_types = XLS["存档_宝石槽位配置By槽位号"]
        local best
        for _, data in ipairs(list) do
          if data.XLSdata and data.XLSdata["可装备部位"] and table.indexOf(data.XLSdata["可装备部位"], slot_types[self.slot_id]["槽位类型"]) ~= -1 and not data["使用中"] and (not best or data.XLSdata["价值"] > best.XLSdata["价值"]) then
            best = data
          end
        end
        if best then
          client.send_message({
            type = "魔女装备",
            func_name = "wear",
            params = {
              best["格子号"],
              self.slot_id
            }
          })
          self:set_enable(false, true)
          ui.wait_path("script\\界面\\UI\\resources\\存档.lua:4027")(1000, function()
            self:set_enable(true, true)
          end)
        else
          UI.popup("未找到可佩戴的装备")
        end
      end
      if panel["强化面板"].is_show then
        panel["强化面板"]:event_notify("try_add_item", self.slot_id)
      end
    end,
    set_skill = function(self, skill)
      self.showing_skill = skill
      local skl = game.player.self:event_dispatch("玩家-获取装备格子技能", game.player.self, self.slot_id)
      self.level_text:set_text("lv." .. (skl and skl.level or 1))
      if skill then
        self.icon:set_normal_image(skill:get_ui_art())
      else
        local texture = game.instance:event_dispatch("获取装备格子默认贴图", self.slot_id)
        self.icon:set_normal_image(texture or "")
      end
    end,
    on_button_mouse_enter = function(self)
      local panel = self.parent.parent
      if panel["强化面板"].is_show then
        local skl = game.player.self:event_dispatch("玩家-获取装备格子技能", game.player.self, self.slot_id)
        if skl then
          local tip = {
            skl:get_tip()
          }
          local tooltip_data = {
            title = skl:get_title(),
            tip = table.concat(tip, "|n"),
            art = skl:get_ui_art(),
            icon_mask = skl.icon_mask,
            sub_title = "|cffafafaf宝石槽"
          }
          self:extooltip(tooltip_data, "skill_icon", "top")
          return
        end
      end
      if self.showing_skill then
        local skl = self.showing_skill
        local tip = {
          skl:get_tip()
        }
        if ret_data["使用中"] then
          tip[#tip + 1] = "|r<使用中>"
        end
        local tooltip_data = {
          title = skl:get_title(),
          tip = table.concat(tip, "|n"),
          art = skl:get_ui_art(),
          icon_mask = skl.icon_mask,
          sub_title = "|cffafafaf" .. table.concat(skl["可装备部位"], ",")
        }
        self:extooltip(tooltip_data, "skill_icon", "top")
      elseif panel["背包面板"].is_show then
        self:only_tip("点击此处自动佩戴推荐装备", "top")
      end
    end,
    showing_skill = nil
  }
end
local icon_cache = {}
for i = 9, #XLS["存档_宝石槽位配置"] do
  local cfg = XLS["存档_宝石槽位配置"][i]
  if cfg then
    ret_data["魔女装备"]["宝石面板"]["icon" .. i] = {
      type = "button",
      x = 0,
      y = 0,
      w = 42,
      h = 42,
      normal_image = "UI\\存档图鉴\\魔女装备\\道具框.tga",
      icon = {
        type = "texture",
        normal_image = "",
        x = -2,
        y = -2,
        w = 46,
        h = 46,
        level = 1
      },
      lock_icon = {
        level = 2,
        type = "texture",
        normal_image = "UI\\存档图鉴\\魔女装备\\宝石\\小锁.tga",
        is_show = false,
        w = 19,
        h = 24,
        x = 11,
        y = 11
      },
      level = 2,
      slot_id = i,
      on_button_clicked = function(self)
        local panel = self.parent.parent
        if self.showing_skill and panel["背包面板"].is_show then
          client.send_message({
            type = "魔女装备",
            func_name = "pick",
            params = {
              self.slot_id
            }
          })
          self:set_enable(false, true)
          ui.wait_path("script\\界面\\UI\\resources\\存档.lua:4139")(1000, function()
            self:set_enable(true, true)
          end)
        elseif panel["背包面板"].is_show then
          local list = game.player.self:event_dispatch("玩家-获取魔女背包物品", game.player.self)
          if not list then
            return
          end
          local slot_types = XLS["存档_宝石槽位配置By槽位号"]
          local best
          for _, data in ipairs(list) do
            if data.XLSdata and data.XLSdata["可装备部位"] and table.indexOf(data.XLSdata["可装备部位"], slot_types[self.slot_id]["槽位类型"]) ~= -1 and not data["使用中"] and (not best or data.XLSdata["价值"] > best.XLSdata["价值"]) then
              best = data
            end
          end
          if best then
            client.send_message({
              type = "魔女装备",
              func_name = "wear",
              params = {
                best["格子号"],
                self.slot_id
              }
            })
            self:set_enable(false, true)
            ui.wait_path("script\\界面\\UI\\resources\\存档.lua:4164")(1000, function()
              self:set_enable(true, true)
            end)
          else
            UI.popup("未找到可镶嵌的宝石")
          end
        end
        if panel["强化面板"].is_show then
          panel["强化面板"]:event_notify("try_add_item", self.slot_id)
        end
      end,
      set_skill = function(self, skill)
        local slotid = self.slot_id
        local cfg = XLS["存档_宝石槽位配置By槽位号"][slotid]
        local self_level = game.player.self:get_data("魔女宝石槽位解锁数", 0)
        local is_unlock = self_level >= cfg["解锁等级"]
        self.showing_skill = skill
        if skill then
          local art = skill:get_ui_art()
          icon_cache[art] = icon_cache[art] or blp_sector(art, 32, 32, 32, 0, 360)
          self:set_normal_image(icon_cache[art])
        else
          local texture = game.instance:event_dispatch("获取装备格子默认贴图", self.slot_id)
          self:set_normal_image(texture or "")
        end
        if is_unlock then
          self.lock_icon:hide()
        else
          self.lock_icon:show()
        end
      end,
      on_button_mouse_enter = function(self)
        local slotid = self.slot_id
        local cfg = XLS["存档_宝石槽位配置By槽位号"][slotid]
        local self_level = game.player.self:get_data("魔女宝石槽位解锁数", 0)
        local is_unlock = self_level >= cfg["解锁等级"]
        local panel = self.parent.parent
        if self.showing_skill then
          local skl = self.showing_skill
          local tip = {
            skl:get_tip()
          }
          if ret_data["使用中"] then
            tip[#tip + 1] = "|r<使用中>"
          end
          local tooltip_data = {
            title = skl:get_title(),
            tip = table.concat(tip, "|n"),
            art = skl:get_ui_art(),
            icon_mask = skl.icon_mask,
            sub_title = "|cffafafaf" .. table.concat(skl["可装备部位"], ",")
          }
          self:extooltip(tooltip_data, "skill_icon", "top")
        elseif panel["背包面板"].is_show then
          if is_unlock then
            self:only_tip("点击此处自动镶嵌推荐宝石", "top")
          else
            self:only_tip("解锁后可镶嵌宝石|n在<存档-通关积分>处可以兑换开孔器", "top")
          end
        end
      end,
      showing_skill = nil
    }
  else
    break
  end
end
ret_data["魔女装备"]["装备面板"].refresh_panel = function(self)
  local i = 1
  while self["icon" .. i] do
    local skl = game.player.self:event_dispatch("玩家-获取槽位的魔女装备", game.player.self, self["icon" .. i].slot_id)
    self["icon" .. i]:set_skill(skl)
    i = i + 1
  end
end
ret_data["魔女装备"]["宝石面板"].refresh_panel = function(self)
  local i = 9
  while self["icon" .. i] do
    local skl = game.player.self:event_dispatch("玩家-获取槽位的魔女装备", game.player.self, self["icon" .. i].slot_id)
    self["icon" .. i]:set_skill(skl)
    i = i + 1
  end
end
ret_data["魔女装备"]["背包面板"].on_button_clicked = function(self, btn)
  if not btn then
    return
  end
  if btn.action == "背包筛选" then
    self.item_filter = btn.item_filter
    if self.cur_tab_btn then
      self.cur_tab_btn:set_normal_image("UI\\存档图鉴\\魔女装备\\小切页暗.tga")
      self.cur_tab_btn.auto_text.normal_color, self.cur_tab_btn.auto_text.hover_color = self.cur_tab_btn.auto_text.hover_color, self.cur_tab_btn.auto_text.normal_color
      self.cur_tab_btn.auto_text:set_color(self.cur_tab_btn.auto_text.normal_color)
    end
    self.cur_tab_btn = btn
    btn:set_normal_image("UI\\存档图鉴\\魔女装备\\小切页亮.tga")
    self.cur_tab_btn.auto_text.normal_color, self.cur_tab_btn.auto_text.hover_color = self.cur_tab_btn.auto_text.hover_color, self.cur_tab_btn.auto_text.normal_color
    self.cur_tab_btn.auto_text:set_color(self.cur_tab_btn.auto_text.normal_color)
    self:event_notify("refresh_panel", true)
    if self.parent["合成面板"].is_show then
      self.parent["合成面板"]:event_notify("refresh_panel", true)
    end
  end
end
ret_data["魔女装备"]["背包面板"].refresh_panel = function(self, is_page_change)
  if not self.item_filter then
    self["筛选按钮_装备"]:event_notify("on_button_clicked")
    return
  end
  local list = game.player.self:event_dispatch("玩家-获取魔女背包物品", game.player.self)
  if not list then
    return
  end
  local empty_count = 0
  local zb_count = 0
  local bs_count = 0
  for i = #list + 1, game.player.self:get_save_balance("背包格子数") do
    list[i] = {empty_id = i}
    empty_count = empty_count + 1
  end
  local total_count = game.player.self:get_save_balance("背包格子数")
  local filter = self.item_filter
  for i = #list, 1, -1 do
    local data = list[i]
    if data.XLSdata then
      if data.XLSdata["分类"] == "装备" then
        zb_count = zb_count + 1
      elseif data.XLSdata["分类"] == "宝石" then
        bs_count = bs_count + 1
      end
      if data.XLSdata["分类"] ~= filter then
        table.remove(list, i)
      end
    end
  end
  if self.parent["合成面板"].is_show then
    local counter = {}
    for i = 1, #list do
      local data = list[i]
      if data.XLSdata then
        local name = data.XLSdata["名称"]
        if not counter[name] then
          counter[name] = 0
        end
        if not data["使用中"] and not data["收藏"] then
          counter[name] = counter[name] + 1
        end
      end
    end
    table.sort(list, function(a, b)
      if a.XLSdata and not b.XLSdata then
        return true
      end
      if not a.XLSdata and b.XLSdata then
        return false
      end
      if not a.XLSdata and not b.XLSdata then
        return a.empty_id < b.empty_id
      end
      if not a.XLSdata["三合一目标"] and b.XLSdata["三合一目标"] then
        return false
      end
      if a.XLSdata["三合一目标"] and not b.XLSdata["三合一目标"] then
        return true
      end
      local counta, countb = counter[a.XLSdata["名称"]] or 0, counter[b.XLSdata["名称"]] or 0
      if counta ~= countb then
        return counta > countb
      end
      if a["使用中"] and not b["使用中"] then
        return false
      end
      if not a["使用中"] and b["使用中"] then
        return true
      end
      if a["收藏"] and not b["收藏"] then
        return false
      end
      if not a["收藏"] and b["收藏"] then
        return true
      end
      local va = a.XLSdata["价值"] or 0
      local vb = b.XLSdata["价值"] or 0
      if va ~= vb then
        return va > vb
      end
      return a.XLSdata["名称"] < b.XLSdata["名称"]
    end)
  else
    table.sort(list, function(a, b)
      if a.XLSdata and not b.XLSdata then
        return true
      end
      if not a.XLSdata and b.XLSdata then
        return false
      end
      if not a.XLSdata and not b.XLSdata then
        return a.empty_id < b.empty_id
      end
      if a["使用中"] and not b["使用中"] then
        return true
      end
      if not a["使用中"] and b["使用中"] then
        return false
      end
      if a["收藏"] and not b["收藏"] then
        return true
      end
      if not a["收藏"] and b["收藏"] then
        return false
      end
      local va = a.XLSdata["价值"] or 0
      local vb = b.XLSdata["价值"] or 0
      if va ~= vb then
        return va > vb
      end
      return a.XLSdata["名称"] < b.XLSdata["名称"]
    end)
  end
  local extra_list = game.player.self:event_dispatch("玩家-获取临时背包列表", game.player.self)
  if extra_list and 0 < #extra_list then
    for i = 1, #extra_list do
      list[#list + 1] = extra_list[i]
      extra_list[i].lock_icon = {is_show = true}
    end
  end
  local cury = is_page_change and 0 or self.container.scroll_y
  self.container:event_notify("reset_showing", list, not is_page_change)
  self.container:set_scroll_y(cury, true)
  if extra_list and 0 < #extra_list then
    self.extra_text:set_text(string.format("装备已用:%d  宝石已用:%d  总容量:%d/%d |cffdb5959(+%d)", zb_count, bs_count, zb_count + bs_count, total_count, #extra_list))
  else
    self.extra_text:set_text(string.format("装备已用:%d  宝石已用:%d  总容量:%d/%d", zb_count, bs_count, zb_count + bs_count, total_count))
  end
end
ret_data["魔女装备"].on_panel_active = function(self)
  if not self.showing_tabs then
    self["TAB按钮_装备"]:event_notify("on_button_clicked")
  end
  for _, tabname in ipairs(self.showing_tabs or {}) do
    if self[tabname] then
      self[tabname]:show()
      self[tabname]:event_notify("refresh_panel", true)
    end
  end
end
ret_data["魔女装备"]["合成面板"].refresh_panel = function(self, data)
  if self.refresh_clock and game.clock() - self.refresh_clock < 20 then
    return
  end
  self.refresh_clock = game.clock()
  local player = game.player.self
  if self.parent["背包面板"].item_filter == "宝石" then
    self.help_btn:show()
    self.checkbox1:show()
    self.tag1:show()
    self.tag2:show()
    self.tip_texture:hide()
    for i = 1, 2 do
      local tag = self["tag" .. i]
      if tag then
        local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
        tag.value:set_text(value)
      end
    end
  else
    self.help_btn:hide()
    self.checkbox1:hide()
    self.tag1:hide()
    self.tag2:hide()
    self.tip_texture:show()
  end
  for i = 1, 4 do
    local btn = self["btn" .. i]
    if btn then
      btn.showing_data = nil
      btn.icon:set_normal_image("")
    end
  end
  for i = 1, 3 do
    local texture = self["high_light_" .. i]
    if texture then
      texture:hide()
    end
  end
  self:event_notify("refresh_cost_val")
  if data and type(data) ~= "boolean" then
    self.btn4.showing_data = data
    self.btn4.icon:set_normal_image(data.XLSdata["图标"])
  else
    self.bg_model:hide()
  end
end
ret_data["魔女装备"]["合成面板"].refresh_cost_val = function(self)
  local cost_list = {}
  local btn
  for i = 1, 3 do
    if self["btn" .. i].showing_data then
      btn = self["btn" .. i]
      break
    end
  end
  if self.parent["背包面板"].item_filter == "装备" then
    if btn then
      cost_list[#cost_list + 1] = {
        name = "梦华",
        count = btn.showing_data.XLSdata["合成消耗"]
      }
    end
  elseif self.parent["背包面板"].item_filter == "宝石" then
    if self.checkbox1.is_check then
      if btn then
        local supple_count = 3
        for i = 1, 3 do
          if self["btn" .. i].showing_data then
            supple_count = supple_count - 1
          end
        end
        local teir = btn.showing_data.XLSdata["等阶"]
        if 0 < supple_count then
          local basev = 3 ^ (teir - 1)
          cost_list[#cost_list + 1] = {
            name = "宝石粉尘",
            count = supple_count * basev
          }
        end
        cost_list[#cost_list + 1] = {
          name = "幻彩水晶",
          count = 3 ^ teir
        }
      end
    elseif btn then
      cost_list[#cost_list + 1] = {
        name = "梦华",
        count = btn.showing_data.XLSdata["合成消耗"]
      }
    end
  end
  if 0 < #cost_list then
    self.cost_title:show()
    local basex = self.cost_title.x + 30
    local curx = basex
    local cury = self.cost_title.y + self.cost_title:get_height() + 5
    for index, data in ipairs(cost_list) do
      local icon = self["cost_icon" .. index]
      if not icon then
        icon = class.texture:builder({
          type = "texture",
          x = curx,
          y = cury,
          w = 32,
          h = 32,
          normal_image = game.get_resource_art(data.name),
          level = 2,
          parent = self
        })
        self["cost_icon" .. index] = icon
      end
      icon:set_normal_image(game.get_resource_art(data.name))
      icon:set_position(curx, cury)
      icon:show()
      curx = curx + 32 + 5
      local text = self["cost_text" .. index]
      if not text then
        text = class.text:builder({
          type = "text",
          text = data.count,
          color = color(255, 255, 255, 255),
          font_size = 12,
          align = "left",
          x = curx,
          y = cury,
          w = 100,
          h = 32,
          level = 2,
          parent = self
        })
        self["cost_text" .. index] = text
      end
      local fn, fv = game.get_attr_val_fmt(data.name, data.count)
      local _, has = game.get_attr_val_fmt(data.name, data.name == "梦华" and game.player.self:get_score(data.name) or game.player.self:get_save_balance(data.name))
      text:set_text(string.format("%s x %s (持有 %s)", fn, fv, has))
      text:set_position(curx, cury)
      text:show()
      curx = basex
      cury = cury + 32 + 3
    end
    self.confirm_btn:set_position(self.confirm_btn.x, cury + 20)
  end
  if #cost_list == 0 then
    self.cost_title:hide()
  end
  local i = #cost_list + 1
  while self["cost_icon" .. i] do
    self["cost_icon" .. i]:hide()
    self["cost_text" .. i]:hide()
    i = i + 1
  end
end
ret_data["魔女装备"]["合成面板"].try_add_item = function(self, data, bag_btn)
  if not data.XLSdata["三合一目标"] or data.XLSdata["三合一目标"] == "" then
    UI.popup("该物品无法合成")
    return
  end
  local require_name, empty_slot
  for i = 1, 3 do
    local btn = self["btn" .. i]
    if btn.showing_data == data then
      btn.showing_data = nil
      btn.icon:set_normal_image("")
      local texture = self["high_light_" .. i]
      texture:hide()
      data.mask_image = nil
      bag_btn:clone_data(data)
      self:event_notify("refresh_cost_val")
      return
    end
    if btn.showing_data then
      require_name = require_name or btn.showing_data.XLSdata["三合一目标"]
    else
      empty_slot = empty_slot or i
    end
  end
  if not empty_slot then
    UI.popup("已经放入了3件物品")
    return
  end
  if self.parent["背包面板"].item_filter == "宝石" then
    local flag = false
    if require_name and data.XLSdata["三合一目标"] == require_name then
      flag = true
    end
    if not flag then
      local require_teir, require_slot_type
      for i = 1, 3 do
        local btn = self["btn" .. i]
        if btn.showing_data then
          require_teir = require_teir or btn.showing_data.XLSdata["等阶"]
          require_slot_type = require_slot_type or table.concat(btn.showing_data.XLSdata["可装备部位"], ",")
        end
      end
      if require_teir then
        if data.XLSdata["等阶"] ~= require_teir then
          UI.popup("请选择相同等阶相同的宝石")
          return
        elseif not self.checkbox1.is_check and table.concat(data.XLSdata["可装备部位"], ",") ~= require_slot_type then
          UI.popup("请选择相同槽位颜色相同的宝石")
          return
        end
      end
    end
  elseif self.parent["背包面板"].item_filter == "装备" and require_name and data.XLSdata["三合一目标"] ~= require_name then
    UI.popup("请选择相同的装备")
    return
  end
  data.mask_image = "blend\\frame\\装备中.tga"
  bag_btn:clone_data(data)
  local btn = self["btn" .. empty_slot]
  btn.showing_data = data
  btn.icon:set_normal_image(data.XLSdata["图标"])
  local texture = self["high_light_" .. empty_slot]
  texture:show()
  self:event_notify("refresh_cost_val")
end
ret_data["魔女装备"]["合成面板"].on_button_clicked = function(self, btn)
  if not btn then
    return
  end
  if btn.showing_data then
    local showingdata = btn.showing_data
    btn.showing_data = nil
    btn.icon:set_normal_image("")
    for i = 1, 3 do
      local btn = self["btn" .. i]
      if not btn.showing_data then
        local texture = self["high_light_" .. i]
        texture:hide()
      end
    end
    showingdata.mask_image = nil
    if showingdata.showing_btn then
      showingdata.showing_btn:clone_data(showingdata)
    end
    self:event_notify("refresh_cost_val")
  elseif btn.action == "合成" then
    if self.parent["背包面板"].item_filter == "宝石" then
      local args = {}
      local datas = {}
      for i = 1, 3 do
        local btn = self["btn" .. i]
        if not self.checkbox1.is_check and (not btn.showing_data or not btn.showing_data["格子号"]) then
          UI.popup("合成所需物品不足")
          return
        end
        if btn.showing_data then
          args[#args + 1] = btn.showing_data["格子号"]
          datas[#datas + 1] = btn.showing_data.XLSdata
        end
      end
      if self.checkbox1.is_check and #args == 0 then
        UI.popup("幻彩合成模式需要至少放入一颗素材宝石")
        return
      end
      if self.checkbox1.is_check then
        local cost = 3 ^ datas[1]["等阶"]
        if cost > game.player.self:get_save_balance("幻彩水晶") then
          UI.popup("幻彩水晶不足")
          return
        end
        local supple_count = 3
        for i = 1, 3 do
          if self["btn" .. i].showing_data then
            supple_count = supple_count - 1
          end
        end
        if 0 < supple_count then
          local basev = 3 ^ (datas[1]["等阶"] - 1)
          if game.player.self:get_save_balance("宝石粉尘") < supple_count * basev then
            UI.popup("宝石粉尘不足")
            return
          end
        end
      else
        local cost = datas[1]["合成消耗"]
        if cost > game.player.self:get_score("梦华") then
          UI.popup("梦华不足")
          return
        end
      end
      client.send_message({
        type = "魔女装备",
        func_name = "compose_diamond",
        params = {
          args,
          self.checkbox1.is_check
        }
      })
    else
      local args = {}
      for i = 1, 3 do
        local btn = self["btn" .. i]
        if not btn.showing_data or not btn.showing_data["格子号"] then
          UI.popup("合成所需物品不足")
          return
        end
        args[i] = btn.showing_data["格子号"]
      end
      local cost = self.btn1.showing_data.XLSdata["合成消耗"]
      if cost > game.player.self:get_score("梦华") then
        UI.popup("梦华不足")
        return
      end
      client.send_message({
        type = "魔女装备",
        func_name = "compose",
        params = {args}
      })
    end
    local model = self.bg_model
    model:show()
    model:play_animation("stand", "")
    btn:set_cd(0.5, 0.5)
  end
end
ret_data["魔女装备"]["合成面板"].on_button_mouse_enter = function(self, btn)
  if not btn then
    return
  end
  if btn.showing_data then
    local data = btn.showing_data
    local XLSdata = data and data.XLSdata
    if XLSdata then
      local skl = game.async_create_skill(XLSdata["名称"], {
        item_seed = data["物品种子"],
        owner_player = game.player.self
      })
      if not skl then
        return
      end
      local tip = {
        skl:get_tip()
      }
      if data["使用中"] then
        tip[#tip + 1] = "|r<使用中>"
      end
      local tooltip_data = {
        title = skl:get_title(),
        tip = table.concat(tip, "|n"),
        art = skl:get_ui_art(),
        icon_mask = skl.icon_mask,
        sub_title = "|cffafafaf" .. table.concat(XLSdata["可装备部位"], ",")
      }
      btn:extooltip(tooltip_data, "skill_icon", "top")
    end
  end
end
ret_data["魔女装备"]["转换面板"].refresh_panel = function(self, data)
  if self.refresh_clock and game.clock() - self.refresh_clock < 20 then
    return
  end
  self.refresh_clock = game.clock()
  local player = game.player.self
  local btn = self.btn1
  if btn then
    btn.showing_data = nil
    btn.icon:set_normal_image("")
  end
  for i = 1, 2 do
    local tag = self["tag" .. i]
    if tag then
      local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
      tag.value:set_text(value)
    end
  end
  self:event_notify("refresh_cost_val")
  if data and type(data) ~= "boolean" then
    self.btn1.showing_data = data
    self.btn1.icon:set_normal_image(data.XLSdata["图标"])
  else
    self.bg_model:hide()
  end
end
ret_data["魔女装备"]["转换面板"].refresh_cost_val = function(self)
  local cost_list = {}
  local btn = self.btn1
  if self.parent["背包面板"].item_filter == "宝石" and btn then
    cost_list[#cost_list + 1] = {
      name = "转换水晶",
      count = 1
    }
  end
  if 0 < #cost_list then
    self.cost_title:show()
    local basex = self.cost_title.x + 30
    local curx = basex
    local cury = self.cost_title.y + self.cost_title:get_height() + 5
    for index, data in ipairs(cost_list) do
      local icon = self["cost_icon" .. index]
      if not icon then
        icon = class.texture:builder({
          type = "texture",
          x = curx,
          y = cury,
          w = 32,
          h = 32,
          normal_image = game.get_resource_art(data.name),
          level = 2,
          parent = self
        })
        self["cost_icon" .. index] = icon
      end
      icon:set_normal_image(game.get_resource_art(data.name))
      icon:set_position(curx, cury)
      icon:show()
      curx = curx + 32 + 5
      local text = self["cost_text" .. index]
      if not text then
        text = class.text:builder({
          type = "text",
          text = data.count,
          color = color(255, 255, 255, 255),
          font_size = 12,
          align = "left",
          x = curx,
          y = cury,
          w = 100,
          h = 32,
          level = 2,
          parent = self
        })
        self["cost_text" .. index] = text
      end
      local fn, fv = game.get_attr_val_fmt(data.name, data.count)
      local _, has = game.get_attr_val_fmt(data.name, data.name == "梦华" and game.player.self:get_score(data.name) or game.player.self:get_save_balance(data.name))
      text:set_text(string.format("%s x %s (持有 %s)", fn, fv, has))
      text:set_position(curx, cury)
      text:show()
      curx = basex
      cury = cury + 32 + 3
    end
    self.confirm_btn:set_position(self.confirm_btn.x, cury + 20)
  end
  if #cost_list == 0 then
    self.cost_title:hide()
  end
  local i = #cost_list + 1
  while self["cost_icon" .. i] do
    self["cost_icon" .. i]:hide()
    self["cost_text" .. i]:hide()
    i = i + 1
  end
end
ret_data["魔女装备"]["转换面板"].try_add_item = function(self, data, bag_btn)
  if data.XLSdata["分类"] ~= "宝石" then
    UI.popup("该物品暂时无法转换")
    return
  end
  local empty_slot = 1
  data.mask_image = "blend\\frame\\装备中.tga"
  bag_btn:clone_data(data)
  local btn = self["btn" .. empty_slot]
  btn.showing_data = data
  btn.icon:set_normal_image(data.XLSdata["图标"])
  self:event_notify("refresh_cost_val")
end
ret_data["魔女装备"]["转换面板"].on_button_clicked = function(self, btn)
  if not btn then
    return
  end
  if btn.showing_data then
    local showingdata = btn.showing_data
    btn.showing_data = nil
    btn.icon:set_normal_image("")
    showingdata.mask_image = nil
    if showingdata.showing_btn then
      showingdata.showing_btn:clone_data(showingdata)
    end
    self:event_notify("refresh_cost_val")
  elseif btn.action == "转换" then
    local btn1 = self.btn1
    if not btn1.showing_data or not btn1.showing_data["格子号"] then
      UI.popup("未选择需要转换的物品")
      return
    end
    local args = btn1.showing_data["格子号"]
    local cost = 1
    if cost > game.player.self:get_save_balance("转换水晶") then
      UI.popup("转换水晶不足")
      return
    end
    client.send_message({
      type = "魔女装备",
      func_name = "reroll",
      params = {args}
    })
    local model = self.bg_model
    model:show()
    model:play_animation("stand", "")
    btn:set_cd(0.5, 0.5)
  end
end
ret_data["魔女装备"]["转换面板"].on_button_mouse_enter = function(self, btn)
  if not btn then
    return
  end
  if btn.showing_data then
    local data = btn.showing_data
    local XLSdata = data and data.XLSdata
    if XLSdata then
      local skl = game.async_create_skill(XLSdata["名称"], {
        item_seed = data["物品种子"],
        owner_player = game.player.self
      })
      if not skl then
        return
      end
      local tip = {
        skl:get_tip()
      }
      if data["使用中"] then
        tip[#tip + 1] = "|r<使用中>"
      end
      local tooltip_data = {
        title = skl:get_title(),
        tip = table.concat(tip, "|n"),
        art = skl:get_ui_art(),
        icon_mask = skl.icon_mask,
        sub_title = "|cffafafaf" .. table.concat(XLSdata["可装备部位"], ",")
      }
      btn:extooltip(tooltip_data, "skill_icon", "top")
    end
  end
end
ret_data["飘浮灵图鉴按钮"] = {
  type = "button",
  w = 64,
  h = 64,
  normal_image = "UI\\存档图鉴\\飘浮灵\\框底.tga",
  mask = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\飘浮灵\\蓝色框.tga",
    level = 0
  },
  lock_mask = {
    type = "texture",
    normal_image = "",
    level = 1
  },
  count_text = {
    type = "text",
    text = "999ｙ",
    w = 60,
    h = 60,
    font_size = 8,
    align = "bottomright",
    shadow = true,
    level = 2
  },
  star_text = {
    type = "text",
    text = "☆☆☆☆☆",
    w = 64,
    h = 80,
    font_size = 8,
    align = "bottom",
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
    local player = game.player.self
    local data = self.mirror_data
    if data.on_tooltip_icon then
      data:on_tooltip_icon(self)
    end
  end,
  on_button_clicked = function(self, btn)
    if not self.mirror_data then
      return
    end
    if self.showing_ani_timer then
      return
    end
    local data = self.mirror_data
    if self.parent.parent.parent["图鉴面板"].is_show then
      self.parent.parent.parent["图鉴面板"].selected_data = data.xlsdata
      self.parent.parent.parent["图鉴面板"]:event_notify("refresh_panel")
    end
    if data.on_ui_clicked then
      data:on_ui_clicked(self)
    end
  end,
  on_button_begin_drag = function(self, btn)
    if not self.mirror_data then
      return
    end
    if not self.parent.parent.parent["装备面板"].is_show then
      return false
    end
    local data = self.mirror_data
    if data.on_ui_begin_drag then
      return data:on_ui_begin_drag(self)
    end
  end,
  on_button_drag_and_drop = function(self, target_btn)
    if not self.mirror_data then
      return
    end
    if not target_btn then
      return
    end
    local data = self.mirror_data
    if data.on_ui_drag_and_drop then
      data:on_ui_drag_and_drop(self, target_btn)
    end
  end
}
local get_star_text = function(teir, max_star, colors)
  max_star = max_star or 5
  colors = colors or {
    "|cffffffff",
    "|cff95d17d",
    "|cff59d2db",
    "|cff9159db",
    "|cffdb8259",
    "|cffdb5959"
  }
  local color = colors[math.max(1, (teir - 1) // max_star + 1)]
  local star = (teir - 1) % max_star + 1
  if teir == 0 then
    star = 0
  end
  local str = color
  for i = 1, max_star do
    if i <= star then
      str = str .. "★"
    else
      str = str .. "☆"
    end
  end
  return str
end
ret_data["飘浮灵"] = {
  type = "panel",
  x = 185,
  y = 0,
  w = 1121,
  h = 800,
  tag1 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 975,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "通用飘浮灵碎片",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("通用飘浮灵碎片"),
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
  on_button_clicked = function(self, btn)
    if not btn then
      return
    end
    if btn.action == "切换TAB" then
      self["背包面板"]:hide()
      self["装备面板"]:hide()
      self["图鉴面板"]:hide()
      for _, tabname in ipairs(btn.TAB_NAME) do
        if self[tabname] then
          local show_event = not self[tabname].is_show
          self[tabname]:show()
          if show_event then
            self[tabname]:event_notify("on_sub_panel_show")
          end
          self[tabname]:event_notify("refresh_panel")
        end
      end
      self.showing_tabs = btn.TAB_NAME
      if self.cur_tab_btn then
        self.cur_tab_btn:set_normal_image("UI\\存档图鉴\\魔女装备\\切页暗.tga")
        self.cur_tab_btn.auto_text.normal_color, self.cur_tab_btn.auto_text.hover_color = self.cur_tab_btn.auto_text.hover_color, self.cur_tab_btn.auto_text.normal_color
        self.cur_tab_btn.auto_text:set_color(self.cur_tab_btn.auto_text.normal_color)
      end
      self.cur_tab_btn = btn
      btn:set_normal_image("UI\\存档图鉴\\魔女装备\\切页亮.tga")
      btn.auto_text.normal_color, btn.auto_text.hover_color = btn.auto_text.hover_color, btn.auto_text.normal_color
      btn.auto_text:set_color(btn.auto_text.normal_color)
      self:event_notify("refresh_panel", true)
    elseif btn.action == "add_resource" and game.config.admin and ui.is_holding("K") then
      client.send_message({
        type = "快捷指令",
        func_name = "cmd",
        params = {
          "add_sb " .. btn.resource_name .. " 10000"
        }
      })
    elseif btn.action == "add_score" and game.config.admin and ui.is_holding("K") then
      client.send_message({
        type = "快捷指令",
        func_name = "cmd",
        params = {
          "add_score " .. btn.resource_name .. " 10000"
        }
      })
    end
  end
}
ret_data["飘浮灵"].refresh_panel = function(self)
  local player = game.player.self
  for i = 1, 1 do
    local tag = self["tag" .. i]
    if tag then
      local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
      tag.value:set_text(value)
    end
  end
end
ret_data["飘浮灵"].on_panel_active = function(self)
  if not self.showing_tabs then
    self["TAB按钮_装备"]:event_notify("on_button_clicked")
  end
  for _, tabname in ipairs(self.showing_tabs or {}) do
    if self[tabname] then
      self[tabname]:show()
      self[tabname]:event_notify("refresh_panel", true)
    end
  end
end
ret_data["飘浮灵"].on_button_mouse_enter = function(self, btn)
  if not btn then
    return
  end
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
ret_data["飘浮灵"]["TAB按钮_装备"] = {
  type = "button",
  x = 2,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "出战 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "背包面板",
    "装备面板"
  },
  level = 0
}
ret_data["飘浮灵"]["TAB按钮_图鉴"] = {
  type = "button",
  x = 107,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "图鉴 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "背包面板",
    "图鉴面板"
  },
  level = 0
}
ret_data["飘浮灵"]["背包面板"] = {
  type = "panel",
  x = 591,
  y = 142,
  w = 522,
  h = 595,
  normal_image = "UI\\存档图鉴\\魔女装备\\装备底板.tga",
  scroll_bg = {
    type = "button",
    x = 536,
    y = -49,
    w = 8,
    h = 646,
    normal_image = "UI\\存档图鉴\\滚轮槽.tga",
    level = 1,
    is_scroll_static = true,
    message_stop = true,
    is_scroll_button = true,
    tag = "bg",
    on_button_clicked = function(self)
      self.parent.btn_scroll:event_notify("on_button_update_drag")
    end
  },
  btn_scroll = {
    type = "button",
    x = 526,
    y = -49,
    w = 28,
    h = 57,
    normal_image = "UI\\存档图鉴\\滚轮.tga",
    hover_image = "UI\\存档图鉴\\滚轮亮.tga",
    start_y = -49 + 35,
    end_y = -49 + 646 - 35,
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
      local container = self.parent.container
      local ox, oy = container:get_real_position()
      y = y - oy
      y = math.range(y, self.start_y, self.end_y)
      local progress = (y - self.start_y) / (self.end_y - self.start_y)
      container:set_scroll_y(progress * (container:get_child_max_y() - container.h))
      return false
    end
  },
  container = {
    type = "panel",
    x = 2,
    y = 2,
    w = 518,
    h = 591,
    icon_count = 40,
    scroll_data_showing = {},
    is_scroll = true,
    not_scroll_button = true,
    scroll_interval_y = 400,
    scroll_ani = true,
    _view_port_flag = true,
    _cur_icon_count = 0,
    get_child_max_y = function(self)
      if not self.scroll_data_showing or #self.scroll_data_showing == 0 then
        return ret_data["飘浮灵图鉴按钮"].h
      end
      return self.scroll_data_showing[#self.scroll_data_showing].y + ret_data["飘浮灵图鉴按钮"].h * 1.6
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
        self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:5360")(16, function()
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
        if not showing_data[data] and data.y + ret_data["飘浮灵图鉴按钮"].h >= self.scroll_y and data.y <= self.scroll_y + self.h then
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
            local controldata = table.clone(ret_data["飘浮灵图鉴按钮"])
            controldata.parent = self
            control = class[ret_data["飘浮灵图鉴按钮"].type]:builder(controldata)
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
    end
  },
  refresh_panel = function(self)
    local showing = {}
    local p = self.container
    p.scroll_data_showing = showing
    local line_count = 5
    local start_x = 16
    local space_x = 104
    local start_y = 16
    local space_y = 114
    game.instance:event_notify("UI-存档面板-飘浮灵列表填充", showing)
    for i, obj in ipairs(showing) do
      local id = i - 1
      obj.x = start_x + space_x * (id % line_count)
      obj.y = start_y + space_y * (id // line_count)
      obj.is_show = true
    end
    for i = 1, p._cur_icon_count do
      local icon = p["icon" .. i]
      if icon then
        icon:clone_data(nil)
      end
    end
    p:set_scroll_y(0, true)
    p:event_notify("force_refresh_scroll_button")
    for i = 1, p._cur_icon_count do
      local btn = p["icon" .. i]
      if btn and btn.is_show then
        if btn.showing_ani_timer then
          btn.showing_ani_timer:remove()
        end
        do
          local tx, ty = btn.x, btn.y
          if btn.showing_ani_timer then
            btn.showing_ani_timer:remove()
          end
          local v = {
            x = tx - btn.w * 0.5,
            a = 0
          }
          local vTween = tween.new(190, v, {x = tx, a = 1}, tween.easing.inCubic)
          btn:set_position(v.x, ty)
          btn:set_alpha(v.a)
          btn.showing_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\存档.lua:5489")(16, function(timer)
            local f = vTween:update(timer.interval or 16)
            btn:set_position(v.x, btn.y)
            btn:set_alpha(v.a)
            if f then
              btn.showing_ani_timer:remove()
              btn.showing_ani_timer = nil
            end
          end)
        end
      end
    end
  end
}
ret_data["飘浮灵"]["装备面板"] = {
  type = "panel",
  bg1 = {
    type = "texture",
    w = 572,
    h = 669,
    x = 6,
    y = 123,
    normal_image = "UI\\存档图鉴\\飘浮灵\\装备合并底板.tga",
    level = 0
  },
  icon1 = {
    type = "texture",
    w = 60,
    h = 60,
    x = 73,
    y = 186,
    normal_image = "",
    level = 1
  },
  icon2 = {
    type = "texture",
    w = 60,
    h = 60,
    x = 73,
    y = 476,
    normal_image = "",
    level = 1
  },
  icon3 = {
    type = "texture",
    w = 60,
    h = 60,
    x = 73,
    y = 661,
    normal_image = "",
    level = 1
  },
  title1 = {
    type = "text",
    w = 130,
    h = 17,
    x = 41,
    y = 281,
    text = "第一个飘浮灵",
    font_size = 11,
    align = "center",
    shadow = true,
    level = 1
  },
  title2 = {
    type = "text",
    w = 130,
    h = 17,
    x = 41,
    y = 571,
    text = "第二个飘浮灵",
    font_size = 11,
    align = "center",
    shadow = true,
    level = 1
  },
  title3 = {
    type = "text",
    w = 130,
    h = 17,
    x = 41,
    y = 756,
    text = "第三飘浮灵",
    font_size = 11,
    align = "center",
    shadow = true,
    level = 1
  },
  teir_text1 = {
    type = "text",
    w = 135,
    h = 28,
    x = 36,
    y = 250,
    text = "★★★★☆",
    font_size = 12,
    align = "center",
    shadow = true,
    level = 1
  },
  teir_text2 = {
    type = "text",
    w = 135,
    h = 28,
    x = 36,
    y = 540,
    text = "★★★★☆",
    font_size = 12,
    align = "center",
    shadow = true,
    level = 1
  },
  teir_text3 = {
    type = "text",
    w = 135,
    h = 28,
    x = 36,
    y = 725,
    text = "★★★★☆",
    font_size = 12,
    align = "center",
    shadow = true,
    level = 1
  },
  help_tip1 = {
    type = "text",
    x = 179,
    y = 214,
    w = 378,
    h = 108,
    text = "未解锁",
    align = "auto_newline",
    font_size = 12,
    shadow = true,
    level = 2
  },
  help_tip2 = {
    type = "text",
    x = 179,
    y = 462,
    w = 378,
    h = 108,
    text = "未解锁",
    align = "auto_newline",
    font_size = 12,
    shadow = true,
    level = 2
  },
  help_tip3 = {
    type = "text",
    x = 179,
    y = 647,
    w = 378,
    h = 108,
    text = "未解锁",
    align = "auto_newline",
    font_size = 11,
    shadow = true,
    level = 2
  },
  drag_btn1 = {
    type = "button",
    x = 8,
    y = 119,
    w = 568,
    h = 289,
    action = "装备飘浮灵",
    slotid = 1,
    level = 5
  },
  drag_btn2 = {
    type = "button",
    x = 8,
    y = 421,
    w = 568,
    h = 186,
    action = "装备飘浮灵",
    slotid = 2,
    level = 5
  },
  drag_btn3 = {
    type = "button",
    x = 8,
    y = 614,
    w = 568,
    h = 175,
    action = "装备飘浮灵",
    slotid = 3,
    level = 5
  },
  refresh_panel = function(self, ...)
    local player = game.player.self
    for i = 1, 3 do
      local id = player:get_save_balance("携带飘浮灵" .. i)
      local data = XLS["存档_飘浮灵By存档ID"][id]
      local icon = self["icon" .. i]
      local title = self["title" .. i]
      local help_tip = self["help_tip" .. i]
      local teir_text = self["teir_text" .. i]
      if data then
        icon:set_normal_image(data["图标"])
        local lvl = player:get_save_balance("飘浮灵星级" .. id)
        title:set_text(data["标题"] .. " lv." .. lvl)
        teir_text:set_text(get_star_text(lvl))
        if i == 1 then
          local str = {}
          str[#str + 1] = string.format("伤害比例:%.0f%%", data["伤害比例"] + lvl * data["伤害比例递增"])
          local skl = player.hero and player.hero:find_skill(7, "英雄")
          if skl then
            str[#str + 1] = skl:get_base_title() .. "  " .. game.skill_class.get_tip(skl)
          end
          help_tip:set_text(table.concat(str, "\n"))
        else
          local skl = player.hero and player.hero:find_skill(i - 1, "飘浮灵")
          if skl then
            help_tip:set_text(skl:get_base_title() .. "  " .. skl:get_tip())
          end
        end
      else
        local max_slot = 1 + player:get_data("飘浮灵助阵数量", 0)
        if i > max_slot then
          icon:set_normal_image("UI\\存档图鉴\\飘浮灵\\锁.tga")
          title:set_text("<待解锁>")
          teir_text:set_text(get_star_text(0))
          help_tip:set_text("<后续更新解锁该槽位>")
        elseif not data and 0 < id then
          icon:set_normal_image("")
          title:set_text("<数据错误>")
          teir_text:set_text(get_star_text(0))
          help_tip:set_text("<数据错误>")
        else
          icon:set_normal_image("UI\\存档图鉴\\飘浮灵\\锁.tga")
          title:set_text("<可装备>")
          teir_text:set_text(get_star_text(0))
          help_tip:set_text("<在右侧列表中将飘浮灵拖拽到此处装备>")
        end
      end
    end
  end
}
ret_data["飘浮灵"]["图鉴面板"] = {
  type = "panel",
  bg_model = {
    type = "model2",
    w = 591,
    h = 684,
    x = 0,
    y = 116,
    level = 0,
    model = "1c7ae0c25d2a920f.mdx",
    panimation = "Stand",
    point = {
      0,
      0,
      0
    },
    camera_source = {
      170,
      0,
      160
    },
    camera_target = {
      0,
      0,
      80
    }
  },
  confirm_btn = {
    type = "button",
    x = 230,
    y = 704,
    w = 144,
    h = 33,
    normal_image = "UI\\存档图鉴\\飘浮灵\\升星.tga",
    hover_image = "UI\\存档图鉴\\飘浮灵\\升星亮.tga",
    action = "飘浮灵升星",
    level = 1
  },
  cost_text = {
    type = "text",
    x = 0,
    y = 0,
    h = 40,
    w = 591,
    text = "升星碎片: 0/0",
    shadow = true,
    font_size = 12,
    align = "center",
    level = 1
  },
  attr_text = {
    type = "text",
    x = 75,
    y = 0,
    w = 440,
    h = 40,
    text = "攻击频率: 0.0次/秒  攻击距离: 0.0  伤害比例: 0%",
    shadow = true,
    font_size = 9,
    align = "auto_height",
    level = 2
  },
  attr_bg = {
    type = "texture",
    x = 65,
    y = 0,
    w = 460,
    h = 40,
    normal_image = "core\\黑50.blp",
    level = 1
  },
  star_text = {
    type = "text",
    x = 75,
    y = 160,
    h = 40,
    w = 440,
    text = "★★★★☆",
    font_size = 14,
    align = "top",
    shadow = true,
    level = 1
  },
  title_bg = {
    type = "texture",
    x = 158,
    y = 125,
    w = 275,
    h = 63,
    normal_image = "UI\\存档图鉴\\飘浮灵\\标题底板.tga",
    level = 1
  },
  title_text = {
    type = "text",
    x = 158,
    y = 135,
    w = 275,
    h = 35,
    text = "飘浮灵名称",
    font_size = 13,
    align = "top",
    shadow = true,
    level = 2
  },
  refresh_panel = function(self, ...)
    local selected
    local player = game.player.self
    local data = self.selected_data
    data = data or XLS["存档_飘浮灵By存档ID"][1]
    if not data then
      return
    end
    local spacey = 15
    local cury = self.confirm_btn.y - spacey
    local cur_level = player:get_save_balance("飘浮灵星级" .. data["存档ID"])
    if cur_level == 0 then
      self.cost_text:hide()
    elseif cur_level >= data["最大星级"] then
      self.cost_text:set_text("已满星")
      self.cost_text:show()
      local h = self.cost_text:get_height()
      self.cost_text:set_position(self.cost_text.x, cury - h)
      cury = cury - h - spacey
    else
      local cost = data["升星碎片基数"] + data["升星碎片递增"] * (cur_level - 1)
      local has1 = player:get_save_balance("飘浮灵碎片" .. data["存档ID"])
      local has2 = player:get_save_balance("通用飘浮灵碎片")
      local enough = cost <= has1 + has2
      if enough then
        if cost <= has1 then
          self.cost_text:set_text(string.format("升星碎片: |cff84e65e%d/%d", cost, has1))
        else
          self.cost_text:set_text(string.format("升星碎片: |cffe6ab5e%d/%d + 通用碎片x%d", cost, has1, cost - has1))
        end
      else
        self.cost_text:set_text(string.format("升星碎片(不足): |cffe6795e%d/%d", cost, has1))
      end
      self.cost_text:show()
      local h = self.cost_text:get_height()
      self.cost_text:set_position(self.cost_text.x, cury - h)
      cury = cury - h - spacey
    end
    local str = {}
    str[#str + 1] = string.format("攻击频率: %.1f次/秒  攻击距离: %.1f  伤害比例: %.0f%%", data["攻击频率"], data["攻击距离"], data["伤害比例"] + (math.max(1, cur_level) - 1) * data["伤害比例递增"])
    str[#str + 1] = "加成属性:(未出战也生效)"
    for i = 1, 6 do
      local name = data["属性名" .. i]
      local value = data["属性值" .. i]
      if name and name ~= "" and value and value ~= 0 then
        str[#str + 1] = game.get_attr_add_fmt(name, value * math.max(cur_level, 1))
      end
    end
    local sklname = data["技能1"] ~= "" and data["技能1"] or data["技能2"] ~= "" and data["技能2"]
    local skl = sklname and game.async_create_skill(sklname, {
      level = math.max(1, cur_level)
    })
    if skl then
      str[#str + 1] = skl:get_base_title()
      str[#str + 1] = skl:get_tip()
    elseif Debug then
      str[#str + 1] = "[技能数据生成失败:" .. tostring(sklname) .. "]"
    end
    self.attr_text:set_text(table.concat(str, "\n"))
    local h = self.attr_text:get_height()
    self.attr_text:set_position(self.attr_text.x, cury - h)
    self.attr_bg:set_control_size(self.attr_bg.w, h + 20)
    self.attr_bg:set_position(self.attr_text.x - 10, self.attr_text.y - 10)
    cury = cury - h - spacey
    self.star_text:set_text(get_star_text(cur_level))
    self.title_text:set_text(data["标题"] .. " lv." .. cur_level)
    local modeldata = XLS["模型Byname"][data["模型名称"]]
    if modeldata then
      self.bg_model:set_model_by_data(modeldata)
      self.bg_model:play_animation("stand", "")
    else
      self.bg_model:set_model("")
    end
  end,
  on_button_clicked = function(self, btn)
    if not btn then
      return
    end
    if not btn.action then
      return
    end
    local player = game.player.self
    if btn.action == "飘浮灵升星" then
      local data = self.selected_data
      data = data or XLS["存档_飘浮灵By存档ID"][1]
      if not data then
        return
      end
      local cur_level = player:get_save_balance("飘浮灵星级" .. data["存档ID"])
      if cur_level == 0 then
        UI.popup("该飘浮灵未解锁")
        return
      end
      if cur_level >= data["最大星级"] then
        UI.popup("已满星")
        return
      end
      local cost = data["升星碎片基数"] + data["升星碎片递增"] * (cur_level - 1)
      local has1 = player:get_save_balance("飘浮灵碎片" .. data["存档ID"])
      local has2 = player:get_save_balance("通用飘浮灵碎片")
      local enough = cost <= has1 + has2
      if not enough then
        UI.popup("升星碎片不足")
        return
      end
      client.send_message({
        type = "pfl",
        func_name = "upgrade",
        params = {
          data["存档ID"]
        }
      })
      btn:set_cd(0.5, 0.5)
    end
  end
}
ret_data["星魂"] = {
  type = "panel",
  x = 185,
  y = 0,
  w = 1121,
  h = 800,
  bg_img = {
    type = "texture",
    normal_image = "UI\\存档图鉴\\星魂\\底板装饰.tga",
    x = 0,
    y = 117,
    w = 628,
    h = 683,
    level = 0
  },
  bg_model = {
    type = "model2",
    x = 0,
    y = 117,
    w = 628,
    h = 683,
    level = 1,
    model = "UI\\存档图鉴\\星魂\\Radiance Silver.mdx",
    panimation = "Stand",
    point = {
      0,
      0,
      0
    },
    camera_source = {
      1,
      0,
      250
    },
    camera_target = {
      0,
      0,
      0
    }
  },
  bg_border = {
    type = "texture",
    x = 628,
    y = 154,
    w = 474,
    h = 595,
    normal_image = "UI\\存档图鉴\\飘浮灵\\右底板.tga",
    level = 1
  },
  tag1 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 255,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "光尘",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("光尘"),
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
    x = 399,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "碎金",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("碎金"),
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
  tag3 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 543,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "晶块",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("晶块"),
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
  tag4 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 687,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "流光余晖",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("流光余晖"),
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
  tag5 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 831,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "缘石",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("缘石"),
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
  tag6 = {
    type = "button",
    normal_image = "UI\\控制台底板\\资源.tga",
    x = 975,
    y = 71,
    w = 140,
    h = 40,
    resource_name = "次元币",
    action = "add_resource",
    icon = {
      type = "texture",
      normal_image = game.get_resource_art("次元币"),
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
  on_button_clicked = function(self, btn)
    if not btn then
      return
    end
    if btn.action == "切换TAB" then
      self["供奉面板"]:hide()
      self["天赋面板"]:hide()
      for _, tabname in ipairs(btn.TAB_NAME) do
        if self[tabname] then
          local show_event = not self[tabname].is_show
          self[tabname]:show()
          if show_event then
            self[tabname]:event_notify("on_sub_panel_show")
          end
          self[tabname]:event_notify("refresh_panel")
        end
      end
      self.showing_tabs = btn.TAB_NAME
      if self.cur_tab_btn then
        self.cur_tab_btn:set_normal_image("UI\\存档图鉴\\魔女装备\\切页暗.tga")
        self.cur_tab_btn.auto_text.normal_color, self.cur_tab_btn.auto_text.hover_color = self.cur_tab_btn.auto_text.hover_color, self.cur_tab_btn.auto_text.normal_color
        self.cur_tab_btn.auto_text:set_color(self.cur_tab_btn.auto_text.normal_color)
      end
      self.cur_tab_btn = btn
      btn:set_normal_image("UI\\存档图鉴\\魔女装备\\切页亮.tga")
      btn.auto_text.normal_color, btn.auto_text.hover_color = btn.auto_text.hover_color, btn.auto_text.normal_color
      btn.auto_text:set_color(btn.auto_text.normal_color)
      self:event_notify("refresh_panel", true)
    elseif btn.action == "add_resource" and game.config.admin and ui.is_holding("K") then
      client.send_message({
        type = "快捷指令",
        func_name = "cmd",
        params = {
          "add_sb " .. btn.resource_name .. " 10000"
        }
      })
    elseif btn.action == "add_score" and game.config.admin and ui.is_holding("K") then
      client.send_message({
        type = "快捷指令",
        func_name = "cmd",
        params = {
          "add_score " .. btn.resource_name .. " 10000"
        }
      })
    end
  end
}
ret_data["星魂"].refresh_panel = function(self)
  local player = game.player.self
  for i = 1, 6 do
    local tag = self["tag" .. i]
    if tag then
      local name, value = game.get_attr_val_fmt(tag.resource_name, player:get_save_balance(tag.resource_name))
      tag.value:set_text(value)
    end
  end
end
ret_data["星魂"].on_panel_active = function(self)
  if not self.showing_tabs then
    self["TAB按钮_供奉"]:event_notify("on_button_clicked")
  end
  for _, tabname in ipairs(self.showing_tabs or {}) do
    if self[tabname] then
      self[tabname]:show()
      self[tabname]:event_notify("refresh_panel", true)
    end
  end
end
ret_data["星魂"].on_button_mouse_enter = function(self, btn)
  if not btn then
    return
  end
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
ret_data["星魂"]["TAB按钮_供奉"] = {
  type = "button",
  x = 2,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "供奉 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "供奉面板"
  },
  level = 0
}
ret_data["星魂"]["TAB按钮_天赋"] = {
  type = "button",
  x = 107,
  y = 67,
  w = 100,
  h = 45,
  normal_image = "UI\\存档图鉴\\魔女装备\\切页暗.tga",
  hover_image = "UI\\存档图鉴\\魔女装备\\切页亮.tga",
  polygon_pos = {
    {0, 0},
    {0, 42},
    {98, 43},
    {80, 0}
  },
  auto_text = {
    type = "text",
    text = "天赋 ",
    color = color(192, 210, 218, 255),
    normal_color = color(192, 210, 218, 255),
    hover_color = color(37, 14, 0, 255),
    font_size = 13,
    align = "center"
  },
  action = "切换TAB",
  TAB_NAME = {
    "天赋面板"
  },
  level = 0
}
ret_data["星魂"]["供奉面板"] = {
  type = "panel",
  x = 628,
  y = 154,
  w = 474,
  h = 595,
  level = 2,
  title_bg = {
    type = "texture",
    x = 100,
    y = 18,
    w = 275,
    h = 35,
    normal_image = "UI\\存档图鉴\\星魂\\标题底板.tga",
    level = 0
  },
  title_text = {
    type = "text",
    x = 100,
    y = 18,
    w = 275,
    h = 35,
    text = "1阶星魂",
    font_size = 13,
    align = "center",
    level = 1
  },
  exp_bg = {
    type = "texture",
    x = 10,
    y = 118,
    w = 456,
    h = 14,
    normal_image = "UI\\存档图鉴\\星魂\\经验底.tga",
    level = 0
  },
  exp_bar = {
    type = "texture",
    x = 10,
    y = 118,
    w = 456,
    h = 14,
    full_w = 456,
    normal_image = "UI\\存档图鉴\\星魂\\经验颜色.tga",
    level = 1
  },
  exp_text = {
    type = "text",
    x = 10,
    y = 98,
    w = 456,
    h = 17,
    text = "99999/99999",
    font_size = 10,
    align = "bottom",
    level = 1,
    shadow = true
  },
  attr_bg = {
    type = "texture",
    normal_image = "core\\黑.blp",
    alpha = 0.4,
    x = 7,
    y = 139,
    w = 459,
    h = 291,
    level = 0
  },
  arrow = {
    type = "texture",
    x = 209,
    y = 233,
    w = 56,
    h = 104,
    normal_image = "UI\\存档图鉴\\星魂\\箭头.tga",
    level = 1
  },
  attr_text_l = {
    type = "text",
    x = 14,
    y = 147,
    w = 191,
    h = 278,
    text = "",
    font_size = 10,
    align = "center",
    shadow = true,
    level = 1
  },
  attr_text_r = {
    type = "text",
    x = 269,
    y = 147,
    w = 191,
    h = 278,
    text = "",
    font_size = 10,
    align = "center",
    shadow = true,
    level = 1
  },
  confirm_btn = {
    type = "button",
    x = 160,
    y = 519,
    w = 156,
    h = 71,
    normal_image = "UI\\存档图鉴\\星魂\\按钮.tga",
    hover_image = "UI\\存档图鉴\\星魂\\按钮亮.tga",
    action = "星魂供奉",
    level = 1,
    text = {
      type = "text",
      text = "供奉",
      font_size = 14,
      shadow = true,
      align = "center",
      level = 2
    }
  },
  expand_btn = {
    type = "button",
    x = 190,
    y = 440,
    w = 30,
    h = 50,
    normal_image = "UI\\存档图鉴\\星魂\\上拉.tga",
    hover_image = "UI\\存档图鉴\\星魂\\上拉亮.tga",
    action = "素材展开",
    level = 1
  },
  selected_meteral = {
    type = "button",
    x = 214,
    y = 443,
    w = 177,
    h = 44,
    normal_image = "UI\\存档图鉴\\星魂\\道具选择板.tga",
    hover_image = "UI\\存档图鉴\\星魂\\道具选择底板亮.tga",
    action = "素材展开",
    level = 1,
    icon = {
      type = "texture",
      x = 5,
      y = 5,
      w = 34,
      h = 34,
      normal_image = ""
    },
    text = {
      type = "text",
      x = 43,
      y = 5,
      w = 131,
      h = 34,
      text = "点击选择供奉素材",
      font_size = 7,
      align = "left",
      shadow = true
    }
  },
  cost_tip = {
    type = "text",
    x = 28,
    y = 486,
    w = 418,
    h = 39,
    text = "预计获得经验: 100",
    font_size = 11,
    align = "center",
    level = 1,
    shadow = true
  },
  on_button_clicked = function(self, btn)
    local list = {
      "光尘",
      "碎金",
      "晶块",
      "流光余晖",
      "缘石",
      "次元币"
    }
    for _, name in ipairs(list) do
      local btn = self[name .. "_选项"]
      if btn then
        btn:hide()
      end
    end
    if not btn then
      return
    end
    if btn.action == "素材展开" then
      local x = self.selected_meteral.x
      local h = self.selected_meteral.h
      local y = self.selected_meteral.y - h - 2
      local w = self.selected_meteral.w
      self.showing_list = not self.showing_list
      local showing_list = self.showing_list
      for _, name in ipairs(list) do
        local btn = self[name .. "_选项"] or class.button:builder({
          parent = self,
          x = x,
          y = y,
          w = w,
          h = h,
          normal_image = "UI\\存档图鉴\\星魂\\道具选择板.tga",
          hover_image = "UI\\存档图鉴\\星魂\\道具选择底板亮.tga",
          action = "选择素材",
          material_name = name,
          level = 2,
          icon = {
            type = "texture",
            x = 5,
            y = 5,
            w = 34,
            h = 34,
            normal_image = game.get_resource_art(name)
          },
          text = {
            type = "text",
            x = 43,
            y = 5,
            w = 131,
            h = 34,
            text = game.get_resource_tip(name),
            font_size = 7,
            align = "left",
            shadow = true
          }
        })
        self[name .. "_选项"] = self[name .. "_选项"] or btn
        if showing_list then
          btn.text:set_text("(" .. game.player.self:get_save_balance(name) .. ")" .. game.get_resource_tip(name))
          btn:show()
        else
          btn:hide()
        end
        y = y - h - 2
      end
    else
      self.showing_list = false
    end
    if btn.action == "选择素材" then
      self.choose_material = btn.material_name
      self:event_notify("refresh_panel")
    end
    if btn.action == "星魂供奉" then
      if not self.choose_material then
        UI.popup("请选择需要供奉的素材")
        return
      end
      local enable_max_level = game.config["最大星魂等级"] or 9999
      local player = game.player.self
      local cur_level = player:get_data("星魂等级")
      if not cur_level then
        return
      end
      local data = XLS["存档_星魂核心By等级"][cur_level]
      if not data then
        return
      end
      if enable_max_level <= cur_level then
        player:popup("星魂已达当前开放最大等级")
        return
      end
      local name = self.choose_material
      local max_exp = data["本级最大经验"]
      local cur_exp = player:get_save_balance("星魂经验")
      if max_exp - cur_exp == 1 and data["突破消耗1"] and data["突破消耗1"] > 0 then
        local cost, chance
        if name == "缘石" then
          cost = data["突破消耗1"]
          chance = data["突破概率1"]
        elseif name == "次元币" then
          cost = data["突破消耗2"]
          chance = data["突破概率2"]
        end
        if cost then
          local count = player:get_save_balance(name)
          if cost > count then
            player:popup("突破道具不足")
            return
          end
          client.send_message({
            type = "星魂",
            func_name = "use_material",
            params = {name}
          })
          return
        else
          player:popup("星魂经验已满,请先进行突破")
          return
        end
      end
      local count = player:get_save_balance(name)
      if count <= 0 then
        player:popup("经验素材不足")
        return
      end
      client.send_message({
        type = "星魂",
        func_name = "use_material",
        params = {name}
      })
    end
  end,
  refresh_panel = function(self, ...)
    local player = game.player.self
    local hero = player.hero
    if not hero then
      return
    end
    local skl = hero:find_skill("星魂属性", "星魂")
    if not skl then
      return
    end
    local cur_level = player:get_data("星魂等级", 1)
    local startx = (self.w - 380) / 2
    local block1_count = (cur_level - 1) % 10 + 1
    for i = 1, 10 do
      local block = self["block" .. i] or class.texture:builder({
        parent = self,
        x = startx + (i - 1) * 38,
        y = 67,
        w = 38,
        h = 13,
        level = 1,
        normal_image = "UI\\存档图鉴\\星魂\\经验格子.tga"
      })
      if i <= block1_count then
        block:set_normal_image("UI\\存档图鉴\\星魂\\经验格子.tga")
      else
        block:set_normal_image("UI\\存档图鉴\\星魂\\经验格子暗.tga")
      end
    end
    local exp = player:get_save_balance("星魂经验")
    local data = XLS["存档_星魂核心By等级"][cur_level]
    if data then
      self.title_text:set_text(data["阶级"] .. "阶星魂")
      local last_exp = 0
      if 1 < cur_level then
        last_exp = XLS["存档_星魂核心By等级"][cur_level - 1]["本级最大经验"]
      end
      local max_exp = data["本级最大经验"]
      self.exp_text:set_text(string.format("%d/%d", exp, max_exp))
      self.exp_bar:set_control_size(math.range(self.exp_bar.full_w * (exp - last_exp) / (max_exp - last_exp), 1, self.exp_bar.full_w), self.exp_bar.h)
      local str = {}
      for i = 1, 6 do
        local name = data["属性名" .. i]
        local value = data["属性值" .. i]
        if name and name ~= "" and value and value ~= 0 then
          str[#str + 1] = game.get_attr_add_fmt(name, value)
        end
      end
      self.attr_text_l:set_text(table.concat(str, "\n"))
      local next_data = XLS["存档_星魂核心By等级"][cur_level + 1]
      if next_data then
        local str = {}
        for i = 1, 6 do
          local name = next_data["属性名" .. i]
          local value = next_data["属性值" .. i]
          if name and name ~= "" and value and value ~= 0 then
            str[#str + 1] = game.get_attr_add_fmt(name, value)
          end
        end
        str[#str + 1] = ""
        str[#str + 1] = "额外天赋点 x " .. next_data["提供羁绊属性点"]
        self.attr_text_r:set_text(table.concat(str, "\n"))
      else
        self.attr_text_r:set_text("??????|n??????|n??????")
      end
    end
    local choose_material = self.choose_material
    if choose_material then
      self.selected_meteral.icon:set_normal_image(game.get_resource_art(choose_material))
      self.selected_meteral.text:set_text("(" .. player:get_save_balance(choose_material) .. ")" .. game.get_resource_tip(choose_material))
    end
    if data then
      local max_exp = data["本级最大经验"]
      if data["突破消耗1"] and 0 < data["突破消耗1"] and exp == max_exp - 1 then
        if choose_material == "缘石" then
          self.cost_tip:set_text(string.format("消耗缘石:%d/%d,成功率:%.1f%%", data["突破消耗1"], player:get_save_balance("缘石"), data["突破概率1"]))
        elseif choose_material == "次元币" then
          self.cost_tip:set_text(string.format("消耗次元币:%d/%d,成功率:%.1f%%", data["突破消耗2"], player:get_save_balance("次元币"), data["突破概率2"]))
        else
          self.cost_tip:set_text("星魂经验已满,突破后可继续获得经验")
        end
      elseif choose_material == "缘石" or choose_material == "次元币" then
        self.cost_tip:set_text("当前无需突破,请选择经验素材")
      elseif choose_material == "光尘" then
        self.cost_tip:set_text("预计提升1点经验值")
      elseif choose_material == "碎金" then
        self.cost_tip:set_text("预计提升5点经验值")
      elseif choose_material == "晶块" then
        self.cost_tip:set_text("预计提升10点经验值")
      elseif choose_material == "流光余晖" then
        self.cost_tip:set_text("预计提升100点经验值")
      else
        self.cost_tip:set_text("")
      end
    else
      self.cost_tip:set_text("")
    end
  end
}
ret_data["星魂"]["天赋面板"] = {
  type = "panel",
  x = 628,
  y = 154,
  w = 474,
  h = 595,
  level = 2,
  title_bg = {
    type = "texture",
    x = 100,
    y = 18,
    w = 275,
    h = 35,
    normal_image = "UI\\存档图鉴\\星魂\\标题底板.tga",
    level = 0
  },
  title_text = {
    type = "text",
    x = 100,
    y = 18,
    w = 275,
    h = 35,
    text = "星魂天赋",
    font_size = 13,
    align = "center",
    level = 1
  },
  confirm_btn = {
    type = "button",
    x = 160,
    y = 519,
    w = 156,
    h = 71,
    normal_image = "UI\\存档图鉴\\星魂\\按钮.tga",
    hover_image = "UI\\存档图鉴\\星魂\\按钮亮.tga",
    action = "星魂天赋应用",
    level = 1,
    text = {
      type = "text",
      text = "应用",
      font_size = 14,
      shadow = true,
      align = "center",
      level = 2
    },
    tooltip_text = "点击确认应用上方天赋属性并存档"
  },
  reset_btn = {
    type = "button",
    x = 412,
    y = 535,
    w = 42,
    h = 40,
    normal_image = "UI\\存档图鉴\\星魂\\重置.tga",
    hover_image = "UI\\存档图鉴\\星魂\\重置亮.tga",
    action = "重置星魂天赋面板",
    level = 1,
    tooltip_text = "重置修改|n将上面的列表恢复为当前生效天赋属性"
  }
}
do
  local p = ret_data["星魂"]["天赋面板"]
  local count = #XLS["存档_星魂天赋"] + 1
  local spacey = (p.confirm_btn.y - 15 - (p.title_bg.y + p.title_bg.h + 15)) / count
  local cury = p.title_bg.y + p.title_bg.h + 15
  p.title0 = {
    type = "text",
    y = cury,
    x = 35,
    w = 400,
    h = spacey,
    text = "可分配天赋点: 888",
    shadow = true,
    font_size = spacey // 3.5,
    align = "right"
  }
  
  function p:on_button_mouse_enter(btn)
    if not btn then
      return
    end
    if btn.tooltip_text then
      btn:only_tip(btn.tooltip_text, "top")
    end
  end
  
  function p:on_button_clicked(btn)
    if not btn then
      return
    end
    if not btn.action then
      return
    end
    if btn.action == "星魂天赋加" then
      local id = btn.attr_id
      local data = XLS["存档_星魂天赋"][id]
      local cur = self.current_list[id] or 0
      local idle = self.current_list.idle or 0
      local req = 1
      if ui.is_holding("CTRL") then
        req = 10
      end
      if ui.is_holding("ALT") then
        req = idle
      end
      req = math.min(req, idle)
      if req <= 0 then
        UI.popup("无剩余天赋点")
        return
      end
      if cur + req > data["分配上限"] then
        if cur >= data["分配上限"] then
          UI.popup("该项已达到最大分配上限")
          return
        end
        req = data["分配上限"] - cur
      end
      cur = cur + req
      idle = idle - req
      self.current_list[id] = cur
      self.current_list.idle = idle
      self["value" .. id]:set_text(cur)
      self.title0:set_text("可分配天赋点: " .. idle)
      local attr_text = data and game.get_attr_add_fmt(data["属性名"], data["属性值"] * cur)
      self["title" .. id]:set_text(attr_text)
    elseif btn.action == "星魂天赋减" then
      local id = btn.attr_id
      local cur = self.current_list[id] or 0
      local idle = self.current_list.idle or 0
      local req = 1
      if ui.is_holding("CTRL") then
        req = 10
      end
      if ui.is_holding("ALT") then
        req = cur
      end
      req = math.min(req, cur)
      if req <= 0 then
        UI.popup("已经减到0了")
        return
      end
      cur = cur - req
      idle = idle + req
      self.current_list[id] = cur
      self.current_list.idle = idle
      self["value" .. id]:set_text(cur)
      self.title0:set_text("可分配天赋点: " .. idle)
      local data = XLS["存档_星魂天赋"][id]
      local attr_text = data and game.get_attr_add_fmt(data["属性名"], data["属性值"] * cur)
      self["title" .. id]:set_text(attr_text)
    elseif btn.action == "星魂天赋应用" then
      client.send_message({
        type = "星魂",
        func_name = "tf_set",
        params = {
          self.current_list
        }
      })
      btn:set_cd(10, 10)
      UI.popup("新天赋已生效~")
    elseif btn.action == "重置星魂天赋面板" then
      self:event_notify("refresh_panel")
      UI.popup("已重置~")
    end
  end
  
  function p:refresh_panel()
    if not self.current_list then
      self.current_list = {}
    end
    local player = game.player.self
    local sum = player:get_data("星魂总天赋点", 0)
    for i, data in ipairs(XLS["存档_星魂天赋"]) do
      local v = player:get_save_balance(data["绑定数据项"])
      sum = sum - v
      local attr_text = data and game.get_attr_add_fmt(data["属性名"], data["属性值"] * v)
      self["title" .. i]:set_text(attr_text)
      self["value" .. i]:set_text(v)
      self.current_list[i] = v
    end
    self.title0:set_text("可分配天赋点: " .. sum)
    self.current_list.idle = sum
  end
  
  for i = 1, count - 1 do
    cury = cury + spacey
    local data = XLS["存档_星魂天赋"][i]
    local attr_text = data and game.get_attr_add_fmt(data["属性名"], 0)
    p["title" .. i] = {
      type = "text",
      y = cury,
      x = 35,
      w = 400,
      h = spacey,
      text = attr_text,
      shadow = true,
      font_size = spacey / 3.75,
      align = "left",
      level = 0
    }
    p["up_btn" .. i] = {
      type = "button",
      attr_id = i,
      action = "星魂天赋加",
      x = 424,
      y = cury + (spacey - 30) / 2,
      w = 30,
      h = 30,
      normal_image = "UI\\存档图鉴\\星魂\\加.tga",
      hover_image = "UI\\存档图鉴\\星魂\\加亮.tga",
      tooltip_text = "点击分配1点天赋点|n按住ctrl时分配10点|n按住alt时分配全部|n分配完成后点击下方确认按钮应用属性"
    }
    p["down_btn" .. i] = {
      type = "button",
      attr_id = i,
      action = "星魂天赋减",
      x = 301,
      y = cury + (spacey - 30) / 2,
      w = 30,
      h = 30,
      normal_image = "UI\\存档图鉴\\星魂\\减.tga",
      hover_image = "UI\\存档图鉴\\星魂\\减亮.tga",
      tooltip_text = "点击收回1点天赋点|n按住ctrl时收回10点|n按住alt时收回全部|n分配完成后点击下方确认按钮应用属性"
    }
    p["value" .. i] = {
      type = "text",
      y = cury + 2,
      x = 338,
      w = 80,
      h = spacey - 2,
      text = "0",
      font_size = spacey / 4.25,
      align = "center",
      shadow = true,
      normal_image = "core\\黑50.blp"
    }
  end
end
return ret_data
