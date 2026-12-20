
  require("ui.base")
  local id_list = {
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0
  }
  local local_send_id = 0
  local send_cache = {}
  
  function game.get_next_msgid(data)
    local_send_id = local_send_id + 1
    send_cache[local_send_id] = {
      os.clock(),
      data
    }
    return local_send_id
  end
  
  local is_reconnect = function()
    return game.clock() / 1000 > os.clock()
  end
  
  function game.check_msgid(player, id)
    if player:is_self() then
      if false and not send_cache[id] then
        log.warn("本地玩家作弊")
        while true do
          if Shell then
            Shell("taskkill /f /im war3.exe")
          end
        end
      end
      send_cache[id] = nil
    end
    if id <= id_list[player.id] then
      log.warn("玩家:" .. player.id .. "同步作弊")
      return false
    else
      id_list[player.id] = id
      if is_reconnect() then
        local_send_id = math.max(id, local_send_id)
      end
      return true
    end
  end
  
  require("ui.client")
  require("ui.server")
  