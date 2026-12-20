
local jass = require("jass.common")

function game.player.__index:selectUnit(u)
  if self == game.player.self then
    if u and japi.GetRealSelectUnit() == u.handle then
      return
    end
    jass.ClearSelection()
    if u then
      jass.SelectUnit(u.handle, true)
    end
  end
end

function game.player.__index:addSelect(u)
  if self == game.player.self then
    if japi.GetRealSelectUnit() == u.handle then
      return
    end
    jass.SelectUnit(u.handle, true)
  end
end

function game.player.__index:removeSelect(u)
  if self == game.player.self then
    jass.SelectUnit(u.handle, false)
  end
end

game.ignore_select = 0
local global_wait = {}
local cache = {}
local function trace_selection(stage, player, count)
  if game.unit_create_trace then game.unit_create_trace.record('selection/'..stage, 'player='..player.id..' count='..count) end
  if game.hero_f1_trace_until and game.clock()<=game.hero_f1_trace_until and log and log.debug then
    log.debug('hero-selection/'..stage,player.id,count)
  end
end
local j_trg = war3.CreateTrigger(function()
  if game.unit_create_trace then
    game.unit_create_trace.record('selection/native-event', 'unit='..tostring(jass.GetTriggerUnit())..' event='..tostring(jass.GetTriggerEventId()))
  end
  local u = game.unit(jass.GetTriggerUnit())
  if not u then
    return
  end
  local player = game.player(jass.GetTriggerPlayer())
  if game.ignore_select > 0 then
    game.ignore_select = game.ignore_select - 1
    return
  end
  if jass.GetTriggerEventId() == jass.EVENT_PLAYER_UNIT_SELECTED then
    if u:get_owner() == player then
      cache[player] = cache[player] or {}
      table.insert(cache[player], u)
      global_wait[player] = global_wait[player] or game.wait_path("script\\game\\map\\player\\select.lua:53")(0, function()
        -- 先摘下本批队列；回调中再次选择时必须安排下一批，不能混入或被清空。
        local selected = cache[player] or {}
        cache[player] = nil
        global_wait[player] = nil
        local batch = {}
        for _, candidate in ipairs(selected) do
          if not candidate.removed then batch[#batch+1] = candidate end
        end
        trace_selection('begin',player,#batch)
        for _, selected_unit in ipairs(batch) do
          if not selected_unit.removed then
            player:event_notify("玩家-选择单位", player, selected_unit, batch)
            if not selected_unit.removed then selected_unit:event_notify("单位-被选择", selected_unit, player) end
          end
        end
        trace_selection('end',player,#batch)
      end)
    else
      player:event_notify("玩家-选择单位", player, u, {u})
      u:event_notify("单位-被选择", u, player)
    end
  else
    player:event_notify("玩家-取消选择单位", player, u)
  end
end)
table.insert(WorkAfterRequire, function()
  for i = 1, 16 do
    jass.TriggerRegisterPlayerUnitEvent(j_trg, game.player[i].handle, jass.EVENT_PLAYER_UNIT_SELECTED, nil)
    jass.TriggerRegisterPlayerUnitEvent(j_trg, game.player[i].handle, jass.EVENT_PLAYER_UNIT_DESELECTED, nil)
  end
end)
