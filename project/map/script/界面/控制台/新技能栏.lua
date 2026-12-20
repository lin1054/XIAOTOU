local console = require("界面.console")
local server = require("ui.server.util")
local client = require("ui.client.util")
local message = require("jass.message")
local shop_buttons = require('界面.控制台.商店按钮')
local inventory = require('界面.控制台.物品整理')
local is_select_ui = function()
  local ability, order = message.button(3, 2)
  return order == 851979
end
local inited, refresh_timer
local get_skill_pos = function(row, col)
  return ((1400) + col * 89), ((810) + row * 90)
end
local get_skill_size = function(row, col)
  return 64, 64
end
local get_item_pos = function(idx)
  -- UI-CZT.tga 六格内框：2列×3行，保留每侧4像素描边。
  -- 自定义图标/点击区和原生物品按钮共用这一组1920×1080坐标。
  return 1229 + idx % 2 * 70, 844 + idx // 2 * 71
end
local get_item_size = function(idx)
  return 54, 54
end
local ids = {
  { 0, 0 },
  { 0, 1 },
  { 0, 2 },
  { 0, 3 },
  { 1, 0 },
  { 1, 1 },
  { 1, 2 },
  { 1, 3 },
  { 2, 0 },
  { 2, 1 },
  { 2, 2 },
  { 2, 3 }
}
local slotid = {
  9,
  10,
  11,
  12,
  5,
  6,
  7,
  8,
  1,
  2,
  3,
  4
}
game.solt_list = slotid
local native_btn = UI.native_btn or {}
UI.native_btn = native_btn
local skill_masks = {}
for i = 1, 12 do
  local x, y = get_skill_pos(table.unpack(ids[i]))
  local w, h = get_skill_size(table.unpack(ids[i]))
  local ox, oy = UI["主控台"]["技能栏"]:get_real_position()
  x = x - ox
  y = y - oy
  skill_masks[#skill_masks + 1] = class.button:builder({
    parent = UI["主控台"]["技能栏"],
    set_position_callback = function(self, cx, cy)
      if self.cool_text then
        self.cool_text:set_position(cx, cy)
      end
      if not self.native_btn then
        return
      end
      --self.native_btn:set_position(cx, cy)
      --self.native_btn:set_cooldown_offset(cx - x - ox, cy - y - oy)
    end,
    x = x,
    y = y,
    w = w,
    h = h,
    has_spac = true,
    normal_image = "",
    slot_id = slotid[i],
    command_x = x + ox,
    command_y = y + oy,
    _command_x = x + ox,
    _command_y = y + oy,
    slot_type = false,
    type_name = "技能",
    is_show = false,
    art = {
      type = "texture",
      normal_image = "",
      level = 1,
      mana_texture = {
        type = "texture",
        normal_image = "core\\黑.blp",
        alpha = 150,
        level = 1
      },
      disable_texture = {
        type = "texture",
        normal_image = "core\\黑.blp",
        alpha = 150,
        level = 1
      },
      complete_texture = {
        type = "texture",
        normal_image = "UI\\image\\图标完成.tga",
        alpha = 1,
        level = 2
      }
    },
    --auto_cast_mask = {
    --  type = "model",
    --  model = "UI\\Feedback\\Autocast\\UI-ModalButtonOn.mdl",
    --  w = w,
    --  h = h,
    --  x = -(0.010638297872340425 * w) * 0.05 * 94,
    --  y = -(0.014285714285714285 * h) * 0.01 * 70,
    --  scale_x = 0.010638297872340425 * w * 1.1,
    --  scale_y = 0.014285714285714285 * h * 1.05,
    --  is_show = false,
    --  level = 10
    --},
    --high_light_mask = {
    --  type = "model",
    --  model = "UI\\Feedback\\Autocast\\UI-ModalButtonOn.mdl",
    --  w = w,
    --  h = h,
    --  x = -(0.010638297872340425 * w) * 0.05 * 94,
    --  y = -(0.014285714285714285 * h) * 0.01 * 70,
    --  scale_x = 0.010638297872340425 * w * 1.1,
    --  scale_y = 0.014285714285714285 * h * 1.05,
    --  is_show = false,
    --  level = 10
    --},
    --levelup_effect = {
    --  type = "model",
    --  model = "UI\\effect\\wptx2.mdx",
    --  w = w,
    --  h = h,
    --  scale_x = 0.010638297872340425 * w,
    --  scale_y = 0.013513513513513514 * h,
    --  is_show = false,
    --  level = 10,
    --  play = function(self, speed)
    --    if self.playing then
    --      return
    --    end
    --    self:set_speed(speed or 1)
    --    self:reset()
    --    self:show()
    --    self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:126")(2400 / self.speed, function()
    --      self:hide()
    --      self.playing = nil
    --    end)
    --    game.sound.async("技能升级")
    --  end
    --},
    cooldown_model2 = {
      type = "model",
      model = "UI\\Feedback\\Cooldown\\UI-Cooldown-Indicator.mdx",
      x = 0,
      y = 0,
      w = w,
      h = h,
      scale_x = 0.011111111111111112 * w,
      scale_y = 0.015151515151515152 * h,
      offset_y = 0,
      speed = 1,
      is_show = false,
      level = 3,
      set_show_cd = function(self, cur, max)
        
        if 0 < max then
          local speed = 1 / max
          self:set_animation("Stand", false)
          self:set_progress((1000 - math.floor(cur / max * 1000)) / 1000)
        end
      end,
      text = {
        type = "text",
        align = "center",
        font_size_auto = 15,
        text = "",
        level = 1,
        shadow = true,
        alpha = 0.6
      }
    },
    --refresh_effect = {
    --  type = "model",
    --  model = "UI\\effect\\UI技能刷新.mdx",
    --  x = w * 0.5,
    --  y = -h * 1.2,
    --  w = w * 1.7,
    --  h = h * 1.7,
    --  scale_x = 0.010638297872340425 * w * 1.7,
    --  scale_y = 0.014285714285714285 * h * 1.7,
    --  is_show = false,
    --  level = 10,
    --  play = function(self, speed)
    --    if self.playing then
    --      return
    --    end
    --    self:set_speed(speed or 1)
    --    self:reset()
    --    self:show()
    --    self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:181")(750 / self.speed, function()
    --      self:hide()
    --      self.playing = nil
    --    end)
    --  end
    --},
    --on_button_mousedown_h = function(button)
    --  button.art:set_relative_size(0.95, true)
    --  button.art:set_position(button.w / 2 - button.art.w / 2, button.h / 2 - button.art.h / 2)
    --end,
    --on_button_mouseup_h = function(button)
    --  button.art:set_relative_size(1, true)
    --  button.art:set_position(button.w / 2 - button.art.w / 2, button.h / 2 - button.art.h / 2)
    --end
  })
  UI["主控台"]["技能栏"]["skill" .. i] = skill_masks[#skill_masks]
  table.insert(UI["主控台"]["技能栏"].on_set_position, skill_masks[#skill_masks])
end
for i = 0, 5 do
  local x, y = get_item_pos(i)
  local w, h = get_item_size(i)
  --local ox, oy = UI["游戏界面"]["物品面板"]:get_real_position()
  x = x -- ox
  y = y -- oy
  skill_masks[#skill_masks + 1] = class.button:builder({
    parent = game.ui_base_parent.l10,
    set_position_callback = function(self, cx, cy)
      if self.cool_text then
        self.cool_text:set_position(cx, cy)
      end
      if not self.native_btn then
        return
      end
      self.native_btn:set_position(cx, cy)
      self.native_btn:set_cooldown_offset(cx - x, cy - y) --- ox
    end,
    x = x,
    y = y,
    w = w,
    h = h,

    normal_image = "",
    slot_id = i + 1,
    ignore_select_ui = true,
    slot_type = "物品",
    type_name = "物品",
    get_slot_skill = function(self, u)
      local it = u:find_item(self.slot_id)
      if it then
        return it.skill
      end
    end,
    is_show = false,
    art = {
      type = "texture",
      normal_image = "",
      level = 1,
      mana_texture = {
        type = "texture",
        normal_image = "core\\mana_texture.blp",
        alpha = 0.85,
        level = 1
      },
      disable_texture = {
        type = "texture", 
        normal_image = "uicustom\\uixxx.tga",
        alpha = 0.85,
        level = 1
      },
      complete_texture = {
        type = "texture",
        normal_image = "UI\\image\\图标完成.tga",
        alpha = 1,
        level = 2
      }
    },
    high_light_mask = {
      type = "model",
      model = "UI\\Feedback\\Autocast\\UI-ModalButtonOn.mdl",
      w = w * 1.1,
      h = h * 1.1,
      x = -(0.010638297872340425 * w) * 0.05 * 94 - w * 0.05,
      y = -(0.014285714285714285 * h) * 0.01 * 70 - h * 0.05,
      scale_x = 0.010638297872340425 * w * 1.1 * 1.15,
      scale_y = 0.014285714285714285 * h * 1.05 * 1.15,
      is_show = false,
      level = 10
    },
    cooldown_model2 = {
      type = "model",
      model = "UI\\Feedback\\Cooldown\\UI-Cooldown-Indicator.mdx",
      x = 0,
      y = 0,
      w = w,
      h = h,
      scale_x = 0.011111111111111112 * w,
      scale_y = 0.015151515151515152 * h,
      offset_y = 0,
      speed = 1,
      is_show = false,
      level = 3,
      set_show_cd = function(self, cur, max)
        if 0 < max then
          local speed = 1 / max
          self:set_animation("Stand", false)
          self:set_progress((1000 - math.floor(cur / max * 1000)) / 1000)
        end
      end,
      text = {
        type = "text",
        align = "center",
        font_size_auto = 15,
        text = "",
        level = 1,
        shadow = true,
        alpha = 0.6
      }
    },
    levelup_effect = {
      type = "model",
      model = "UI\\effect\\wptx2.mdx",
      w = w,
      h = h,
      scale_x = 0.010638297872340425 * w,
      scale_y = 0.013513513513513514 * h,
      is_show = false,
      level = 10,
      play = function(self, speed)
        if not self.inited then
          self.parent_id = game.ui_base_parent.l1._id
          self:rebuild()
          self.inited = true
        end
        if self.playing then
          return
        end
        self:set_speed(speed or 1)
        self:reset()
        self:show()
        self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:278")(2400 / self.speed, function()
          self:hide()
          self.playing = nil
        end)
        game.sound.async("技能升级")
      end
    },
    refresh_effect = {
      type = "model",
      model = "UI\\effect\\UI技能刷新.mdx",
      x = w * 0.5 * 1.875,
      y = -h * 1.2 * 1.40625,
      w = w * 1.7 * 1.875,
      h = h * 1.7 * 1.40625,
      scale_x = 0.010638297872340425 * w * 1.7,
      scale_y = 0.014285714285714285 * h * 1.7,
      is_show = false,
      level = 10,
      play = function(self, speed)
        if not self.inited then
          self.parent_id = game.ui_base_parent.l1._id
          self:rebuild()
          self.inited = true
        end
        if self.playing then
          return
        end
        self:set_speed(speed or 1)
        self:reset()
        self:show()
        self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:308")(750 / self.speed, function()
          self:hide()
          self.playing = nil
        end)
      end
    },
  })
  UI["游戏界面"]["物品面板"]["item" .. i] = skill_masks[#skill_masks]
  table.insert(UI["游戏界面"]["物品面板"].on_set_position, skill_masks[#skill_masks])
end
if false then
  local x, y = 1400 * 1.875, 500 * 1.40625
  local w, h = 96 * 1.875, 96 * 1.40625
  skill_masks[#skill_masks + 1] = class.button:builder({
    parent = game.ui_base_parent.l1,
    x = x,
    y = y,
    w = w,
    h = h,
    normal_image = "",
    slot_id = 1,
    slot_type = "场景技",
    type_name = "技能",
    is_show = false,
    art = {
      type = "texture",
      normal_image = "",
      level = 1,
      mana_texture = {
        type = "texture",
        normal_image = "core\\mana_texture.blp",
        alpha = 0.85,
        level = 1
      }
    },
    levelup_effect = {
      type = "model",
      model = "UI\\effect\\wptx2.mdx",
      w = w,
      h = h,
      scale_x = 0.010638297872340425 * w,
      scale_y = 0.013513513513513514 * h,
      is_show = false,
      level = 10,
      play = function(self, speed)
        if self.playing then
          return
        end
        self:set_speed(speed or 1)
        self:reset()
        self:show()
        self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:366")(2400 / self.speed, function()
          self:hide()
          self.playing = nil
        end)
        game.sound.async("技能升级")
      end
    },
    refresh_effect = {
      type = "model",
      model = "UI\\effect\\UI技能刷新.mdx",
      x = w * 0.5 * 1.875,
      y = -h * 1.2 * 1.40625,
      w = w * 1.7 * 1.875,
      h = h * 1.7 * 1.40625,
      scale_x = 0.010638297872340425 * w * 1.7,
      scale_y = 0.014285714285714285 * h * 1.7,
      is_show = false,
      level = 10,
      play = function(self, speed)
        if self.playing then
          return
        end
        self:set_speed(speed or 1)
        self:reset()
        self:show()
        self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:391")(750 / self.speed, function()
          self:hide()
          self.playing = nil
        end)
      end
    }
  })
