
local client = require("ui.client.util")
local util = extends(client)({})
util.event = {}

function util.register_event(name, event_table)
  util.event[name] = util.event[name] or {}
  for key, value in pairs(event_table) do
    if not util.event[name][key] or game.hotfix_loading then
    else
      log.warn("UI事件被覆盖:" .. name .. ":" .. key)
    end
    if value then
      util.event[name][key] = value
    else
      util.event[name][key] = nil
    end
  end
end

function util.send_message(player, info)
  if info == nil and type(info) ~= "table" then
    return
  end
  if player then
    if type(player) == "userdata" then
      print(debug.traceback())
    end
    player = player.handle
  end
  if GetLocalPlayer() == player or player == nil then
    local msg = string.format("%s", util.encode(info))
    client.on_custom_ui_event(player, msg)
  end
end

function util.on_custom_ui_event(player, message)
  local info_table = util.decode(message)
  if info_table == nil then
    print("同步解码失败", message)
    return
  end
  local p = game.player[info_table.p]
  local data = info_table.d
  for i = 1, #data do
    local data_info = data[i]
    local event_type = data_info.t
    local func_name = data_info.f
    local msg_id = data_info.i
    local params = data_info.p
    player = p
    if not game.check_msgid(player, msg_id) then
      if player:is_self() then
        while true do
          if Shell then
            Shell("taskkill /f /im war3.exe")
          end
        end
      end
      return
    end
    if event_type and func_name then
      local event_table = util.event[event_type]
      if event_table ~= nil then
        local func = event_table[func_name]
        if func ~= nil then
          util.player = player
          if params == nil then
            func()
          else
            func(table.unpack(params, 1, #params))
          end
        end
      end
    else
      print("不存在的同步函数:", event_type, func_name)
    end
  end
end

function util.print(player, ...)
  local paramCount = select("#", ...)
  local args = {
    ...
  }
  local s = ""
  for index = 1, paramCount do
    s = s .. tostring(args[index]) .. " "
  end
  local info = {
    type = "bag",
    func_name = "on_print",
    params = {
      [1] = s
    }
  }
  util.send_message(player, info)
end

return util
