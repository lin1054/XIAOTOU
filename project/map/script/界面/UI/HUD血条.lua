

class.BOSS_hp_bar = extends(class.panel)({
  set_unit = function(self, u)
    if u then
      self.name_text:set_text(u:get_show_name())
    end
    self.target_unit = u
    if not self.watch_timer then
      self.watch_timer = ui.loop_path("script\\界面\\UI\\HUD血条.lua:8")(30, function(timer)
        local gt = timer.interval + (timer.exc or 0)
        timer.exc = gt % 16
        if not (self.target_unit and self.target_unit:is_alive()) or not self._id then
          self.target_unit = nil
          self.watch_timer:remove()
          self.watch_timer = nil
          if self._id then
            self:hide()
          end
          return
        end
        local cur, max = self.target_unit:get("生命"), self.target_unit:get("生命上限")
        local shield = self.target_unit:get("护盾")
        local rate = cur / max
        self.hp_text:set_text(string.format("%s/%s%s", string.conver_number(cur), string.conver_number(max), 1 < shield and string.format(" +%s", string.conver_number(shield)) or ""))
        local life = math.max(1, cur)
        local max_life = math.max(max, life)
        local speed1 = 0.5
        local speed2 = 0.03
        local thp = life + shield
        local cw, ow
        local aw = self["血条"].w
        cw = math.max(self["血条"].bar1.w, 1)
        ow = self["血条"].bar3.w
        if 1 <= ow - cw then
          cw = math.floor(ow + (cw - ow) * (1 - (1 - speed2) ^ (gt / 16)))
          if 1 > math.abs(cw - ow) then
            cw = ow
          end
        end
        self["血条"].bar3:set_width(math.max(1, cw))
        if max_life < thp then
          cw = math.max(aw * life / thp, 1)
        else
          cw = math.max(aw * life / max_life, 1)
        end
        ow = self["血条"].bar1.w
        if 1 <= cw - ow then
          cw = math.ceil(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
          if 1 > math.abs(cw - ow) then
            cw = ow
          end
        elseif 1 <= ow - cw then
          cw = math.floor(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
          if 1 > math.abs(cw - ow) then
            cw = ow
          end
        end
        self["血条"].bar1:set_width(math.max(1, cw))
        if 0 < shield then
          cw = math.max(aw * math.min(1, thp / max_life), 1)
          ow = self["血条"].bar2.w
          if not self["血条"].bar2.is_show then
            ow = self["血条"].bar1.w
          end
          if 1 <= cw - ow then
            cw = math.ceil(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
            if 1 > math.abs(cw - ow) then
              cw = ow
            end
          elseif 1 <= ow - cw then
            cw = math.floor(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
            if 1 > math.abs(cw - ow) then
              cw = ow
            end
          end
          self["血条"].bar2:set_width(math.max(1, cw))
          self["血条"].bar2:show()
        else
          self["血条"].bar2:hide()
        end
      end)
      self:show()
    end
  end
})
local viewer = class.BOSS_hp_bar:builder({
  parent = game.ui_base_parent.l1,
  normal_image = "UI\\HUD血条\\血条空.tga",
  y = 100,
  w = 681,
  h = 116,
  name_text = {
    type = "text",
    shadow = true,
    x = 76,
    y = 35,
    w = 200,
    h = 24,
    align = "left",
    font_size = 13,
    text = "测试名称1122344567"
  },
  hp_text = {
    type = "text",
    shadow = true,
    x = 208,
    y = 35,
    w = 400,
    h = 24,
    align = "right",
    font_size = 13,
    text = "xxxx万/xxxx万"
  },
  ["血条"] = {
    type = "panel",
    x = 78,
    y = 65,
    w = 530,
    h = 17,
    bar1 = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\HUD血条\\血.tga"
      },
      level = 3
    },
    bar2 = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\HUD血条\\盾2.tga"
      },
      level = 2,
      is_show = false
    },
    bar3 = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\HUD血条\\橙.tga"
      },
      level = 1
    }
  }
})
viewer:set_position((1919 - viewer.w) / 2, viewer.y)
viewer["血条"].bar1:set_view_port(true)
viewer["血条"].bar2:set_view_port(true)
viewer["血条"].bar3:set_view_port(true)
local player = game.player.self
local t = game.loop_path("script\\界面\\UI\\HUD血条.lua:175")(1000, function(timer)
  if not player.hero or not player.hero:is_alive() then
    return
  end
  local u = game.async_selector():in_range(player.hero, 1600):add_filter(function(u)
    return u:is_type("大血条")
  end):is_enemy(player):sort_nearest(player.hero):first()
  if viewer.target_unit == u then
    return
  end
  viewer:set_unit(u)
end)
game.instance:event_path("script\\界面\\UI\\HUD血条.lua:183")("单位-传送完成")(function(trg, u)
  if u == player.hero then
    t:on_timer()
  end
end)
viewer:hide()
local buff_class
local showing = {}
local basex, basey = 78, 92
local basew, baseh = 32, 32
local cow_count = 500 // (basew + 3) - 1
local blend_arts = ui.buff_UI and ui.buff_UI.blend_arts or {}
buff_class = extends(class.button)({
  icon_cur_x = -1,
  icon_cur_y = -1,
  icon_target_x = -1,
  icon_target_y = -1,
  icon_moving = false,
  idle_list = {},
  create = function(buff)
    local x, y
    local num = #showing
    y = basey + (baseh + 3) * math.floor(num / cow_count)
    x = basex + (basew + 3) * (num % cow_count)
    local t = buff:get_remaining()
    local s = ""
    if 0 < t then
      if 9.95 <= t then
        s = tostring(math.floor(t + 0.5))
      else
        s = string.format("%.1f", t)
      end
    end
    local art = buff:get_art()
    local file_name = art:gsub("\\", "_")
    if buff.debuff then
      art = "blend\\debuff_" .. file_name
      if not blend_arts[art] then
        japi.EXBlendButtonIcon("UI\\ICONS\\blend\\debuff.blp", buff:get_art(), art)
        blend_arts[art] = true
      end
    elseif buff.buff then
      art = "blend\\buff_" .. file_name
      if not blend_arts[art] then
        japi.EXBlendButtonIcon("UI\\ICONS\\blend\\buff.blp", buff:get_art(), art)
        blend_arts[art] = true
      end
    else
      art = "blend\\normal_" .. file_name
      if not blend_arts[art] then
        japi.EXBlendButtonIcon("UI\\ICONS\\blend\\normal.blp", buff:get_art(), art)
        blend_arts[art] = true
      end
    end
    local self
    if 0 < #buff_class.idle_list then
      self = table.remove(buff_class.idle_list, 1)
      self.removed = nil
      self:set_normal_image(art)
      self:set_position(x, y)
      self.icon_cur_x = x
      self.icon_cur_y = y
      self:set_alpha(0.7)
      self.remain_text:hide()
      self.remain_text:set_text(s)
      self.cover_text:hide()
      self.remain_text:set_text("")
      self:clear_effect()
      self:show()
    else
      self = buff_class:builder({
        parent = viewer,
        level = 1,
        normal_image = art,
        x = x,
        y = y,
        w = basew,
        h = baseh,
        icon_cur_x = x,
        icon_cur_y = y,
        alpha = 0.7,
        remain_text = {
          type = "text",
          normal_image = "core\\黑.blp",
          x = basew * 0.45,
          y = baseh * 0.6,
          w = basew * 0.55,
          h = baseh * 0.4,
          alpha = 0.6,
          is_show = false,
          font_size = 6,
          align = "center",
          text = s,
          shadow = true
        },
        cover_text = {
          type = "text",
          normal_image = "core\\黑.blp",
          x = 0,
          0,
          w = basew * 0.45,
          h = baseh * 0.4,
          alpha = 0.6,
          is_show = false,
          font_size = 6,
          align = "left",
          text = "",
          shadow = true
        }
      })
    end
    self.buff = buff
    self.remain_text:hide()
    self.cover_text:hide()
    if buff.high_light or buff.static_high_light then
      self:add_effect(4, 3)
      buff.high_light = false
    end
    self.remain_timer = ui.loop_path("script\\界面\\UI\\HUD血条.lua:309")(100, function()
      if buff.removed then
        self:remove()
        return
      end
      if buff.time ~= -1 and not buff.hide_timeUI then
        local t = buff:get_remaining()
        if t <= 0 then
          self.remain_text:hide()
        else
          local s
          if 9.95 <= t then
            s = tostring(math.floor(t + 0.5))
          else
            s = string.format("%.1f", t)
          end
          self.remain_text:set_text(s)
          if not self.remain_text.is_show then
            self.remain_text:show()
          end
        end
      elseif self.remain_text.is_show then
        self.remain_text:hide()
      end
      local count = buff:get_stack()
      if count <= 1 and self.cover_text.is_show then
        self.cover_text:hide()
      elseif 1 < count and not buff.hide_stackUI then
        self.cover_text:set_text(tostring(math.floor(count)))
        if not self.cover_text.is_show then
          self.cover_text:show()
        end
      end
    end)
    self.remain_timer:on_timer()
    self.ui_type = "BUFF_UI"
    table.insert(showing, self)
    return self
  end,
  on_button_mouse_enter = function(self)
    local s
    local buff = self.buff
    if not buff.static_high_light then
      self:clear_effect()
    end
    if buff.source and buff.source ~= game.player.self.hero then
      s = "|n" .. S("buff来源", buff.source.show_name or buff.source:get_show_name(), buff.source:get_owner():get_show_name())
    end
    self:tooltip(buff:get_title(), function()
      return buff:get_tip() .. (s and CS(CS.Gray(s)) or ""), 0.1
    end, "top", 415, nil, nil, 0.1)
    return false
  end,
  refreshLocation = function(self)
    if self.removed then
      return
    end
    local x, y
    for num, v in ipairs(showing) do
      if v == self then
        num = num - 1
        y = basey + (baseh + 3) * math.floor(num / cow_count)
        x = basex + (basew + 3) * (num % cow_count)
        break
      end
    end
    if not x then
      self:remove()
      return
    end
    if (self.icon_cur_x ~= x or self.icon_cur_y ~= y) and not self.icon_moving then
      local i = 1
      local dtx, dty = x - self.icon_cur_x, y - self.icon_cur_y
      self.icon_moving = game.timer_path("script\\界面\\UI\\HUD血条.lua:398")(16, 20, function(timer)
        if self.removed then
          self.icon_moving = nil
          timer:remove()
          return
        end
        self:set_position(self.icon_cur_x + dtx / 20 * i, self.icon_cur_y + dty / 20 * i)
        if i == 20 then
          self.icon_moving = nil
          self.icon_cur_x = x
          self.icon_cur_y = y
          self:refreshLocation()
        end
        i = i + 1
      end)
    end
  end,
  remove = function(self, flag)
    if self.removed then
      return
    end
    if self.is_enter == true then
      class.ui_base.remove_tooltip()
    end
    if self.remain_timer then
      self.remain_timer:remove()
      self.remain_timer = nil
    end
    self.removed = true
    if not flag then
      table.removeValue(showing, self)
      for _, v in ipairs(showing) do
        v:refreshLocation()
      end
    end
    self.buff = nil
    self:set_position(basex, basey)
    self:clear_effect()
    self:hide()
    table.insert(buff_class.idle_list, self)
  end
})
do
  local trg1, trg2, unit
  game.loop_path("script\\界面\\UI\\HUD血条.lua:442")(100, function()
    if unit ~= viewer.target_unit then
      unit = viewer.target_unit
      if trg1 then
        trg1:remove()
      end
      if trg2 then
        trg2:remove()
      end
      for i = 1, #showing do
        table.remove(showing, 1):remove(true)
      end
      if unit and unit.type == "unit" then
        for this_buff in unit:each_buff() do
          if this_buff.title and not this_buff.hide_UI then
            buff_class.create(this_buff)
          end
        end
        trg1 = unit:event_path("script\\界面\\UI\\HUD血条.lua:457")("单位-获得状态")(function(_, unit, buff)
          if buff.title and not buff.hide_UI then
            buff_class.create(buff)
          end
        end)
        trg2 = unit:event_path("script\\界面\\UI\\HUD血条.lua:463")("单位-失去状态")(function(_, unit, buff)
          for i = 1, #showing do
            if showing[i].buff == buff then
              showing[i]:remove()
              break
            end
          end
        end)
      end
    end
  end)
end