end
if false then
  for i = 1, 9 do
    local x, y = 400 + (i - 1) * 58, 750
    local w, h = 48, 48
    skill_masks[#skill_masks + 1] = class.button:builder({
      parent = game.ui_base_parent.l1,
      x = x * 1.875,
      y = y * 1.40625,
      w = w * 1.875,
      h = h * 1.40625,
      normal_image = "core\\淡蓝.blp",
      slot_id = i,
      slot_type = "魔杀敌",
      type_name = "技能",
      is_show = false,
      art = {
        type = "texture",
        normal_image = "",
        level = 1,
        mana_texture = {
          type = "texture",
          normal_image = "core\\mana_texture.blp",
          alpha = 0.85,
          level = 1
        }
      },
      levelup_effect = {
        type = "model",
        model = "UI\\effect\\wptx2.mdx",
        w = w,
        h = h,
        scale_x = 0.010638297872340425 * w,
        scale_y = 0.013513513513513514 * h,
        is_show = false,
        level = 10,
        play = function(self, speed)
          if self.playing then
            return
          end
          self:set_speed(speed or 1)
          self:reset()
          self:show()
          self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:443")(2400 / self.speed, function()
            self:hide()
            self.playing = nil
          end)
          game.sound.async("技能升级")
        end
      },
      refresh_effect = {
        type = "model",
        model = "UI\\effect\\UI技能刷新.mdx",
        x = w * 0.5 * 1.875,
        y = -h * 1.2 * 1.40625,
        w = w * 1.7 * 1.875,
        h = h * 1.7 * 1.40625,
        scale_x = 0.010638297872340425 * w * 1.7,
        scale_y = 0.014285714285714285 * h * 1.7,
        is_show = false,
        level = 10,
        play = function(self, speed)
          if self.playing then
            return
          end
          self:set_speed(speed or 1)
          self:reset()
          self:show()
          self.playing = ui.wait_path("script\\界面\\控制台\\新技能栏.lua:468")(750 / self.speed, function()
            self:hide()
            self.playing = nil
          end)
        end
      },
      on_button_clicked = function(self)
        local u = game.unit.all_units[japi.GetRealSelectUnit()]
        if u and u:get_owner():is_self() then
          local skl = u:find_skill(self.slot_id, self.slot_type)
          if skl then
            game.instance:event_notify("异步-玩家点击魔杀敌", self.slot_id, skl)
          end
        end
      end
    })
  end
