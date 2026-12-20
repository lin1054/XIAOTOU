-- 本地只选择格子；实物移动由同步 action 校验并执行。
local client = require('ui.client.util')
local Slots = require('game.map.thief.inventory_slots')
local V = {}
local picked, preview, left_down, right_down
local last_use = -math.huge

function V.unit(selected)
  local p = game.player.self
  local s = p and p.thief
  if not s or not s.hero or not selected then return end
  if selected == s.hero or selected:is_type('NPC') then return s.hero end
end

function V.skill(unit, slot)
  local item = Slots.object(unit, slot)
  return item and item.skill or nil
end

function V.native_slot(unit, slot)
  local item, handle = Slots.object(unit, slot)
  return handle and not item
end

function V.clear()
  picked = nil
  if preview then preview:hide() end
end

function V.is_selected(skill)
  return picked and skill and skill.item == picked.item
end

-- 原生图标与自绘图标不能同时展示；每次刷新都压住引擎重建的旧层。
function V.sync_native(btn, managed)
  if btn.slot_type ~= '物品' or not btn.native_btn then return end
  if managed then
    japi.FrameShow(btn.native_btn._id, false)
    japi.FrameSetEnable(btn.native_btn._id, false)
    btn.inventory_native_hidden = true
  elseif btn.inventory_native_hidden then
    japi.FrameShow(btn.native_btn._id, true)
    japi.FrameSetEnable(btn.native_btn._id, true)
    btn.inventory_native_hidden = nil
  end
end

function V.click(unit, slot, right)
  local skill = V.skill(unit, slot)
  local item = skill and skill.item
  if right then
    if picked then V.clear(); return end
    if not item or not item.thief_uid then return end
    picked = {unit = unit, item = item, uid = item.thief_uid, slot = slot}
    if not preview then
      preview = class.texture:builder({parent = game.ui_base_parent.l10,
        w = 40, h = 40, normal_image = '', is_show = false, alpha = 0.8})
    end
    preview:set_normal_image(skill:get_art())
    local x, y = ui.get_mouse_pos()
    preview:set_position(x + 14, y + 14)
    preview:show()
  elseif picked then
    local source = picked
    V.clear()
    if source.unit ~= unit or source.slot == slot then return end
    client.send_message({type = '小偷初版', func_name = 'action',
      params = {'move_item', source.uid, {from = source.slot, slot = slot, target = item and item.thief_uid or 0}}}, false)
  elseif item and item.thief_uid and os.clock() - last_use >= 0.12 then
    last_use = os.clock()
    client.send_message({type = '小偷初版', func_name = 'action', params = {'use_item', item.thief_uid}}, false)
  end
end

local function current()
  local selected = game.unit.all_units[japi.GetRealSelectUnit()]
  local unit = V.unit(selected)
  if not unit then return end
  local x, y = ui.get_mouse_pos()
  local btn = ui.point_in_native_skill_btn and ui.point_in_native_skill_btn(x, y)
  local focus = ui.getMouseFocus and ui.getMouseFocus()
  if focus and focus ~= btn and (not btn or focus ~= btn.native_btn) then return unit end
  if btn and btn.get_is_show and not btn:get_is_show() then return unit end
  if btn and btn.slot_type == '物品' and not picked and V.native_slot(unit, btn.slot_id) then return unit end
  return unit, btn and btn.slot_type == '物品' and btn.slot_id or nil
end

local function press(right)
  local unit, slot = current()
  local state = slot and {unit = unit, slot = slot} or nil
  if right then right_down = state else left_down = state end
  if state then ui.block_window_event = true
  elseif picked then
    local x,y=ui.get_mouse_pos()
    local focus=ui.getMouseFocus and ui.getMouseFocus()
    if not right and not focus and y<780 and japi.GetMouseX and japi.GetMouseY then
      local source=picked
      client.send_message({type='小偷初版',func_name='action',params={'drop_item',source.uid,
        {from=source.slot,x=japi.GetMouseX(),y=japi.GetMouseY()}}},false)
    end
    V.clear();ui.block_window_event=true;return true
  end
end

local function release(right)
  local state
  if right then state = right_down else state = left_down end
  if right then right_down = nil else left_down = nil end
  if not state then return end
  local unit, slot = current()
  if unit == state.unit and slot == state.slot then V.click(unit, slot, right) end
  return true
end

ui.register_event({
  on_mouse_down = function() return press(false) end,
  on_mouse_up = function() return release(false) end,
  on_mouse_right_down = function() return press(true) end,
  on_mouse_right_up = function() return release(true) end,
  on_key_down = function(key) if key == 27 and picked then V.clear(); return true end end,
  on_update = function()
    if not picked then return end
    local unit = current()
    local skill = unit and V.skill(unit, picked.slot)
    if unit ~= picked.unit or not skill or skill.item ~= picked.item
      or not unit:is_alive() or not japi.IsWindowActive() then V.clear(); return end
    local x, y = ui.get_mouse_pos()
    preview:set_position(x + 14, y + 14)
  end,
})
return V
