
local util = require("ui.server.util")
local event = {
  on_sync = function(key_hash, event_hash, args)
    local key = util.get_str(key_hash)
    local event_name = util.get_str(event_hash)
    if key == nil then
      print("同步错误， 不存在的键值", key_hash, debug.traceback())
    end
    if event_name == nil then
      print("同步错误， 不存在的事件名", event_hash, debug.traceback())
    end
    args = args or {}
    local button = game.sync_key_map[key]
    if button == nil then
      print("同步错误， 不存在的按钮", key, debug.traceback())
      return
    end
    for k, v in pairs(args) do
      if type(v) == "table" then
        local str = util.get_str(v[1])
        if str then
          local col = game.sync_key_map[str]
          if col then
            args[k] = col
          end
        end
      end
    end
    if game.instance then
      local player = util.player
      if player:event_dispatch("ui:" .. event_name, player, button, table.unpack(args)) then
        return
      end
    end
    button:event_callback(event_name, util.player, table.unpack(args))
  end
}
util.register_event("sync", event)