end
-- 科技商品的紧凑位置与原生点击区一起更新；切换单位后恢复标准技能格。
local function sync_command_position(btn, skill)
  if not btn.command_x then return end
  local position = skill and skill.thief_command_position
  local x, y = btn.command_x, btn.command_y
  if position then x, y = position[1], position[2] end
  if btn._command_x == x and btn._command_y == y then return end
  btn._command_x, btn._command_y = x, y
  local ox, oy = UI["主控台"]["技能栏"]:get_real_position()
  btn:set_position(x - ox, y - oy)
  if btn.native_btn then btn.native_btn:set_position(x, y) end
  if btn.cool_text then btn.cool_text:set_position(x, y) end
end
local showing_tooltips = false
local clear_tip = function()
  showing_tooltips = false
  class.ui_base.remove_tooltip()
end
local register_skill_mask_event = function(btn)
  local ne = btn.on_button_mouse_enter
  function btn:on_button_clicked()
    if not inited then
      return
    end
    local is_select = is_select_ui()
    if is_select and not self.ignore_select_ui then
      return
    end
    local u = game.unit.all_units[japi.GetRealSelectUnit()]
    local is_self = u and u:get_owner():is_self()
    local is_store = u and u:is_type("NPC")
    local controllable = u and (is_self or is_store)
    if is_store and self.slot_type == "物品" then
      u = game.player.self:get_pay_unit(u)
    end
    if u then
      local skl
      if self.get_slot_skill then
        skl = self:get_slot_skill(u)
      else
        skl = u:find_skill(self.slot_id, self.slot_type or u.skill_page or "英雄")
      end
      if skl and skl:get_name() ~= "空白占位技能" and not skl:is_hide() and skl.owner and self.slot_type ~= "物品" then
        if skl.thief_product then
          skl:_call_event('on_local_mouse_click', true)
          return
        end
        if u:is_type("NPC") then
          if skl.owner:get_point() * game.player.self.hero:get_point() > 512 and skl.owner:get_point() * game.player.self.helper:get_point() > 512 then
            game.player.self:show_simple_message("附近没有可以购买物品的单位")
            return
          end
          local um = game.player.self.helper
          if skl.owner:get_point() * game.player.self.hero:get_point() <= 512 then
            um = game.player.self.hero
          end
          game.instance:event_notify("本地玩家-发送购买命令", game.player.self, skl, um)
        elseif u:is_type("英雄") then
          if skl.skill_group and skl.skill_group ~= "" then
            client.send_message({
              type = "技能开关",
              func_name = "start",
              params = {
                skl:get_name()
              }
            })
          end
        end
      end
    end
  end

  function btn:on_button_mouse_enter()
    if not inited then
      return
    end
    local is_select = is_select_ui()
    if is_select and not self.ignore_select_ui then
      return
    end
    if ne then
      xpcall(ne, error_handle, btn)
    end
    local u = game.unit.all_units[japi.GetRealSelectUnit()]
    if not u then
      return
    end
    local is_self = u and u:get_owner():is_self()
    local is_store = u and u:is_type("NPC")
    local is_npc = u:is_type("NPC")
    local controllable = u and (is_self or is_store)
    if is_store and self.slot_type == "物品" then
      u = game.player.self:get_pay_unit(u)
    end
    if btn.slot_type == "物品" and is_npc then
      u = game.player.self.hero or u
    else
      u = game.unit.all_units[japi.GetRealSelectUnit()]
    end
    if u then
      local skl
      if self.get_slot_skill then
        skl = self:get_slot_skill(u)
      else
        skl = u:find_skill(self.slot_id, self.slot_type or u.skill_page or "英雄")
      end
      if skl and not skl:is_hide() then
        if showing_tooltips ~= tostring(skl) then
          if showing_tooltips then
            clear_tip()
          end
          if not skl.hide_tooltip then
            showing_tooltips = tostring(skl)
            if self.slot_type == "物品" and not skl.skill_book_target then
              self:extooltip(skl, "item", self.tooltip_anchor)
            else
              if skl.name ~= "空白占位技能" then
                self:extooltip(skl, "skill", self.tooltip_anchor)
              end
            end
          else
          end
        end
        if skl:get("high_light") and type(skl:get("high_light")) == "number" and skl:get("high_light") & 1 ~= 0 then
          skl:set("high_light", false)
        end
      elseif showing_tooltips then
        clear_tip()
      end
    elseif showing_tooltips then
      clear_tip()
    end
  end

  local nl = btn.on_button_mouse_leave

  function btn:on_button_mouse_leave()
    if not inited then
      return
    end
    if nl then
      xpcall(nl, error_handle, btn)
    end
    if showing_tooltips then
      clear_tip()
    end
  end
