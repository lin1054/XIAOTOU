local function refresh_thief(it)
 local s=it.thief_state
 if s then game.wait(0,function()
  if game.thief then game.thief.refresh(s) end
 end) end
end

local mt = game.unit.__index
local unit = game.unit
local player = game.player
local unit_class = game.unit.__index
unit_class.add_item = game.item.add_item
unit_class.unit_add_item = game.item.unit_add_item
unit_class.find_item = game.item.find_item
unit_class.get_item_slot_id = game.item.get_item_slot_id
unit_class.update_item_bar = game.item.update_item_bar
function unit_class:add_equipment(myName)
  game.item.unit_add_item(self,game.item.create(myName,100,0)) 
end
--监听出售物品
local j_trg = war3.CreateTrigger(function()
  local u = unit.j_unit(jass.GetTriggerUnit())
  if not u then
    return
  end
  local it = game.item.j_item(jass.GetSoldItem())
  if not it then
    return
  end
  it.owner:get_owner():event_notify("玩家-出售物品", it.owner:get_owner(), it.owner, it, true)
  it.owner:event_notify("单位-出售物品", it.owner, it, true)
end)
for i = 1, 13 do
  jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_PAWN_ITEM, nil)
end

--监听使用物品
local j_trg = war3.CreateTrigger(function()
  local u = unit.j_unit(jass.GetTriggerUnit())
  if not u then
    return
  end
  local it = game.item.j_item(jass.GetManipulatedItem())
  if it then
    it.target = it.owner.last_spell_target
    it.owner:event_notify("单位-使用物品", it.owner, it)
  end
end)
for i = 1, 13 do
  jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_USE_ITEM, nil)
end


--监听丢弃物品
local j_trg = war3.CreateTrigger(function()
  local u = unit.j_unit(jass.GetTriggerUnit())
  if not u then
    return
  end
  local it = game.item.j_item(jass.GetManipulatedItem())
  if not it or it.update_flag then
    return
  end
  u:event_notify("单位-丢弃物品", u, it)
  it:on_drop()
  it.owner = nil
  refresh_thief(it)
end)
for i = 1, 13 do
  jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_DROP_ITEM, nil)
end

--监听拾取物品
local j_trg = war3.CreateTrigger(function()
  local u = unit.j_unit(jass.GetTriggerUnit())

  if not u then
    log.debug("没有获取到触发单位", jass.GetTriggerUnit())
    return
  end
  local it = game.item.j_item(jass.GetManipulatedItem())

  if it and not it.update_flag then
    local s=it.thief_state
    if s and u~=s.hero then
      it.update_flag=true
      jass.UnitRemoveItem(u.handle,it.handle)
      local point=it.thief_field_point
      if point then jass.SetItemPosition(it.handle,point[1],point[2]) end
      it.update_flag=nil
      return
    end
    if s and game.thief and game.thief.interaction and game.thief.interaction.can_pickup then
      local allowed,message=game.thief.interaction.can_pickup(s,it)
      if not allowed then
        it.update_flag=true
        jass.UnitRemoveItem(u.handle,it.handle)
        it.update_flag=nil
        it.owner=nil
        s.notice=message;s.notice_time=s.elapsed
        refresh_thief(it)
        return
      end
    end
    it.owner = u
    it.owner:event_notify("单位-拾取物品", it.owner, it)
    refresh_thief(it)
  else
  end
end)
for i = 1, 13 do
  jass.TriggerRegisterPlayerUnitEvent(j_trg, player[i].handle, jass.EVENT_PLAYER_UNIT_PICKUP_ITEM, nil)
end
