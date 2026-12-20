local hook = require("jass.hook")
local japi = require("jass.japi")
local message = require("jass.message")
local dbg = require("jass.debug")
local base
local width, height = 0, 0
local pointer
local left_is_down = false
local left_button_list = {}
local right_button_list = {}
local right_is_down = false
local button_enter_event_list = {}
local button_leave_event_list = {}
local is_active = true
local clock = os.clock()
local texture
local world_controls = {}
local ht = InitHashtable()
local holdingKeys = {}
local enter_item = -1
local local_selecting = -1
local local_selecting_item = -1
ui.holdingKeys = holdingKeys

function ui.is_holding(key)
  return not not japi.GetKeyState(KEY[key])
end

local get_j_object = function(handle)
  if not handle or handle == 0 then
    return nil
  end
  return game.unit.all_units[handle] or game.item.all_items[handle]
end
local get_handle_type = function(handle)
  if handle == nil or handle == 0 then
    return nil
  end
  if GetHandleId(handle) == 1048576 then
    return nil
  end
  local retval
  RemoveSavedHandle(ht, 1, 1)
  SaveFogStateHandle(ht, 1, 1, handle)
  if LoadItemHandle(ht, 1, 1) ~= nil and LoadItemHandle(ht, 1, 1) ~= 0 then
    retval = 1
  elseif LoadUnitHandle(ht, 1, 1) ~= nil and LoadUnitHandle(ht, 1, 1) ~= 0 then
    retval = 2
  end
  RemoveSavedHandle(ht, 1, 1)
  return retval
end
local game_event_callback = function(name, ...)
  local hash_table = {}
  local ret = false
  for index, event_table in ipairs(ui.game_event) do
    local func = event_table[name]
    if func ~= nil and not ret then
      ret = func(...)
    end
  end
  return ret
end

function ui.getMouseFocus()
  local id = japi.GetMouseFocus()
  local button = class.button.button_map[id]
  if button and button:point_in_rect(ui.get_mouse_pos()) then
    return button
  end
end

ui.sync_queue = {}
ui.game_event = {}

function ui.register_event(module)
  table.insert(ui.game_event, module)
end

function ui.get_mouse_pos()
  local x = japi.GetMouseVectorX() / 1024
  local y = -(japi.GetMouseVectorY() - 768) / 768
  x = x * 1920
  y = y * 1080
  return x, y
end

function ui.set_mouse_pos(x, y)
  x = x / 1920 * 1024
  y = 768 - y / 1080 * 768
  japi.SetMousePos(x, y)
end

function ui.world_to_screen(x, y, z)
  local screen_x, screen_y, scale = message.world_to_screen(x, y, z)
  if screen_x and screen_y then
    return screen_x * 1920 / 0.8, screen_y * 768 / 0.6, scale
  end
end

function ui.screen_to_world(x, y)
  local screen_x, screen_y = x / 1920 * 0.8, y / 1080 * 0.6
  return message.screen_to_world(screen_x, screen_y)
end

function ui.bind_world(control, enable)
  if enable then
    world_controls[control] = true
  else
    world_controls[control] = nil
  end
end

function ui.add_event_sync(control, event_name, ...)
  table.insert(ui.sync_queue, {
    control = control,
    event_name = event_name,
    args = {
      ...
    },
    count = select("#", ...)
  })
end