end
for index, btn in ipairs(skill_masks) do
  register_skill_mask_event(btn)
end

function UI.add_custom_skill_btn(btn)
  skill_masks[#skill_masks + 1] = btn
  register_skill_mask_event(btn)
end

local native_item = UI.native_item or {}
UI.native_item = native_item
local get_native_item = function(idx)
  local obj = native_item[idx]
  if obj then
    return obj
  end
  obj = console.get("物品按钮", idx)
  native_item[idx] = obj
  obj:set_position(get_item_pos(idx))
  obj:set_control_size(get_item_size(idx))
  obj:get_cooldown_model()
  obj:set_cooldown_size(get_item_size(idx))
  obj:set_cooldown_offset(0, 0)
  return obj
end
local get_native_btn = function(row, col)
  local id
  if not col then
    id = row
  else
    id = row * 4 + col + 1
  end
  local obj = native_btn[id]
  if obj then
    return obj
  end
  obj = console.get("技能按钮", table.unpack(ids[id]))
  native_btn[id] = obj
  obj:set_position(get_skill_pos(table.unpack(ids[id])))
  obj:set_control_size(get_skill_size(table.unpack(ids[id])))
  obj:get_cooldown_model()
  obj:set_cooldown_size(get_skill_size(table.unpack(ids[id])))
  obj:set_cooldown_offset(0, 0)
  return obj
end
if game.hotfix_loading then
  for i, btn in ipairs(skill_masks) do
    if not btn.slot_type then
      local btn = get_native_btn(i)
      skill_masks[i].cool_text = class.text:builder({
        type = "text",
        align = "center",
        font_size_auto = 15,
        text = "",
        level = 2,
        shadow = true,
        alpha = 0.6,
        is_show = false,
        w = btn.w,
        h = btn.h,
        x = btn.x,
        y = btn.y,
        parent_id = btn:get_cooldown_model()._id
      })
      skill_masks[i].native_btn = btn
    elseif btn.slot_type == "物品" then
      local btn = get_native_item(btn.slot_id - 1)
      skill_masks[i].cool_text = class.text:builder({
        type = "text",
        align = "center",
        font_size_auto = 15,
        text = "",
        level = 2,
        shadow = true,
        alpha = 0.6,
        is_show = false,
        w = btn.w,
        h = btn.h,
        x = btn.x,
        y = btn.y,
        parent_id = btn:get_cooldown_model()._id
      })
      skill_masks[i].icon_mask = class.texture:builder({
        parent = skill_masks[i],
        normal_image = "",
        x = -6 * 1.875,
        y = -6 * 1.40625,
        w = 76 * 1.875,
        h = 76 * 1.40625,
        is_show = false
      })
      skill_masks[i].icon_mask.parent_id = game.ui_base_parent.l1._id
      skill_masks[i].icon_mask:rebuild()
      skill_masks[i].count_text = class.panel:builder({
        parent = skill_masks[i],
        normal_image = 'uicustom\\youxiajiaobiao.tga',
        is_show = false,
        text = {
          type = 'text',
          align = "center",
          font_size = 10,
          text = "1",
          shadow = true,
          x = 31,
          y = 38,
          w = 30,
          h = 23,
        }
      })
      --skill_masks[i].count_text.parent_id = game.ui_base_parent.l1._id
      skill_masks[i].count_text:rebuild()
      skill_masks[i].native_btn = btn
    end
  end
  inited = true
else
  game.wait_path("script\\界面\\控制台\\新技能栏.lua:692")(0, function()
    game.player.each_do(function(player)
      print("dummydummydummydummydummydummydummydummydummydummy")
      player.dummy_skill_unit = player:create_unit("怪物模板1", game.point(0, 0))
      for i = 1, 12 do
        local skl = player.dummy_skill_unit:add_skill("空白占位技能", "英雄")
        if skl then
          skl:set_cd(60)
        else
        end
      end
      player.dummy_skill_unit:add_ability("AInv")
      for i = 1, 6 do
        local it = player.dummy_skill_unit:add_item("空白占位技能")
        if it then
          it:set_droppable(false)
          it.skill:set_cd(60)
        end
      end
      game.loop_path("script\\界面\\控制台\\新技能栏.lua:712")(150, function()
        if not inited and player.dummy_skill_unit then
          if player:is_self() then
            jass.ClearSelection()
          end
          player:selectUnit(player.dummy_skill_unit)
        end
      end, true)
      player:event_path("script\\界面\\控制台\\新技能栏.lua:721")("玩家-选择单位")(function(trg, player, unit)
        if unit == player.dummy_skill_unit then

          log.info("玩家技能栏即将初始化", tostring(player))
          game.wait_path("script\\界面\\控制台\\新技能栏.lua:724")(10, function()
            if player:is_self() and not inited then
              for i, btn in ipairs(skill_masks) do
                if not btn.slot_type then
                  local skl = unit:find_skill(i, "英雄")
                  if skl then
                    local btn = get_native_btn(i)
                    skill_masks[i].cool_text = class.text:builder({
                      type = "text",
                      align = "center",
                      font_size_auto = 15,
                      text = "",
                      level = 2,
                      shadow = true,
                      alpha = 0.6,
                      is_show = false,
                      w = btn.w,
                      h = btn.h,
                      x = btn.x,
                      y = btn.y,
                      parent_id = btn:get_cooldown_model()._id
                    })
                    skill_masks[i].skill_level = class.panel:builder({
                      parent = skill_masks[i],
                      normal_image = 'uicustom\\youxiajiaobiao.tga',
                      is_show = false,
                      text = {
                        type = 'text',
                        align = "center",
                        font_size = 10,
                        text = "1",
                        shadow = true,
                        x = 31,
                        y = 38,
                        w = 30,
                        h = 23,
                      }
                    })
                    --skill_masks[i].skill_level.parent_id = game.ui_base_parent.l10._id
                    skill_masks[i].skill_level:rebuild()
                    skill_masks[i].native_btn = btn
                  end
                elseif btn.slot_type == "物品" then
                  local skl = unit:find_skill(btn.slot_id, "物品")
                  if skl then
                    local btn = get_native_item(btn.slot_id - 1)
                    skill_masks[i].cool_text = class.text:builder({
                      type = "text",
                      align = "center",
                      font_size_auto = 10,
                      text = "",
                      level = 2,
                      shadow = true,
                      alpha = 0.6,
                      is_show = false,
                      w = btn.w,
                      h = btn.h,
                      x = 10 + btn.x,
                      y = 10 + btn.y,
                      parent_id = btn:get_cooldown_model()._id
                    })
                    skill_masks[i].icon_mask = class.texture:builder({
                      parent = skill_masks[i],
                      normal_image = "",
                      x = -6 * 1.875,
                      y = -6 * 1.40625,
                      w = 76 * 1.875,
                      h = 76 * 1.40625,
                      is_show = false
                    })
                    skill_masks[i].icon_mask.parent_id = game.ui_base_parent.l1._id
                    skill_masks[i].icon_mask:rebuild()

                    skill_masks[i].count_text = class.panel:builder({
                      parent = skill_masks[i],
                      normal_image = 'uicustom\\youxiajiaobiao.tga',
                      is_show = false,
                      text = {
                        type = 'text',
                        align = "center",
                        font_size = 10,
                        text = "1",
                        shadow = true,
                        x = 31,
                        y = 38,
                        w = 30,
                        h = 23,
                      }
                    })
                    --skill_masks[i].count_text.parent_id = game.ui_base_parent.l1._id
                    skill_masks[i].count_text:rebuild()
                    if skill_masks[i].high_light_mask then
                      skill_masks[i].high_light_mask:rebuild()
                    end
                    skill_masks[i].native_btn = btn
                  end
                end
              end
              inited = true
            end
            unit:remove()
            player.dummy_skill_unit = nil
            log.info("玩家技能栏初始化完成", tostring(player))
          end)
          trg:remove()
        end
      end)
    end)
  end)
end
refresh_timer = ui.loop_path("script\\界面\\控制台\\新技能栏.lua:812")(16, function()
  if not inited then
    return
  end

  local is_select = is_select_ui()

  local u = game.unit.all_units[japi.GetRealSelectUnit()]
  local ou = u
  if not u then
    inventory.clear()
    if showing_tooltips then clear_tip() end
    for _, btn in ipairs(skill_masks) do
      btn:hide()
      for _, name in ipairs({'art','icon_mask','cool_text','count_text','cooldown_model2','high_light_mask','auto_cast_mask','skill_level'}) do
        if btn[name] then btn[name]:hide() end
      end
      inventory.sync_native(btn, false)
    end
    return
  end
  local is_self = u and u:get_owner():is_self()
  local is_store = u and u:is_type("NPC")
  local is_npc = false
  if u then
    is_npc = u:is_type("NPC")
  end
  local controllable = false --u and (is_self or is_store)
  for _, btn in ipairs(skill_masks) do
    local inventory_unit = btn.slot_type == '物品' and inventory.unit(ou)
    local native_item_slot = inventory_unit and inventory.native_slot(inventory_unit, btn.slot_id)
    inventory.sync_native(btn, inventory_unit and not native_item_slot)
    if inventory_unit then
      u = inventory_unit
    elseif btn.slot_type == "物品" and is_npc then
      u = game.player.self.hero
      if game.player.self.helper and game.player.self.hero and ou:get_point() * game.player.self.helper:get_point() <= 512 and ou:get_point() * game.player.self.hero:get_point() > 512 then
        u = game.player.self.helper
      end
    else
      u = game.unit.all_units[japi.GetRealSelectUnit()]
    end
    local need_show
    if btn.shoud_show_for_unit then
      need_show = btn:shoud_show_for_unit(u)
    end
    if native_item_slot then need_show = false end

    if need_show ~= false and (need_show or (not is_select or btn.ignore_select_ui) and u) then
      xpcall(function()
        local skill
        if inventory_unit then
          skill = inventory.skill(u, btn.slot_id)
        elseif btn.get_slot_skill then
          skill = btn:get_slot_skill(u)
        else
          skill = u:find_skill(btn.slot_id, btn.slot_type or u.skill_page or "英雄")
        end
        shop_buttons.sync(btn, u, skill)
        if is_npc and shop_buttons.empty(skill) then skill = nil end
        sync_command_position(btn, skill)
        if inventory_unit or btn.shoud_show_for_skill and btn:shoud_show_for_skill(skill) or skill and not skill:is_hide() then
          btn:show()
          if btn._showing_skl ~= tostring(skill) then
            btn._showing_skl = tostring(skill)
            btn:event_notify("on_skill_change", skill, u)
          end
          if skill then
            if btn.icon_mask then
              if skill.icon_mask then
                btn.icon_mask:show()
                btn.icon_mask:set_normal_image(skill.icon_mask)
              else
                btn.icon_mask:hide()
              end
            end
            if btn.art then
              if btn.slot_type ~= "物品" or not controllable then
                local flag, art = xpcall(skill.get_art, error_handle, skill)
                if not flag then
                  art = "core\\texture.blp"
                end
                btn.art:set_normal_image(art)
                btn.art:show()
              end
              if btn.art.mana_texture then
                if (u and (is_self or is_store)) and skill.owner and (not (skill:is_enable() and skill:is_ability_enable()) or skill:get_cost() > skill.owner:get("魔法")) then
                  if not (skill:is_enable() and skill:is_ability_enable()) then
                    btn.art.disable_texture:show()
                    btn.art.mana_texture:hide()
                  else
                    btn.art.mana_texture:show()
                  end
                else
                  btn.art.mana_texture:hide()
                  btn.art.disable_texture:hide()
                end
              end
              if btn.art.complete_texture then
                if skill:get("complete_flag") then
                  btn.art.complete_texture:show()
                else
                  btn.art.complete_texture:hide()
                end
              end
              if btn.slot_type == "物品" and btn.count_text then
                local it = skill.item
                local mc = it and it.max_stack or 1
                if mc <= 1 then
                  btn.count_text:hide()
                else
                  btn.count_text:show()
                  btn.count_text.text:set_text(it:get_count())
                end
              end
              if btn.skill_level then
                if skill:get_level() > 0 and skill.has_level then
                  btn.skill_level:show()
                  btn.skill_level.text:set_text((skill.anti_level and ((skill.max_level) - skill:get_level()) or skill:get_level()))
                else
                  btn.skill_level:hide()
                end
              end
            end
            local cd = skill:get_cd()
            if is_self then
              if btn.cool_text then
                if cd == 0 then
                  btn.cool_text:hide()
                else
                  local cd_text = string.format(1 <= cd and "%.0f" or "%.1f", cd)
                  btn.cool_text:set_text(cd_text)
                  btn.cool_text:show()
                end
              end
              if btn.cooldown_model2 then
                if cd == 0 then
                  btn.cooldown_model2:hide()
                else
                  btn.cooldown_model2:show()
                  local cd, max_cd = skill:get_show_cd()
                  btn.cooldown_model2:set_show_cd(cd, max_cd)
                  local cd_text = string.format(1 <= cd and "%.0f" or "%.1f", cd)
                  btn.cooldown_model2.text:set_text(cd_text)
                end
              end
            elseif btn.cooldown_model2 then
              btn.cooldown_model2:hide()
            end
            if btn.refresh_effect and 0 < cd and cd < 0.3 and controllable then
              btn.refresh_effect:play()
            end
            if btn.auto_cast_mask then
              if skill.allow_auto_cast then
                if skill._auto_cast_timer then
                  btn.auto_cast_mask:show()
                else
                  btn.auto_cast_mask:hide()
                end
              else
                btn.auto_cast_mask:hide()
              end
            end
            if btn.high_light_mask then
              if skill:get("high_light") or inventory.is_selected(skill) then
                btn.high_light_mask:show()
              else
                btn.high_light_mask:hide()
              end
            end
          else
            if btn.icon_mask then
              btn.icon_mask:hide()
            end
            if btn.art then
              btn.art:hide()
            end
            if btn.cool_text then
              btn.cool_text:hide()
            end
            if btn.count_text then
              btn.count_text:hide()
            end
            if btn.skill_level then
              btn.skill_level:hide()
            end
            if btn.cooldown_model2 then btn.cooldown_model2:hide() end
            if btn.high_light_mask then btn.high_light_mask:hide() end
          end
        else
          if btn._showing_skl then
            btn._showing_skl = nil
            btn:event_notify("on_skill_change", nil, u)
          end
          btn:hide()
          if btn.cooldown_model2 then btn.cooldown_model2:hide() end
          if btn.icon_mask then
            btn.icon_mask:hide()
          end
          if btn.art then
            btn.art:hide()
          end
          if btn.cool_text then
            btn.cool_text:hide()
          end
          if btn.count_text then
            btn.count_text:hide()
          end
          if btn.auto_cast_mask then
            btn.auto_cast_mask:hide()
          end
          if btn.high_light_mask then
            btn.high_light_mask:hide()
          end
          if btn.skill_level then
            btn.skill_level:hide()
          end
        end
      end, error_handle)
    else
      if btn._showing_skl then
        btn._showing_skl = nil
        btn:event_notify("on_skill_change", nil, u)
      end
      btn:hide()
      if btn.cooldown_model2 then btn.cooldown_model2:hide() end
      if btn.icon_mask then
        btn.icon_mask:hide()
      end
      if btn.art then
        btn.art:hide()
      end
      if btn.cool_text then
        btn.cool_text:hide()
      end
      if btn.count_text then
        btn.count_text:hide()
      end
      if btn.auto_cast_mask then
        btn.auto_cast_mask:hide()
      end
      if btn.high_light_mask then
        btn.high_light_mask:hide()
      end
    end
  end
end)
do
  local cool_time = 0
  --ui.register_event({
  --  on_mouse_up = function()
  --    if not inited then
  --      return
  --    end
  --    if is_select_ui() then
  --      return
  --    end
  --    local btn = ui.getMouseFocus()
  --    if btn and btn.type_name ~= "技能" and btn.type_name ~= "物品" then
  --      return
  --    end
  --    local u = japi.GetRealSelectUnit() or 0
  --    u = game.unit.all_units[u]
  --    if not u then
  --      return
  --    end
  --    local x, y = ui.get_mouse_pos()
  --    for index, button in ipairs(skill_masks) do
  --      if button:point_in_rect(x, y) and button.on_button_mouseup_h then
  --        button:event_notify("on_button_mouseup_h")
  --      end
  --    end
  --  end,
  --  on_mouse_down = function()
  --    if not inited then
  --      return
  --    end
  --    if is_select_ui() then
  --      return
  --    end
  --    local btn = ui.getMouseFocus()
  --    if btn and btn.type_name ~= "技能" and btn.type_name ~= "物品" then
  --      return
  --    end
  --    local u = japi.GetRealSelectUnit() or 0
  --    u = game.unit.all_units[u]
  --    if not u then
  --      return
  --    end
  --    local x, y = ui.get_mouse_pos()
  --    for index, button in ipairs(skill_masks) do
  --      if button:point_in_rect(x, y) then
  --        if button.on_button_mousedown_h then
  --          button:event_notify("on_button_mousedown_h")
  --        end
  --        local skill
  --        if button.get_slot_skill then
  --          skill = button:get_slot_skill(u)
  --        else
  --          skill = u:find_skill(button.slot_id, button.slot_type or u.skill_page or "英雄")
  --        end
  --        if skill and not skill:is_hide() then
  --          if skill:get("high_light") and type(skill:get("high_light")) == "number" and skill:get("high_light") & 2 ~= 0 then
  --            skill:set("high_light", false)
  --          end
  --          if game.instance:event_dispatch("异步-玩家点击技能图标", skill) then
  --            ui.block_window_event = true
  --            return
  --          end
  --        end
  --      end
  --    end
  --  end,
  --  on_mouse_right_up = function()
  --    if not inited then
  --      return
  --    end
  --    if is_select_ui() then
  --      return
  --    end
  --    if cool_time > os.clock() then
  --      return
  --    end
  --    cool_time = os.clock() + 0.5
  --    local btn = ui.getMouseFocus()
  --    if btn and btn.type_name ~= "技能" then
  --      return
  --    end
  --    local u = japi.GetRealSelectUnit() or 0
  --    u = game.unit.all_units[u]
  --    if not u then
  --      return
  --    end
  --    local is_npc = u:is_type("NPC")
  --    if not u:get_owner():is_self() and (not is_npc or u.owner_player and not game.player.self:can_control(u.owner_player)) then
  --      return
  --    end
  --    local x, y = ui.get_mouse_pos()
  --    for index, button in ipairs(skill_masks) do
  --      if button.auto_cast_mask and button:point_in_rect(x, y) then
  --        local skill
  --        if button.get_slot_skill then
  --          skill = button:get_slot_skill(u)
  --        else
  --          skill = u:find_skill(button.slot_id, button.slot_type or u.skill_page or "英雄")
  --        end
  --        if not skill or skill:is_hide() then
  --          return
  --        end
  --        if is_npc then
  --          if skill.on_mouse_right_click and (not skill._right_click_cd or game.clock() > skill._right_click_cd) then
  --            skill._right_click_cd = game.clock() + 1000
  --            client.send_message({
  --              type = "skillex",
  --              func_name = "rc",
  --              params = {
  --                skill.uuid
  --              }
  --            })
  --          end
  --        elseif skill.allow_auto_cast and not skill.passive then
  --          client.send_message({
  --            type = "自动施法",
  --            func_name = "set",
  --            params = {
  --              u.uuid,
  --              button.slot_id,
  --              button.slot_type or u.skill_page or "英雄"
  --            }
  --          })
  --        elseif skill.on_mouse_right_click and (not skill._right_click_cd or game.clock() > skill._right_click_cd) then
  --          skill._right_click_cd = game.clock() + 1000
  --          client.send_message({
  --            type = "skillex",
  --            func_name = "rc",
  --            params = {
  --              skill.uuid
  --            }
  --          })
  --        end
  --      end
  --    end
  --  end
  --})
end
game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1208")("单位-失去技能")(function(trg, unit, skl)
  if not inited then
    return
  end
  if not unit:get_owner():is_self() then
    return
  end
  local su = game.unit.all_units[japi.GetRealSelectUnit()]
  if su == unit then
    refresh_timer:on_timer()
  end
end)
game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1216")("单位-获得技能")(function(trg, unit, skl)
  if not inited then
    return
  end
  if not unit:get_owner():is_self() then
    return
  end
  local su = game.unit.all_units[japi.GetRealSelectUnit()]
  if su == unit then
    refresh_timer:on_timer()
  end
