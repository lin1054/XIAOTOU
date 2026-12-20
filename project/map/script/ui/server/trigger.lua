
local util = require("ui.server.util")
local japi = require("jass.japi")
local trg = CreateTrigger()
register_japi([[
    native DzTriggerRegisterSyncData takes trigger trig, string prefix, boolean server returns nothing
    native DzSyncData takes string prefix, string data returns nothing
    native DzGetTriggerSyncData takes nothing returns string
    native DzGetTriggerSyncPlayer takes nothing returns player
]])
if japi.DzTriggerRegisterSyncData then
  print("注册网易同步事件")
  local SendCustomMessage = japi.SendCustomMessage
  rawset(japi, "SendCustomMessage", function(msg)
    japi.DzSyncData("ui", msg)
  end)
  japi.DzTriggerRegisterSyncData(trg, "ui", false)
  TriggerAddAction(trg, function()
    local message = japi.DzGetTriggerSyncData()
    local player = japi.DzGetTriggerSyncPlayer()
    local sort_msg = message
    if 100 < #sort_msg then
      sort_msg = message:sub(1, 50) .. "...LEN=" .. #message
      sort_msg = string.removeIncompleteUtf8Chars(sort_msg)
    end
    game.wait_path("script\\ui\\server\\trigger.lua:31")(0, function()
      log.debug("网易同步", GetPlayerId(player) + 1, sort_msg)
      util.on_custom_ui_event(player, message)
    end)
  end)
else
  print("注册自定义同步事件")
  japi.RegisterMessageEvent(trg)
  TriggerAddAction(trg, function()
    local message = japi.GetTriggerMessage()
    local player = japi.GetMessagePlayer()
    local sort_msg = message
    if 100 < #sort_msg then
      sort_msg = sort_msg:sub(1, 50) .. "...LEN=" .. #message
      sort_msg = string.removeIncompleteUtf8Chars(sort_msg)
    end
    game.wait_path("script\\ui\\server\\trigger.lua:50")(0, function()
      log.debug("内置同步", GetPlayerId(player) + 1, sort_msg)
      util.on_custom_ui_event(player, message)
    end)
  end)
end
