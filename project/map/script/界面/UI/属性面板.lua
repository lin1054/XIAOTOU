
local server = require("ui.server.util")
local client = require("ui.client.util")
local tween = util.tween
local config = XLS["属性格式化By属性名"]
local panel_list = {
  {
    page_name = "局内属性",
    {
      type_name = "攻击属性",
      "局内攻击速度",
      "局内攻击间隔",
      "局内冷却缩减",
      "局内法术穿透",
      "局内暴击率",
      "局内暴伤",
      "局内物理暴击率",
      "局内物理暴伤",
      "局内法术暴击率",
      "局内法术暴伤",
      "分裂攻击",
      "分裂范围",
      "局内攻击距离",
      "移速",
      "局内伤害加成",
      "局内BOSS伤害加成",
      "局内物理伤害加成",
      "局内法术伤害加成",
      "局内普攻伤害加成",
      "局内技能伤害加成",
      "局内命中率",
      "局内破格率"
    },
    {
      type_name = "加成属性",
      "局内全属性加成",
      "局内力量加成",
      "局内体质加成",
      "局内敏捷加成",
      "局内护甲加成",
      "局内智力加成"
    },
    {
      type_name = "防御属性",
      "局内伤害减免",
      "生命回复",
      "局内闪避率",
      "局内格挡率",
      "局内抗暴率",
      "局内暴伤减免"
    },
    {
      type_name = "基础属性",
      "局内每秒全属性",
      "局内杀敌全属性",
      "局内每秒力量",
      "局内杀敌力量",
      "局内每秒敏捷",
      "局内杀敌敏捷",
      "局内每秒智力",
      "局内杀敌智力",
      "局内每秒体质",
      "局内杀敌体质",
      "局内每秒护甲",
      "局内杀敌护甲"
    },
    {
      type_name = "资源属性",
      "金币加成",
      "木材加成",
      "杀敌加成",
      "经验加成",
      "掉宝概率"
    }
  },
  {
    page_name = "局外属性",
    {
      type_name = "基础属性",
      "局外全属性",
      "局外全属性加成",
      "局外力量",
      "局外力量加成",
      "局外敏捷",
      "局外敏捷加成",
      "局外智力",
      "局外智力加成",
      "局外体质",
      "局外体质加成",
      "局外护甲",
      "局外护甲加成",
      "局外每秒全属性",
      "局外杀敌全属性",
      "局外每秒力量",
      "局外杀敌力量",
      "局外每秒敏捷",
      "局外杀敌敏捷",
      "局外每秒智力",
      "局外杀敌智力",
      "局外每秒体质",
      "局外杀敌体质",
      "局外每秒护甲",
      "局外杀敌护甲"
    },
    {
      type_name = "高级属性",
      "局外伤害加成",
      "局外BOSS伤害加成",
      "局外物理伤害加成",
      "局外法术伤害加成",
      "局外普攻伤害加成",
      "局外技能伤害加成",
      "暴击等级",
      "局外暴伤",
      "闪避等级",
      "命中等级",
      "格挡等级",
      "破格等级"
    }
  }
}
local get_attr_source = function(unit, what)
  if not unit then
    return ""
  end
  local t1 = unit:get_attr_source(what)
  local t2 = unit:get_attr_source(what .. "%")
  local all = {}
  for key, value in pairs(t1) do
    table.insert(all, {
      key,
      value,
      false
    })
  end
  for key, value in pairs(t2) do
    table.insert(all, {
      key,
      value,
      true
    })
  end
  table.sort(all, function(a, b)
    if a[3] and not b[3] then
      return false
    end
    if not a[3] and b[3] then
      return true
    end
    if math.abs(a[2]) == math.abs(b[2]) then
      return a[1] < b[1]
    end
    return math.abs(a[2]) > math.abs(b[2])
  end)
  for i = 1, #all do
    local v = all[i][2]
    if 0 < v then
      v = "|cff09ff00+" .. string.conver_number(v)
    else
      v = "|cffff0000-" .. string.conver_number(-v)
    end
    if all[i][3] then
      v = v .. "%"
    end
    all[i] = string.format("%s:%s|r", all[i][1], v)
    if 10 < i and not ui.is_holding("CTRL") then
      all[i + 1] = "|cff969696按住ctrl显示全部|r"
      for j = i + 2, #all do
        all[j] = nil
      end
      break
    end
  end
  if #all == 0 then
    return ""
  end
  return "|n----" .. what .. "----|n" .. table.concat(all, "|n")