end)
game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1224")("本地玩家-选择")(function(trg, c)
  if not inited then
    return
  end
  refresh_timer:on_timer()
end)
game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1229")("单位-获得技能")(function(trg, unit, skill)
  if not inited then
    return
  end
  if skill.is_order then
    return
  end
  if not unit:get_owner():is_self() then
    return
  end
  if skill.slot_type == "物品" then
    return
  end
  local su = game.unit.all_units[japi.GetRealSelectUnit()]
  local ct = game.clock() + 30000
  if su == unit then
    for index, btn in ipairs(skill_masks) do
      local skl
      if btn.get_slot_skill then
        skl = btn:get_slot_skill(su)
      else
        skl = su:find_skill(btn.slot_id, btn.slot_type or su.skill_page or "英雄")
      end
      if btn.levelup_effect and skl and skl:is(skill) and not skl:is_hide() then
        btn.levelup_effect:play()
        break
      end
    end
  else
    game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1254")("本地玩家-选择")(function(trg, su, lastunit)
      if su == unit then
        for index, btn in ipairs(skill_masks) do
          local skl
          if btn.get_slot_skill then
            skl = btn:get_slot_skill(su)
          else
            skl = su:find_skill(btn.slot_id, btn.slot_type or su.skill_page or "英雄")
          end
          if btn.levelup_effect and skl and skl:is(skill) and not skl:is_hide() then
            btn.levelup_effect:play()
            break
          end
        end
        trg:remove()
      elseif game.clock() >= ct then
        trg:remove()
      end
    end)
  end