function ui.get_buttons_on_xy(x, y)
  local btns = {}
  for id, button in pairs(class.button.button_map) do
    if button:get_is_show() and button:point_in_rect(x, y) then
      btns[#btns + 1] = button
    end
  end
  UI.sort_controls_by_level(btns)
  return btns
end

ui.wait_path("script\\ui\\base\\detail\\game.lua:169")(0, function()
  base.on_init()
end)
local message = require("jass.message")
local get_unit_on_mouse = function()
  local p = game.point(message.mouse())
  local g = game.async_selector():in_range(p, 32):allow_god():of_visible(game.player.self):sort_nearest(p):get()
  return g[1] and g[1].handle
end
register_japi("native DzGetUnitUnderMouse takes nothing returns unit\n")
UI.under_mouse_checker = ui.loop_path("script\\ui\\base\\detail\\game.lua:182")(16, function(timer)
  if game.GetFps() > game.config["低帧率阈值"] then
    timer.timeout = 16
  else
    timer.timeout = 200
  end
  local jui = ui.getMouseFocus() ~= nil
  local object, type
  if japi.DzGetUnitUnderMouse then
    object = japi.DzGetUnitUnderMouse()
    if get_handle_type(object) == 1 then
      enter_item = object
    else
      enter_item = -1
    end
  else
    if enter_item ~= -1 then
      local obj = not jui and japi.GetTargetObject()
      if obj and get_handle_type(obj) == 1 and obj ~= enter_item then
        local it = game.item.j_item(enter_item)
        if it and it._index then
          japi.SetUnitPressUIVisible(enter_item, true)
        end
        object = obj
        enter_item = obj
        japi.SetUnitPressUIVisible(enter_item, false)
      else
        local it = game.item.j_item(enter_item)
        if it and it.owner then
          japi.SetUnitPressUIVisible(enter_item, true)
          enter_item = -1
        elseif not it or not it._index then
          enter_item = -1
        else
          local x, y = jass.GetItemX(enter_item), jass.GetItemY(enter_item)
          local mx, my = message.mouse()
          local dx, dy = mx - x, my - y
          if 0 < dy then
            dy = dy * 0.3
          end
          if 1500 < dx * dx + dy * dy then
            japi.SetUnitPressUIVisible(enter_item, true)
            enter_item = -1
          else
            object = enter_item
          end
        end
      end
    end
    if not object then
      if enter_item == -1 then
        local obj = not jui and japi.GetTargetObject()
        if obj and get_handle_type(obj) == 1 then
          object = obj
          enter_item = obj
          japi.SetUnitPressUIVisible(enter_item, false)
        end
      end
      object = object or not jui and get_unit_on_mouse()
    end
  end
  if object ~= nil then
    if object ~= pointer then
      if pointer then
        type = get_handle_type(pointer)
        if type == 1 then
          base.on_item_mouse_leave(pointer)
        elseif type == 2 then
          base.on_unit_mouse_leave(pointer)
        end
      end
      type = get_handle_type(object)
      if type == 1 then
        base.on_item_mouse_enter(object)
      elseif type == 2 then
        base.on_unit_mouse_enter(object)
      end
      pointer = object
    end
  elseif pointer then
    type = get_handle_type(pointer)
    if type == 1 then
      base.on_item_mouse_leave(pointer)
    elseif type == 2 then
      base.on_unit_mouse_leave(pointer)
    end
    pointer = nil
  end
  if japi.IsWindowActive() == false and is_active == true then
    is_active = false
    if left_is_down or right_is_down then
      base.on_mouse_up()
      base.on_mouse_right_up()
    end
  else
    is_active = true
  end
end)
local last_select
ui.loop_path("script\\ui\\base\\detail\\game.lua:305")(1, function()
  local handle = japi.GetRealSelectUnit() or 0
  if 0 < local_selecting_item then
    local it = game.item.all_items[local_selecting_item]
    if not (not (0 < handle) and it) or it.removed or it.owner then
      if 0 < handle and last_select and os.clock() - last_select[1] < 0.03 and handle == last_select[2] then
        return
      end
      game.player.self.async_selected = get_j_object(handle)
      game.instance:event_notify("本地玩家-选择", get_j_object(handle), it)
      local_selecting_item = -1
      local_selecting = handle
      last_select = nil
      return
    end
  elseif handle ~= local_selecting then
    local l, c
    if handle ~= 0 then
      if local_selecting ~= 0 then
        l = game.unit.all_units[local_selecting]
      end
      c = game.unit.all_units[handle]
    end
    local_selecting = handle
    game.player.self.async_selected = c
    game.instance:event_notify("本地玩家-选择", c, l)
    last_select = nil
  end
end)
local down_x, down_y = 0, 0
local _is_drag = false
local event_cooler = {}
base = {
  on_mouse_down = function()
    local button = ui.getMouseFocus()
    left_is_down = true
    down_x = japi.GetMouseVectorX() / 1024 * 1920
    down_y = -(japi.GetMouseVectorY() - 768) / 768 * 1080
    if button == nil then
      local list = ui.get_buttons_on_xy(down_x, down_y)
      for id, btn in ipairs(list) do
        if btn.is_enter then
          button = btn
          break
        end
      end
    end
    if button ~= nil then
      button.is_down = true
      if button.active_image and button.active_image ~= "" then
        button:set_active_image(button.active_image)
        if button.auto_bg and button.auto_bg.auto_active_image then
          button.auto_bg:set_normal_image(button.auto_bg.auto_active_image)
        end
        if button.auto_text and button.auto_text.active_color then
          button.auto_text:set_color(button.auto_text.active_color)
        end
      end
      button:event_notify("on_button_mousedown")
      table.insert(left_button_list, button)
      if button.is_drag == true and button.is_enable then
        width, height = button.w, button.h
        
        local function check_drag()
          if left_is_down == true then
            if texture ~= nil then
              base.on_mouse_up()
            end
            local x = japi.GetMouseVectorX() / 1024 * 1920
            local y = -(japi.GetMouseVectorY() - 768) / 768 * 1080
            if (x - down_x) * (x - down_x) + (y - down_y) * (y - down_y) < (button.drag_trigger_distance2 or button.is_scroll_button and 0 or 900) then
              game.wait_path("script\\ui\\base\\detail\\game.lua:393")(16, check_drag)
              return
            end
            local flag = button:event_notify("on_button_begin_drag")
            if flag == false then
              return
            end
            texture = class.texture:builder({
              x = x - button.w / 2,
              y = y - button.h / 2,
              w = width,
              h = height,
              normal_image = button.normal_image,
              alpha = 0.8
            })
            texture.button = button
            _is_drag = true
          end
        end
        
        game.wait_path("script\\ui\\base\\detail\\game.lua:417")(16, check_drag)
      end
    end
    local ret = game_event_callback("on_mouse_down")
    return ret
  end,
  on_mouse_up = function()
    local button = ui.getMouseFocus()
    left_is_down = false
    local x, y = ui.get_mouse_pos()
    if button == nil then
      local list = ui.get_buttons_on_xy(down_x, down_y)
      for id, btn in ipairs(list) do
        if btn.is_enter then
          button = btn
          break
        end
      end
    end
    if texture ~= nil then
      if button == texture.button then
        for id, btn in pairs(class.button.button_map) do
          if btn.is_enter and btn:get_is_show() and btn ~= texture.button then
            button = btn
            break
          end
        end
      end
      if button == texture.button then
        texture.button:event_notify("on_button_drag_and_drop", nil, x, y)
      else
        texture.button:event_notify("on_button_drag_and_drop", button, x, y)
      end
      texture:destroy()
      texture = nil
    end
    for index, object in ipairs(left_button_list) do
      object.is_down = nil
      if object.is_enter and object.hover_image and object.hover_image ~= "" then
        object:set_hover_image(object.hover_image)
        if object.auto_bg and object.auto_bg.auto_hover_image then
          object.auto_bg:set_normal_image(object.auto_bg.auto_hover_image)
        end
        if object.auto_text and object.auto_text.hover_color then
          object.auto_text:set_color(object.auto_text.hover_color)
        end
      else
        object:set_normal_image(object.normal_image)
        if object.auto_bg and object.auto_bg.auto_normal_image then
          object.auto_bg:set_normal_image(object.auto_bg.auto_normal_image)
        end
        if object.auto_text and object.auto_text.normal_color then
          object.auto_text:set_color(object.auto_text.normal_color)
        end
      end
      if object ~= button then
        object:event_notify("on_button_mouseup")
      else
        if object.is_enable and not _is_drag and object:point_in_rect(x, y) then
          object.clicked_count = (object.clicked_count or 0) + 1
          object:event_notify("on_button_clicked")
          local time = os.clock()
          if object._click_time and time - object._click_time <= 0.3 then
            object:event_notify("on_button_double_clicked")
          end
          object._click_time = time
        end
        object:event_notify("on_button_mouseup")
      end
    end
    left_button_list = {}
    local ret = game_event_callback("on_mouse_up")
    if enter_item and 0 < enter_item and local_selecting ~= enter_item then
      last_select = {
        os.clock(),
        local_selecting
      }
      game.player.self.async_selected = get_j_object(enter_item)
      game.instance:event_notify("本地玩家-选择", get_j_object(enter_item), get_j_object(local_selecting))
      local_selecting = enter_item
      local_selecting_item = enter_item
    end
    _is_drag = false
    return ret
  end,
  on_mouse_right_down = function()
    local button = ui.getMouseFocus()
    right_is_down = true
    if button == nil then
      local list = ui.get_buttons_on_xy(down_x, down_y)
      for id, btn in ipairs(list) do
        if btn.is_enter then
          button = btn
          break
        end
      end
    end
    if button ~= nil then
      button:event_notify("on_button_right_mousedown")
      table.insert(right_button_list, button)
    end
    return game_event_callback("on_mouse_right_down")
  end,
  on_mouse_right_up = function()
    local button = ui.getMouseFocus()
    right_is_down = false
    if button == nil then
      local list = ui.get_buttons_on_xy(down_x, down_y)
      for id, btn in ipairs(list) do
        if btn.is_enter then
          button = btn
          break
        end
      end
    end
    for index, object in ipairs(right_button_list) do
      if object ~= button then
        object:event_notify("on_button_right_mouseup")
      else
        object:event_notify("on_button_right_mouseup")
        button:event_notify("on_button_right_clicked")
      end
    end
    right_button_list = {}
    local ret
    local handle = japi.DzGetUnitUnderMouse and japi.DzGetUnitUnderMouse() or japi.GetTargetObject()
    local type = get_handle_type(handle)
    if type == 1 then
      ret = game_event_callback("on_item_right_clicked", handle) or ret
    else
      ret = type == 2 and game_event_callback("on_unit_right_clicked", handle) or ret
    end
    ret = game_event_callback("on_mouse_right_up") or ret
    return ret
  end,
  on_mouse_move = function()
    local x, y = ui.get_mouse_pos()
    if texture ~= nil then
      local button = texture.button
      texture:set_position(x - texture.w / 2, y - texture.h / 2)
      button:event_notify("on_button_update_drag", texture, x - button.w / 2, y - button.h / 2)
    end
    local btns = {}
    for id, button in pairs(class.button.button_map) do
      if button:get_is_show() then
        if button:point_in_rect(x, y) then
          btns[#btns + 1] = button
        elseif button.is_enter == true then
          table.insert(button_leave_event_list, button)
          button.is_enter = nil
        end
      elseif button.is_enter == true then
        table.insert(button_leave_event_list, button)
        button.is_enter = nil
      end
    end
    UI.sort_controls_by_level(btns)
    for id, button in ipairs(btns) do
      if button.is_enter == nil and id == 1 then
        button.is_enter = true
        table.insert(button_enter_event_list, button)
      elseif button.is_enter and 1 < id and not button.move_event_ignore_highest then
        table.insert(button_leave_event_list, button)
        button.is_enter = nil
      end
      if (button.is_enter or button.move_event_ignore_highest) and button.is_move_event then
        button:event_notify("on_button_mouse_move", x, y)
      end
    end
    if UI.under_mouse_checker then
      UI.under_mouse_checker:on_timer()
    end
    if 0 < #button_leave_event_list then
      class.ui_base.remove_tooltip()
    end
    for i = #button_leave_event_list, 1, -1 do
      local button = button_leave_event_list[i]
      button:event_notify("on_button_mouse_leave")
      table.remove(button_leave_event_list, i)
      if button.is_down and button.active_image and button.active_image ~= "" then
        button:set_active_image(button.active_image)
        if button.auto_bg and button.auto_bg.auto_active_image then
          button.auto_bg:set_normal_image(button.auto_bg.auto_active_image)
        end
        if button.auto_text and button.auto_text.active_color then
          button.auto_text:set_color(button.auto_text.active_color)
        end
      else
        button:set_normal_image(button.normal_image)
        if button.auto_bg and button.auto_bg.auto_normal_image then
          button.auto_bg:set_normal_image(button.auto_bg.auto_normal_image)
        end
        if button.auto_text and button.auto_text.normal_color then
          button.auto_text:set_color(button.auto_text.normal_color)
        end
      end
    end
    for i = #button_enter_event_list, 1, -1 do
      local button = button_enter_event_list[i]
      button:event_notify("on_button_mouse_enter")
      table.remove(button_enter_event_list, i)
      if button.hover_image and button.hover_image ~= "" then
        button:set_hover_image(button.hover_image)
        if button.auto_bg and button.auto_bg.auto_hover_image then
          button.auto_bg:set_normal_image(button.auto_bg.auto_hover_image)
        end
        if button.auto_text and button.auto_text.hover_color then
          button.auto_text:set_color(button.auto_text.hover_color)
        end
      else
        button:set_normal_image(button.normal_image)
        if button.auto_bg and button.auto_bg.auto_normal_image then
          button.auto_bg:set_normal_image(button.auto_bg.auto_normal_image)
        end
        if button.auto_text and button.auto_text.normal_color then
          button.auto_text:set_color(button.auto_text.normal_color)
        end
      end
    end
    game_event_callback("on_mouse_move")
  end,
  on_mouse_wheeldelta = function()
    if os.clock() - (event_cooler.on_mouse_wheeldelta or -1) < 0.03 then
      return event_cooler.block_mouse_wheeldelta
    end
    event_cooler.on_mouse_wheeldelta = os.clock()
    local x = japi.GetMouseVectorX() / 1024
    local y = -(japi.GetMouseVectorY() - 768) / 768
    x = x * 1920
    y = y * 1080
    local bool = japi.GetWheelDelta() > 0
    local on_panel
    local panels = {}
    for id, panel in pairs(class.panel.panel_map) do
      if panel:get_is_show() and (panel.is_scroll or panel.is_block_wheel) and panel:point_in_rect(x, y) then
        panels[#panels + 1] = panel
      end
    end
    UI.sort_controls_by_level(panels)
    local first_panel = panels[1]
    if first_panel then
      local panel = first_panel
      local x = panel.scroll_x or 0
      if bool then
        if 0 < x then
          x = x - (panel.scroll_interval_x or 10)
        end
      elseif x + panel.w < panel:get_child_max_x() then
        x = x + (panel.scroll_interval_x or 10)
      end
      panel.wheel_scroll_x = x
      local y = panel.scroll_y or 0
      if bool then
        if 0 < y then
          y = y - (panel.scroll_interval_y or 10)
        end
      elseif y + panel.h < panel:get_child_max_y() then
        y = y + (panel.scroll_interval_y or 10)
      end
      panel.wheel_scroll_y = y
      panel:event_notify("on_panel_scroll", bool)
      panel:event_notify("on_panel_scroll_fix", bool)
      on_panel = panel
    end
    event_cooler.block_mouse_wheeldelta = not not game_event_callback("on_mouse_wheeldelta", bool, on_panel)
    if flag then
      event_cooler.on_mouse_wheeldelta = os.clock() + 0.03
    end
    return event_cooler.block_mouse_wheeldelta
  end,
  on_key_down = function()
    local code = japi.GetTriggerKey()
    local str = KEY_STR[code]
    if not str then
      return
    end
    local t = os.clock()
    if t - (holdingKeys[str] or 0) < 1 then
      holdingKeys[str] = t
      return
    end
    holdingKeys[str] = t
    if str then
      for id, button in pairs(class.button.button_map) do
        if button.is_enable and button.keys and (button:get_is_show() or button.hide_has_event) then
          for index, key in ipairs(button.keys) do
            if key == str and not japi.GetChatState() then
              button:event_notify("on_button_key_down", str)
              break
            end
          end
        end
      end
    end
    return game_event_callback("on_key_down", code)
  end,
  on_key_up = function()
    local code = japi.GetTriggerKey()
    local str = KEY_STR[code]
    if not str then
      return
    end
    holdingKeys[str] = nil
    if str then
      for id, button in pairs(class.button.button_map) do
        if button.is_enable and button.keys and (button:get_is_show() or button.hide_has_event) then
          for index, key in ipairs(button.keys) do
            if key == str and not japi.GetChatState() then
              button:event_notify("on_button_key_up", str)
              break
            end
          end
        end
      end
    end
    return game_event_callback("on_key_up", code)
  end,
  on_item_mouse_enter = function(item_handle)
    game_event_callback("on_item_mouse_enter", item_handle)
  end,
  on_item_mouse_leave = function(item_handle)
    game_event_callback("on_item_mouse_leave", item_handle)
  end,
  on_unit_mouse_enter = function(unit_handle)
    game_event_callback("on_unit_mouse_enter", unit_handle)
  end,
  on_unit_mouse_leave = function(unit_handle)
    game_event_callback("on_unit_mouse_leave", unit_handle)
  end,
  on_update_window_size = function()
    game_event_callback("on_update_window_size")
  end,
  on_update = function()
    local c = os.clock()
    local delta = c - clock
    clock = c
    ui.last_on_update_clock = c
    base.on_mouse_move()
    game_event_callback("on_update", delta)
    for control in pairs(world_controls) do
      control:update_world_position()
    end
  end,
  on_init = function()
    game_event_callback("on_init")
  end
}
local event = {
  base.on_mouse_down,
  base.on_mouse_up,
  base.on_mouse_right_down,
  base.on_mouse_right_up,
  base.on_mouse_move,
  base.on_mouse_wheeldelta,
  base.on_key_down,
  base.on_key_up,
  base.on_update_window_size,
  base.on_update
}

function WindowEventCallBack(event_id)
  if event[event_id] ~= nil then
    local bool, ret = xpcall(event[event_id], error_handle)
    if ui.block_window_event then
      ui.block_window_event = nil
      return true
    end
    return ret
  end
  return false
end

local frame_event = {
  [9] = function(frame, id)
    local edit = class.edit.edit_map[frame]
    if edit == nil then
      return
    end
    local text = edit:get_text()
    if edit.text ~= text then
      local old_text = edit.text
      edit.text = text
      edit:event_notify("on_edit_text_changed", text, old_text)
    end
  end
}

function FrameEventCallBack(frame, id)
  if frame_event[id] then
    xpcall(frame_event[id], error_handle, frame, id)
  end
end

return ui
