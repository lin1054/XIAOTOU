
local tween = util.tween
local client = require("ui.client.util")
local ret_data
local msgcd = -2000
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
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\图鉴.lua:97")(16, function(timer)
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
      self.ani_timer = ui.loop_path("script\\界面\\UI\\resources\\图鉴.lua:139")(16, function(timer)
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
        self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\resources\\图鉴.lua:312")(16, function()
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
  ["装扮预览TAB"] = {
    type = "panel",
    _type = "tooltip_backdrop2",
    x = 185,
    y = 127,
    w = 345,
    h = 626,
    confirm_btn = {
      type = "button",
      action = "confirm",
      x = 193.5,
      y = 528,
      w = 102,
      h = 50,
      normal_image = "UI\\存档图鉴\\分页暗.tga",
      hover_image = "UI\\存档图鉴\\分页亮.tga",
      auto_text = {
        type = "text",
        text = "装备",
        color = color(120, 199, 231, 255),
        normal_color = color(120, 199, 231, 255),
        hover_color = color(37, 14, 0, 255),
        font_size = 13,
        align = "center"
      },
      level = 3
    },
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
      },
      level = 3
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
      h = 72,
      level = 3
    },
    viewer = {
      type = "button",
      level = 2,
      move_event_ignore_highest = true,
      is_move_event = true
    },
    model = {
      type = "model2",
      model = "",
      level = 1,
      need_rotate = 0
    },
    on_button_mousedown = function(self, btn)
      btn = btn or self
      local x = ui.get_mouse_pos()
      self.mouse_down_x = x
      self.mouse_last_x = x
      self.model.need_rotate = 0
    end,
    on_button_mouseup = function(self, btn)
      btn = btn or self
      self.mouse_down_x = false
    end,
    on_button_mouse_move = function(self, btn)
      btn = btn or self
      if not self.mouse_down_x then
        return
      end
      local cur = ui.get_mouse_pos()
      local dlt = cur - self.mouse_last_x
      if dlt ~= 0 then
        if 0 < dlt and 0 > self.model.need_rotate or dlt < 0 and 0 < self.model.need_rotate then
          self.model.need_rotate = 0
        end
        self.model.need_rotate = self.model.need_rotate + dlt / 3
        self.mouse_last_x = cur
      end
    end,
    on_button_clicked = function(self, btn)
      if not btn then
        return
      end
      if btn.action == "confirm" then
        if not self.viewing_skin then
          return
        end
        local res = game.player.self:event_dispatch("玩家-即将使用装扮", game.player.self, self.viewing_skin)
        if res then
          UI.popup(res)
          return
        end
        client.send_message({
          type = "使用装扮",
          func_name = "use",
          params = {
            self.viewing_skin["名称"]
          }
        })
      elseif btn.action == "save" and not game.player.self:event_dispatch("本地玩家-请求保存装扮") then
        UI.popup("保存成功")
      end
    end,
    on_panel_active = function(self)
      if not self.viewing_skin then
        local skin
        for i = 1, #XLS["装扮配置"] do
          local data = XLS["装扮配置"][i]
          if data["玩家可见"] or Debug then
            skin = data
            break
          end
        end
        if skin then
          self:event_notify("on_set_preview_skin", skin)
        end
      end
    end,
    on_set_preview_skin = function(self, skin)
      if self.viewing_skin == skin then
        return
      end
      self.viewing_skin = skin
      self.icon.art:set_normal_image(skin["图标"])
      self.title:set_text(skin["标题"])
      local is_eff = {
        "称号",
        "翅膀",
        "光环",
        "武器"
      }
      local model = self.model
      local path, scale
      if table.indexOf(is_eff, skin["分类"]) ~= -1 then
        if skin["分类"] == "称号" then
          local effdata = skin["特效列表"][1]
          local lni = game.data.effect[effdata]
          path = lni.model
          scale = 1
        else
          local hero = game.player.self.hero
          if hero then
            path = hero:get_model_file()
            scale = hero:get_real_size()
            local effdata = skin["特效列表"]
            ui.wait_path("script\\界面\\UI\\resources\\图鉴.lua:641")(0, function()
              for index, eff in ipairs(effdata) do
                local lni = game.data.effect[eff]
                if lni then
                  model:add_effect(lni.socket, lni.model)
                end
              end
            end)
          end
        end
      else
        local mdata = XLS["模型Byname"][skin["特效列表"][1] or ""]
        if mdata then
          path = mdata.path
          scale = mdata.scale
        else
          return
        end
      end
      model:set_model(path)
      model:set_scale(scale, scale, scale)
      model:play_animation("stand", "")
      model.need_rotate = 0
      model.timer = model.timer or ui.loop_path("script\\界面\\UI\\resources\\图鉴.lua:667")(16, function()
        if not self._id and model.timer then
          model.timer:remove()
          model.timer = nil
          return
        end
        if model.need_rotate ~= 0 then
          model:set_rotate_z(model.need_rotate * 0.1)
          model.need_rotate = model.need_rotate * 0.9
          if math.abs(model.need_rotate) < 0.3 then
            model:set_rotate_z(model.need_rotate)
            model.need_rotate = 0
          end
        end
      end)
      if skin.preview_pos and #skin.preview_pos == 3 then
        model:set_model_position(table.unpack(skin.preview_pos))
      else
        model:set_model_position(0, 0, -50)
      end
      if skin.preview_source and #skin.preview_source == 3 then
        model:set_camera_source(table.unpack(skin.preview_source))
      else
        model:set_camera_source(250, 0, 100)
      end
      if skin.preview_target and #skin.preview_target == 3 then
        model:set_camera_target(table.unpack(skin.preview_target))
      else
        model:set_camera_target(0, 0, 50)
      end
      local res = game.player.self:event_dispatch("玩家-是否解锁装扮", game.player.self, self.viewing_skin)
      local showing = game.player.self:event_dispatch("获取玩家装扮列表", game.player.self)
      if res then
        self.confirm_btn.auto_text:set_text("未解锁")
        self.confirm_btn:set_enable(false)
      else
        if showing[skin["名称"]] then
          self.confirm_btn.auto_text:set_text("使用中")
        else
          self.confirm_btn.auto_text:set_text("使用")
        end
        self.confirm_btn:set_enable(true)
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
    self:set_position(data.x, data.y)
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
    self.mirror_data = data
    self:show()
  end,
  refresh_data = function(self)
    if not self.mirror_data then
      return
    end
    local data = self.mirror_data
    self:set_position(data.x, data.y)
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
    if data.hero_skill then
      local skl = player.hero and player.hero:find_skill(data.hero_skill, data.hero_skill_slot)
      if skl then
        self:extooltip(skl, "skill_icon", "top")
      end
    elseif data.equipment_name then
      local ini = game.data.skill[data.equipment_name]
      local skl = game.async_create_skill(data.equipment_name, {
        level = ini.max_level or 1
      })
      if not skl then
        log.warn("异步技能创建失败:" .. data.equipment_name)
        return
      end
      skl.tip_ignore_shift = true
      local tooltip_data = {
        title = skl:get_title(),
        tip = skl:get_tip(),
        art = skl:get_ui_art(),
        icon_mask = skl.icon_mask,
        sub_title = "|cffafafaf装备"
      }
      if game.config.admin then
        tooltip_data.tip = tooltip_data.tip .. "|n" .. S("隔断") .. "|n[超级权限:按住K键点击图标,获得该装备]"
      end
      self:extooltip(tooltip_data, "skill_icon", "top")
    elseif data.skill_name then
      local ini = game.data.skill[data.skill_name]
      local skl = game.async_create_skill(data.skill_name, {
        level = ini.max_level or 1
      })
      if not skl then
        log.warn("异步技能创建失败:" .. data.skill_name)
        return
      end
      skl.lv = "技能等级"
      skl.tip_ignore_shift = true
      local tooltip_data = {
        title = skl:get_title(),
        tip = skl:get_tip(),
        art = skl:get_ui_art(),
        icon_mask = skl.icon_mask,
        sub_title = "|cffafafafQWER技能书"
      }
      if game.config.admin then
        tooltip_data.tip = tooltip_data.tip .. "|n" .. S("隔断") .. "|n[超级权限:按住K键点击图标,获得该技能书]"
      end
      self:extooltip(tooltip_data, "skill_icon", "top")
    elseif data.rune_name then
      local lni = game.data.skill[data.rune_name]
      local skl = game.async_create_skill(data.rune_name, {
        level = lni.max_level or 1
      })
      if not skl then
        log.warn("异步技能创建失败:" .. data.skill_name)
        return
      end
      skl.tip_ignore_shift = true
      local tooltip_data = {
        title = skl:get_title(),
        tip = skl:get_tip(),
        art = skl:get_ui_art(),
        icon_mask = skl.icon_mask,
        sub_title = "|cffafafaf符文"
      }
      if game.config.admin then
        tooltip_data.tip = tooltip_data.tip .. "|n" .. S("隔断") .. "|n[超级权限:按住K键点击图标,获得该符文]"
      end
      self:extooltip(tooltip_data, "skill_icon", "top")
    elseif data.store_name then
      local data = data.store_data
      local title, tip
      title = data:get_title()
      local tip = {
        data:get_tip()
      }
      if data.is_consume and not game.player.self:is_lock("store_cheat") then
        tip[#tip + 1] = string.format("|n" .. S("隔断") .. "|n|cffffc917拥有数量:%d|r", game.player.self:get_net_item_count(data.bind_store_name))
      end
      if game.config.admin then
        tip[#tip + 1] = string.format("|cff7c7c7cID:%s|r", data.bind_store_name)
        if not data.is_item_visible then
          tip[#tip + 1] = "[玩家不可见]"
        end
      end
      local tooltip_data = {
        title = title,
        tip = table.concat(tip, "|n"),
        art = data:get_ui_art(),
        sub_title = "|cffafafaf礼包＆道具"
      }
      self:extooltip(tooltip_data, "skill_icon", "top")
    elseif data["装扮数据"] then
      local cfg = data["装扮数据"]
      local list = game.instance:event_dispatch("获取玩家装扮列表", player)
      local tooltip_data = {
        title = cfg["标题"],
        tip = cfg["描述"] .. (list and list[cfg["名称"]] and "|n|cff73b873<使用中>" or ""),
        art = cfg["图标"],
        sub_title = "|cffafafaf游戏装扮"
      }
      self:extooltip(tooltip_data, "skill_icon", "top")
    end
  end,
  on_button_mouse_leave = function(self)
    if self.parent.high_light_mask then
      self.parent.high_light_mask:hide()
    end
  end,
  on_button_right_clicked = function(self)
    if self.showing_ani_timer then
      return
    end
    local data = self.mirror_data
  end,
  on_button_clicked = function(self)
    if self.showing_ani_timer then
      return
    end
    local data = self.mirror_data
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
      end
    else
      if ui.is_holding("ALT") then
        if game.clock() < msgcd then
          UI.popup("操作太快了~")
        else
          msgcd = game.clock() + 1000
          local skl
          local player = game.player.self
          if data.hero_skill then
            skl = player.hero and player.hero:find_skill(data.hero_skill, data.hero_skill_slot)
          elseif data.equipment_name then
            local ini = game.data.skill[data.equipment_name]
            skl = game.async_create_skill(data.equipment_name, {
              level = ini.max_level or 1
            })
          elseif data.skill_name then
            local ini = game.data.skill[data.skill_name]
            skl = game.async_create_skill(data.skill_name, {
              level = ini.max_level or 1
            })
          elseif data.rune_name then
            local lni = game.data.skill[data.rune_name]
            skl = game.async_create_skill(data.rune_name, {
              level = lni.max_level or 1
            })
          elseif data.store_name then
            skl = data.store_data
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
      if data["装扮数据"] then
        UI["图鉴面板"]["装扮预览TAB"]:event_notify("on_set_preview_skin", data["装扮数据"])
      end
    end
  end
}
return ret_data