end)
game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1281")("英雄-技能等级提升")(function(trg, unit, skill, level)
  if level <= 1 then
    return
  end
  if not unit:get_owner():is_self() then
    return
  end
  local su = game.unit.all_units[japi.GetRealSelectUnit()]
  if su == unit then
    for index, btn in ipairs(skill_masks) do
      local skl
      if btn.get_slot_skill then
        skl = btn:get_slot_skill(su)
      else
        skl = su:find_skill(btn.slot_id, btn.slot_type or su.skill_page or "英雄")
      end
      if btn.levelup_effect and skl and skl:is(skill) and not skl:is_hide() then
        btn.levelup_effect:play()
        break
      end
    end
  else
    game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1303")("本地玩家-选择")(function(trg, su, lastunit)
      if su == unit then
        for index, btn in ipairs(skill_masks) do
          local skl
          if btn.get_slot_skill then
            skl = btn:get_slot_skill(su)
          else
            skl = su:find_skill(btn.slot_id, btn.slot_type or su.skill_page or "英雄")
          end
          if btn.levelup_effect and skl and skl:is(skill) and not skl:is_hide() then
            btn.levelup_effect:play()
            break
          end
        end
        trg:remove()
      end
    end)
  end
end)
game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1329")("单位-请求播放技能升级特效")(function(trg, unit, skill, wait_choose, name)
  name = name or "levelup_effect" or "refresh_effect"
  if not unit:get_owner():is_self() and unit.owner_player ~= game.player.self then
    return
  end
  local su = game.unit.all_units[japi.GetRealSelectUnit()]
  if su == unit then
    for index, btn in ipairs(skill_masks) do
      local skl
      if btn.get_slot_skill then
        skl = btn:get_slot_skill(su)
      else
        skl = su:find_skill(btn.slot_id, btn.slot_type or su.skill_page or "英雄")
      end
      if btn[name] and skl and skl:is(skill) and not skl:is_hide() then
        btn[name]:play()
        break
      end
    end
  elseif wait_choose then
    game.instance:event_path("script\\界面\\控制台\\新技能栏.lua:1351")("本地玩家-选择")(function(trg, su, lastunit)
      if su == unit then
        for index, btn in ipairs(skill_masks) do
          local skl
          if btn.get_slot_skill then
            skl = btn:get_slot_skill(su)
          else
            skl = su:find_skill(btn.slot_id, btn.slot_type or su.skill_page or "英雄")
          end
          if btn[name] and skl and skl:is(skill) and not skl:is_hide() then
            btn[name]:play()
            break
          end
        end
        trg:remove()
      end
    end)
  end
