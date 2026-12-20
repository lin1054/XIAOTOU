
local buff_class
local showing = {}
local basex, basey = 0, 0
local basew, baseh = 20, 20
local blend_arts = {}
buff_class = extends(class.button)({
  icon_cur_x = -1,
  icon_cur_y = -1,
  icon_target_x = -1,
  icon_target_y = -1,
  icon_moving = false,
  idle_list = {},
  blend_arts = blend_arts,
  create = function(buff,data)
    data = data or {
      parent = UI['游戏界面']['下控制台']['角色面板']['BUFF面板'],
      level =2,
      max = 5,
      basey = basey,
      basex = basex,
      baseh = baseh,
      basew = basew,
    }
    if #showing>=15 then
      return
    end
    local x, y
    local num = #showing
    y = data.basey - (data.baseh + 3) * math.floor(num / data.max)
    x = data.basex + (data.basew + 3) * (num % data.max)
    local t = buff:get_remaining()
    local s = ""
    if 0 < t then
      if 9.95 <= t then
        s = tostring(math.floor(t + 0.5))
      else
        s = string.format("%.1f", t)
      end
    end
    local art = buff:get_art() or "ReplaceableTextures\\CommandButtons\\BTNStun.blp"
    local file_name = art--art:gsub("\\", "_")
    -- if buff.debuff then
    --   art = "blend\\debuff_" .. file_name
    --   if not blend_arts[art] then
    --     japi.EXBlendButtonIcon("UI\\ICONS\\blend\\debuff.blp", buff:get_art(), art)
    --     blend_arts[art] = true
    --   end
    -- elseif buff.buff then
    --   art = "blend\\buff_" .. file_name
    --   if not blend_arts[art] then
    --     japi.EXBlendButtonIcon("UI\\ICONS\\blend\\buff.blp", buff:get_art(), art)
    --     blend_arts[art] = true
    --   end
    -- else
    --   art = "blend\\normal_" .. file_name
    --   if not blend_arts[art] then
    --     japi.EXBlendButtonIcon("UI\\ICONS\\blend\\normal.blp", buff:get_art(), art)
    --     blend_arts[art] = true
    --   end
    -- end
    local self
    if 0 < #buff_class.idle_list then
      self = table.remove(buff_class.idle_list, 1)
      self.removed = nil
      self:set_parent(data.parent)
      self:set_normal_image(art)
      self:set_position(x, y)
      self.icon_cur_x = x
      self.icon_cur_y = y
      self.basey = data.basey
      self.basex = data.basex
      self.baseh = data.baseh
      self.basew = data.basew
      self.max = data.max
      self:set_alpha(0.7)
      self.remain_text:hide()
      self.remain_text:set_text(s)
      self.cover_text:hide()
      self.remain_text:set_text("")
      self:clear_effect()
      self:show()
    else
      self = buff_class:builder({
        parent = data.parent,
        level = data.level,
        max = data.max,
        normal_image = art,
        x = x,
        y = y,
        w = data.basew,
        h = data.baseh,
        basey = data.basey,
        basex = data.basex,
        baseh = data.baseh,
        basew = data.basew,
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
          y=0,
          w = basew * 0.45*0.6,
          h = baseh * 0.4*0.6,
          alpha = 0.6,
          is_show = false,
          font_size = 6,
          align = "center",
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
    self.remain_timer = ui.loop_path("script\\界面\\控制台\\BUFF.lua:120")(100, function()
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
    self:only_tip(function()
       return buff:get_title().."|n|n"..buff:get_tip() .. (s and CS(CS.Gray(s)) or "")
    end, "center", nil, nil, 'topright')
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
        y = v.basey - (v.baseh + 3) * math.floor(num / v.max)
        x = v.basex + (v.basew + 3) * (num % v.max)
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
      self.icon_moving = game.timer_path("script\\界面\\控制台\\BUFF.lua:209")(16, 20, function(timer)
        if self.removed then
          self.icon_moving = nil
          timer:remove()
          return
        end
        self:set_position(self.icon_cur_x + dtx / (20) * i, self.icon_cur_y + dty / (20) * i)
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
    self:set_position(self.basex, self.basey)
    self:clear_effect()
    self:hide()
    table.insert(buff_class.idle_list, self)
  end
})
local trg1, trg2
game.instance:event_path("script\\界面\\控制台\\BUFF.lua:252")("本地玩家-选择")(function(_, unit, lastunit)
  for i = 1, #showing do
    table.remove(showing, 1):remove(true)
  end
  if trg1 then
    trg1:remove()
    trg1 = nil
  end
  if trg2 then
    trg2:remove()
    trg2 = nil
  end
 
  if unit and unit.type == "unit" then
    for this_buff in unit:each_buff() do
      if this_buff.title and not this_buff.hide_UI then
        if not game.player[1]:is_enemy(unit) then
         buff_class.create(this_buff)
        else
          buff_class.create(this_buff,{
            parent = UI['游戏界面']['下控制台']['角色面板']['BUFF面板'],
            level = 2,
            max = 5,
            basey = basey,
            basex = basex,
            baseh = baseh,
            basew = basew,
          })
        end
      end
    end
    trg1 = unit:event_path("script\\界面\\控制台\\BUFF.lua:274")("单位-获得状态")(function(_, unit, buff)
      if buff.title and not buff.hide_UI then
        if not game.player[1]:is_enemy(unit) then
          buff_class.create(buff)
        else
          buff_class.create(buff,{
            parent = UI['游戏界面']['下控制台']['角色面板']['BUFF面板'],
            level = 2,
            max = 5,
            basey = basey,
            basex = basex,
            baseh = baseh,
            basew = basew,
          })
        end
      end
    end)
    trg2 = unit:event_path("script\\界面\\控制台\\BUFF.lua:280")("单位-失去状态")(function(_, unit, buff)
      for i = 1, #showing do
        if showing[i].buff == buff then
          showing[i]:remove()
          break
        end
      end
    end)
  end
end)
ui.buff_UI = buff_class