end
class.attr_panel = extends(class.panel)({
  new = function()
    local panel
    panel = {
      is_block_wheel = true,
      normal_image = "UI\\属性面板\\底板.tga",
      x = 500,
      y = 200,
      w = 696,
      h = 614,
      title = {
        type = "button",
        normal_image = "UI\\属性面板\\属性标题.tga",
        x = 179.0,
        y = -84,
        w = 338,
        h = 104,
        message_stop = true,
        is_drag = true,
        is_scroll_static = true,
        level = 1,
        on_button_update_drag = function(self, icon_button, x, y)
          icon_button:set_control_size(1, 1)
          self.parent:set_position(x - self.x, y - self.y)
          return false
        end
      },
      parent = game.ui_base_parent.l4,
      btn_close = {
        type = "button",
        normal_image = "UI\\属性面板\\x.tga",
        hover_image = "UI\\属性面板\\x亮.tga",
        x = 662,
        y = -25,
        w = 59,
        h = 59,
        keys = {"ESC"},
        on_button_key_down = function(self, key)
          if key == "ESC" then
            self:event_notify("on_button_clicked")
          end
        end,
        on_button_clicked = function()
          panel:hide()
        end,
        level = 10
      },
      container = {
        type = "panel",
        x = 15,
        y = 78,
        w = 666,
        h = 524,
        level = 2
      },
      line1 = {
        level = 3,
        type = "texture",
        x = 15,
        w = 666,
        y = 76,
        h = 10,
        normal_image = "UI\\image\\过渡黑_上.tga"
      },
      line2 = {
        level = 3,
        type = "texture",
        x = 15,
        w = 666,
        y = 594,
        h = 10,
        normal_image = "UI\\image\\过渡黑_下.tga"
      },
      scroll_bar_bg = {
        level = 4,
        type = "texture",
        x = 669,
        y = 78,
        w = 8,
        h = 524,
        normal_image = "UI\\属性面板\\滚轮槽.tga"
      },
      scroll_bar = {
        level = 5,
        type = "button",
        w = 15,
        h = 64,
        x = 666,
        y = 78,
        normal_image = "UI\\属性面板\\滚轮.tga",
        hover_image = "UI\\属性面板\\滚轮亮.tga",
        start_y = 110,
        end_y = 570,
        is_drag = true,
        set_progress = function(self, value)
          if self._lock_scroll then
            return
          end
          local y = math.range(value, 0, 1)
          y = y * (self.end_y - self.start_y) + self.start_y
          self:set_position(self.x, y - self.h / 2)
        end,
        on_button_update_drag = function(self, icon)
          icon:set_control_size(1, 1)
          local x, y = ui.get_mouse_pos()
          local ox, oy = self.parent:get_real_position()
          y = y - oy
          y = math.range(y, self.start_y, self.end_y)
          local progress = (y - self.start_y) / (self.end_y - self.start_y)
          self:set_position(self.x, y - self.h / 2)
          self._lock_scroll = true
          if panel.showing_page.scroll_ani_timer then
            panel.showing_page.scroll_ani_timer:remove()
            panel.showing_page.scroll_ani_timer = nil
          end
          panel.showing_page:set_scroll_y(progress * (panel.showing_page:get_child_max_y() - panel.showing_page.h), true)
          self._lock_scroll = false
        end
      }
    }
    panel.label_list = {}
    panel = class.attr_panel:builder(panel)
    panel.container:set_view_port(true)
    for index, sub_panel in ipairs(panel_list) do
      local space_w = (panel.w - #panel_list * 150) / (#panel_list + 1 + 8)
      local sp = class.panel:builder({
        parent = panel.container,
        is_scroll = true,
        not_scroll_button = true,
        scroll_ani = true,
        scroll_interval_y = 300,
        on_panel_scroll_fix = function(self, bool)
          if os.clock() - (self.on_panel_scroll_fix_cool or -1) < 0.03 then
            return
          end
          self.on_panel_scroll_fix_cool = os.clock()
          local y = self.scroll_y or 0
          if bool then
            if 0 < y then
              y = y - (self.scroll_interval_y or 10)
            end
          elseif y + self.h < self:get_child_max_y() then
            y = y + (self.scroll_interval_y or 10)
          end
          self:set_scroll_y(y)
          panel.scroll_bar:set_progress(y / (self:get_child_max_y() - self.h))
        end
      })
      local cb = class.button:builder({
        parent = panel,
        normal_image = "",
        hover_image = "UI\\image\\白色渐变衬底.tga",
        x = space_w * (4 + index) + 150 * (index - 1),
        y = 35,
        w = 150,
        h = 35,
        text = {
          type = "text",
          text = sub_panel.page_name,
          align = "center",
          font_size = 14,
          shadow = true,
          color = color(255, 255, 255, 255)
        },
        button_index = index,
        on_button_clicked = function(self)
          if panel.showing_page == self.to_page then
            return
          end
          local cindex = panel.showing_page.page_btn.button_index
          local sindex = self.button_index
          local cpage = panel.showing_page
          local spage = self.to_page
          if cindex < sindex then
            if cpage.ani_timer then
              cpage.ani_timer:remove()
            end
            cpage.ani_timer = ui.loop_path("script\\界面\\UI\\属性面板.lua:324")(16, function(timer)
              if not cpage._index then
                cpage.ani_timer:remove()
                cpage.ani_timer = nil
                return
              end
              if cpage.x < -cpage.w then
                cpage.ani_timer:remove()
                cpage.ani_timer = nil
                return
              end
              cpage:set_position(cpage.x - 80, cpage.y)
            end)
            spage:set_position(spage.w, spage.y)
            if spage.ani_timer then
              spage.ani_timer:remove()
            end
            spage.ani_timer = ui.loop_path("script\\界面\\UI\\属性面板.lua:343")(16, function(timer)
              if not spage._index then
                spage.ani_timer:remove()
                spage.ani_timer = nil
                return
              end
              if spage.x <= 0 then
                spage.ani_timer:remove()
                spage.ani_timer = nil
                return
              end
              spage:set_position(math.max(spage.x - 80, 0), spage.y)
            end)
          else
            if cpage.ani_timer then
              cpage.ani_timer:remove()
            end
            cpage.ani_timer = ui.loop_path("script\\界面\\UI\\属性面板.lua:362")(16, function(timer)
              if not cpage._index then
                cpage.ani_timer:remove()
                cpage.ani_timer = nil
                return
              end
              if cpage.x > cpage.w then
                cpage.ani_timer:remove()
                cpage.ani_timer = nil
                return
              end
              cpage:set_position(cpage.x + 80, cpage.y)
            end)
            spage:set_position(-spage.w, spage.y)
            if spage.ani_timer then
              spage.ani_timer:remove()
            end
            spage.ani_timer = ui.loop_path("script\\界面\\UI\\属性面板.lua:381")(16, function(timer)
              if not spage._index then
                spage.ani_timer:remove()
                spage.ani_timer = nil
                return
              end
              if spage.x >= 0 then
                spage.ani_timer:remove()
                spage.ani_timer = nil
                return
              end
              spage:set_position(math.min(spage.x + 80, 0), spage.y)
            end)
          end
          panel.showing_page.page_btn:set_normal_image("")
          panel.showing_page = self.to_page
          self.to_page:show()
          self:set_normal_image(self.hover_image)
          local y = panel.showing_page.scroll_y or 0
          panel.scroll_bar:set_progress(y / (panel.showing_page:get_child_max_y() - panel.showing_page.h))
        end
      })
      cb.to_page = sp
      sp.page_btn = cb
      local cury = 10
      for index, tab_info in ipairs(sub_panel) do
        local line = class.texture:builder({
          parent = sp,
          x = 0,
          h = 43,
          normal_image = "UI\\属性面板\\类型标题底.tga",
          y = cury,
          title = {
            type = "text",
            text = tab_info.type_name,
            w = sp.w - 50,
            x = 50,
            font_size = 15,
            align = "left",
            shadow = true,
            color = color(249, 229, 167, 255)
          }
        })
        cury = cury + line.h + 4
        panel.container["line" .. index] = line
        local line_y = cury
        for idx, attr_name in ipairs(tab_info) do
          local x = 35 + (idx + 1) % 2 * line.w / 2
          local label = class.attr_panel_label:builder({
            parent = sp,
            w = 270,
            h = 30,
            text_value = "9999万",
            font_size = 12,
            x = x,
            y = line_y,
            text_name = attr_name
          })
          panel.container["attr_" .. attr_name] = label
          table.insert(panel.label_list, label)
          if idx % 2 == 1 then
            cury = cury + label.h + 4
          end
          if idx % 2 == 0 then
            line_y = cury
          end
        end
      end
      sp:hide()
      if index == 1 then
        panel.showing_page = sp
        cb:event_notify("on_button_clicked")
        cb:set_normal_image(cb.hover_image)
        sp:show()
      end
    end
    return panel
  end,
  fresh_value = function(self, u)
    for index, label in ipairs(self.label_list) do
      label:set_unit_value(u)
    end
  end,
  focus_label = function(self, target)
    local p = target.parent
    if not p.high_light_mask then
      p.high_light_mask = class.texture:builder({
        parent = p,
        x = target.x,
        y = target.y,
        w = 240,
        h = 35,
        normal_image = "UI\\属性面板\\悬浮指示.tga"
      })
    end
    local mask = p.high_light_mask
    local tx, ty = target.x - target.w * 0.1, target.y - target.h * 0.125
    local v = {
      x = mask.x,
      y = mask.y
    }
    local vTween = tween.new(300, v, {x = tx, y = ty}, tween.easing.outQuad)
    if mask.ani_timer then
      mask.ani_timer:remove()
    end
    mask.ani_timer = ui.loop_path("script\\界面\\UI\\属性面板.lua:493")(16, function(timer)
      local f = vTween:update(timer.interval or 16)
      mask:set_position(v.x, v.y)
      if f then
        timer:remove()
        mask.ani_timer = nil
      end
    end)
  end
})
class.attr_panel_label = extends(class.button)({
  build = function(self)
    self.label = {
      type = "text",
      font_size = self.font_size,
      font_size_auto = self.font_size_auto,
      align = "left",
      text = game.get_attr_val_fmt(self.text_name),
      parent = self,
      color = color(204, 204, 204, 255)
    }
    self.value = {
      type = "text",
      font_size = self.font_size,
      font_size_auto = self.font_size_auto,
      align = "right",
      text = self.text_value,
      parent = self,
      color = color(204, 204, 204, 255)
    }
    class.button.build(self)
    self.value = class.text:builder(self.value)
    self.label = class.text:builder(self.label)
    self.panel_parent = self.parent.parent.parent
    self:set_value(0)
    return self
  end,
  set_unit_value = function(self, u)
    local v = u:get(self.text_name)
    local _, vv = game.get_attr_val_fmt(self.text_name, v)
    self.value:set_text(vv)
  end,
  set_value = function(self, v)
    local _, vv = game.get_attr_val_fmt(self.text_name, v)
    self.value:set_text(vv)
  end,
  on_button_mouse_enter = function(self)
    self.panel_parent:focus_label(self)
    if config[self.text_name] then
      if config[self.text_name]["面板描述"] ~= "" then
        self:only_tip(config[self.text_name]["面板描述"], "top")
      elseif Debug then
        self:only_tip("[仅调试可见]|n属性面板描述未配置:" .. self.text_name, "top")
      end
    elseif Debug then
      self:only_tip("[仅调试可见]|n属性未配置格式化参数:" .. self.text_name, "top")
    end
  end
})
local viewer
game.wait_path("script\\界面\\UI\\属性面板.lua:562")(300, function()
  viewer = class.attr_panel.new()
  UI["属性面板"] = viewer
  viewer:set_position(960.0 - viewer.w / 2, 540.0 - viewer.h / 2)
  viewer:hide()
end)
game.loop_path("script\\界面\\UI\\属性面板.lua:570")(500, function()
  if not game.player.self.hero then
    return
  end
  if not viewer.is_show then
    return
  end
  local u = game.player.self.async_selected
  if u and u:is_hero() then
    local owner_player = u:get_owner()
    if not game.player.self:can_control(owner_player) then
      u = game.player.self.hero
    end
  else
    u = game.player.self.hero
  end
  viewer:fresh_value(u)
end)