end)

function ui.try_find_skill_btn(skill)
  local s = tostring(skill)
  for index, btn in ipairs(skill_masks) do
    if btn._showing_skl == s then
      return btn
    end
  end
  return false
end

function ui.point_in_native_skill_btn(x, y)
  for index, btn in ipairs(skill_masks) do
    if (btn.type_name == "物品" or btn.type_name == "技能") and btn:point_in_rect(x, y) then
      return btn
    end
  end
  return false
end

function ui.point_in_any_skill_btn(x, y)
  for index, btn in ipairs(skill_masks) do
    if btn:point_in_rect(x, y) then
      return btn
    end
  end
  return false
end

function ui.point_in_cancel_btn(x, y)
  local ox, oy = get_skill_pos(table.unpack(ids[12]))
  local w, h = get_skill_size(table.unpack(ids[12]))
  return x >= ox and x <= ox + w and y >= oy and y <= oy + h
end

server.register_event("skillex", {
  rc = function(skill)
    local msg_player = server.player
    local skl = game.skill_class.from_uuid(skill)
    if not skl then
      return
    end
    if not skl.on_mouse_right_click then
      return
    end
    local owner_player = skl.owner_player or skl.owner:get_owner()
    if owner_player and not msg_player:can_control(owner_player) then
      return
    end
    skl:_call_event("on_mouse_right_click", false, msg_player)
  end,
  buy = function(skill)
  end
})
