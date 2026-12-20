
local func = {
  "AddSpecialEffect",
  "AddSpecialEffectTarget",
  "GetRandomReal",
  "SetUnitState",
  "CreateUnit",
  "CreateItem",
  "RemoveUnit",
  "DestroyEffect",
  "game.unit.__index#add",
  "game.unit.__index#set",
  CreateUnit = true,
  CreateItem = true,
  ["game.unit.__index#add"] = true,
  ["game.unit.__index#set"] = true
}
local white_list = {}
local replace_list = {}
if Lni_path == "" then
  for index, value in ipairs(white_list) do
    white_list[index] = Plugins.unicode.u2a(value)
  end
  local new = {}
  for key, value in pairs(replace_list) do
    new[Plugins.unicode.u2a(key)] = Plugins.unicode.u2a(value)
  end
  replace_list = new
end
white_list = false
local sha1 = require("jass.bignum").sha1
local hex = require("jass.bignum").hex
local md5 = function(str)
  return hex(sha1(str or ""))
end
local jass = require("jass.common")
local server = require("ui.server.util")
local client = require("ui.client.util")
local clock = game.clock
local time_interval = 10000
local time_interval_extra = 40000
local cache_info = {}
local black_list = {}
local md5_list = {}
local src_id = 1
local data_id = 1
local _begin
local async_check = {enable_hook = true}
local lt = -1
local hook_func = function(name, class, fname)
  class = class or jass
  fname = fname or name
  local origin = class[name]
  assert(origin, "没有找到对应函数" .. name)
  rawset(class, name, function(...)
    local ret = origin(...)
    if not async_check.enable_hook then
      return ret
    end
    if game.ignore_async_check then
      return ret
    end
    local src = debug.traceback(nil, 2)
    local osrc
    local sid = black_list[src]
    if not sid then
      osrc = src
      for key, value in pairs(replace_list) do
        src = src:gsub(key, value)
      end
    end
    local t = clock()
    if sid then
      local args
      if func[fname] then
        args = {}
        for index, value in ipairs({
          ...
        }) do
          if type(value) == "table" and value.uuid then
            args[index] = value.uuid
          else
            args[index] = tostring(value)
          end
        end
      end
      args = args and table.concat(args, ",") or ""
      table.insert(cache_info, 1, {
        t,
        data_id,
        sid,
        args
      })
      data_id = data_id + 1
    else
      local flag = white_list and white_list[src]
      if not flag and white_list then
        for _, filter in ipairs(white_list) do
          if src:find(filter) then
            white_list[src] = true
            flag = true
            break
          end
        end
      end
      if not flag then
        black_list[src] = src_id
        black_list[osrc] = src_id
        black_list[src_id] = src
        local args = {}
        if func[fname] then
          for index, value in ipairs({
            ...
          }) do
            if type(value) == "table" and value.uuid then
              args[index] = value.uuid
            else
              args[index] = tostring(value)
            end
          end
        end
        args = table.concat(args, ",")
        table.insert(cache_info, 1, {
          clock(),
          data_id,
          src_id,
          args
        })
        data_id = data_id + 1
        src_id = src_id + 1
      end
    end
    if lt ~= t then
      local index = #cache_info
      local e = t - time_interval_extra
      for i = index, 1, -1 do
        local data = cache_info[i]
        if e > data[1] then
          cache_info[i] = nil
        else
          break
        end
      end
      lt = t
    end
    return ret
  end)
  log.debug("HOOK:", name)
end
local get_sign = function(from, to)
  local data = {}
  for index, dt in ipairs(cache_info) do
    if from <= dt[2] and to >= dt[2] then
      table.insert(data, tostring(dt[1]))
      table.insert(data, tostring(dt[2]))
      table.insert(data, tostring(dt[3]))
      table.insert(data, dt[4])
    end
  end
  data = table.concat(data)
  return md5(data)
end
local dump_to_file = function(from, to)
  local data = {}
  local src_data = {}
  for index, dt in ipairs(cache_info) do
    if from <= dt[2] and to >= dt[2] then
      if not src_data[tostring(dt[3])] then
        src_data[tostring(dt[3])] = true
        src_data[#src_data + 1] = table.concat({
          "src:" .. dt[3],
          black_list[dt[3]]
        }, "\t")
      end
      data[#data + 1] = table.concat({
        dt[2],
        dt[1],
        dt[3],
        dt[4]
      }, "\t")
    end
  end
  data = table.concat(data, "\n")
  src_data = table.concat(src_data, "\n")
  local fname = os.date("%Y%m%d-%H%M%S") .. "_玩家" .. tostring(game.player.self.id)
  log("写入异步分析data", #data)
  storm.save(util.mapPath("日志\\异步分析\\" .. fname .. ".dump_data"), data)
  log("写入异步分析src_data", #src_data)
  storm.save(util.mapPath("日志\\异步分析\\" .. fname .. ".dump_src"), src_data)
  local s = japi.GetWar3Path() .. "\\" .. util.mapPath("日志\\异步分析")
  local s2 = japi.GetWar3Path() .. "\\" .. util.mapPath("日志\\异步分析\\" .. fname)
  game.player.self:sendMsg("异步日志已经捕获\n为您打开记录文件夹\n文件为:" .. s2 .. "\n(一共2个,需要发给群管)")
  game.player.self:sendMsg("异步日志已经捕获\n为您打开记录文件夹\n文件为:" .. s2 .. "\n(一共2个,需要发给群管)")
  game.player.self:sendMsg("异步日志已经捕获\n为您打开记录文件夹\n文件为:" .. s2 .. "\n(一共2个,需要发给群管)")
  Shell("explorer \"" .. Plugins.unicode.u2a(s) .. "\"")
end
local check_data = function(from, to, sign)
  return sign == get_sign(from, to)
end
local ps = game.player.self
local begin_check = function()
  if _begin then
    return
  end
  _begin = true
  if get_player_count() == 1 then
    log.debug("单人局跳过异步检测")
    return
  end
  if game.config["开启异步检测"] ~= 1 then
    log.debug("异步检测未开启")
    return
  end
  if game.server.save_mode ~= "local" and game.server.save_mode ~= "WY" then
    log.debug("平台不支持异步检测")
    return
  end
  for index, name in ipairs(func) do
    local class
    if name:find("#") then
      class = name:match("^(.-)#")
      name = name:match("#(.*)")
      if class then
        class = "return " .. class
        if not pcall(function()
          class = load(class)()
        end) then
          log.warn("无法定位hook:", func[index])
        end
      end
    end
    if name then
      pcall(hook_func, name, class, func[index])
    end
  end
  local lid = 1
  local send_timer
  send_timer = game.loop_path("script\\plugins\\异步检测.lua:263")(time_interval, function()
    if get_player_count() == 1 then
      return
    end
    if get_first_player() ~= ps then
      return
    end
    if lid == data_id then
      return
    end
    print("data_count", #cache_info, src_id, data_id)
    local sign = get_sign(lid, data_id - 1)
    log.debug("自动异步检测:Server校对->", sign)
    client.send_message({
      type = "ybjc",
      func_name = "check",
      params = {
        lid,
        data_id - 1,
        sign
      }
    })
    lid = data_id
  end)
  local cache = {}
  local dumped
  server.register_event("ybjc", {
    log_detail = function(from, to)
      if dumped then
        return
      end
      dumped = true
      async_check.enable_hook = false
      send_timer:pause()
      dump_to_file(from, to)
    end,
    check = function(from, to, sign)
      local index = #cache_info
      local e = clock() - time_interval_extra
      for i = index, 1, -1 do
        local data = cache_info[i]
        if e > data[1] then
          cache_info[i] = nil
        else
          break
        end
      end
      local player = server.player
      if player:is_self() then
        return
      end
      log.debug("自动异步检测:Client校对->", sign)
      if not check_data(from, to, sign) then
        log.debug("client:", get_sign(from, to))
        log.warn("数据异常,疑似异步,开始收集数据(client)", from, to)
        client.send_message({
          type = "ybjc",
          func_name = "log_detail",
          params = {from, to}
        }, true)
        do return end
        local data = {}
        for index, dt in ipairs(cache_info) do
          if from <= dt[2] and to >= dt[2] then
            table.insert(data, string.pack("I", dt[1]))
            table.insert(data, string.pack("I", dt[2]))
            table.insert(data, string.pack("I", dt[3]))
            table.insert(data, string.pack("z", dt[4]))
          end
        end
        data = table.concat(data)
        data = data .. "Z"
        data = string.encodeBase64(data) .. "|"
        local max_length = 800
        for i = 1, #data, max_length do
          client.send_message({
            type = "ybjc",
            func_name = "detail",
            params = {
              data:sub(i, i + max_length - 1)
            }
          }, true)
        end
      end
    end,
    detail = function(data)
      async_check.enable_hook = false
      send_timer:pause()
      local player = server.player
      if ps ~= get_first_player() then
        return
      end
      if not cache[player] then
        log.warn("数据异常,疑似异步,开始收集数据(server)")
        cache[player] = {data}
      else
        table.insert(cache[player], data)
      end
      if data:find("%|$") then
        cache[player] = table.concat(cache[player])
        data = string.sub(cache[player], 1, -2)
        cache[player] = nil
        data = string.decodeBase64(data)
        data = string.sub(data, 1, -2)
        local cache = {}
        local idx = 1
        while idx <= #data do
          local dt = {}
          table.insert(cache, dt)
          for i = 1, 3 do
            dt[i], idx = string.unpack("I", data, idx)
          end
          dt[4], idx = string.unpack("z", data, idx)
        end
        if #cache == 0 then
          return
        end
        local id_offset
        for index, server_cache in ipairs(cache_info) do
          if not id_offset and server_cache[2] == cache[1][2] then
            id_offset = index - 1
            log("id_offset", id_offset)
          end
          if id_offset then
            local client_cache = cache[index - id_offset]
            if client_cache and (client_cache[1] ~= server_cache[1] or client_cache[3] ~= server_cache[3] or client_cache[4] ~= server_cache[4]) then
              log("发现不一致", client_cache[1], server_cache[1], client_cache[3], server_cache[3], client_cache[4], server_cache[4])
              client.send_message({
                type = "ybjc",
                func_name = "need_more",
                params = {
                  player.id,
                  client_cache[2]
                }
              }, true)
              send_timer:pause()
              return
            else
              log("client_cache缺失", index - id_offset, index)
            end
          end
        end
        if cache[#cache][2] >= data_id then
          client.send_message({
            type = "ybjc",
            func_name = "need_more",
            params = {
              player.id,
              data_id
            }
          }, true)
          send_timer:pause()
        end
      end
    end,
    need_more = function(pid, data_id)
      if pid ~= ps.id then
        return
      end
      for index, client_cache in ipairs(cache_info) do
        if client_cache[2] == data_id then
          local sid = client_cache[3]
          local src = black_list[sid]
          client_cache[5] = src
          client_cache = util.json.encode(client_cache)
          client_cache = string.encodeBase64(client_cache) .. "|"
          local max_length = 800
          for i = 1, #client_cache, max_length do
            client.send_message({
              type = "ybjc",
              func_name = "more_detail",
              params = {
                client_cache:sub(i, i + max_length - 1)
              }
            }, true)
          end
          break
        end
      end
    end,
    more_detail = function(data)
      local player = server.player
      if ps ~= get_first_player() then
        return
      end
      if not cache[player] then
        cache[player] = data
      else
        cache[player] = cache[player] .. data
      end
      if cache[player]:find("%|$") then
        data = string.sub(cache[player], 1, -2)
        cache[player] = nil
        data = string.decodeBase64(data)
        local client_data = util.json.decode(data)
        for index, server_cache in ipairs(cache_info) do
          if server_cache[2] == client_data[2] then
            if Lni_path == "" then
              client_data[5] = Plugins.unicode.a2u(client_data[5])
              server_cache[5] = Plugins.unicode.a2u(black_list[server_cache[3]])
            end
            local msg = table.concat({
              "自动异步检测",
              "server:  time=" .. server_cache[1],
              "args=" .. server_cache[4],
              server_cache[5],
              "============================",
              "client:  time=" .. client_data[1],
              "args=" .. client_data[4],
              client_data[5]
            }, "\n")
            game.instance:event_notify("客户端-主动上报信息", msg)
            log.error(msg)
            return
          end
        end
        if Lni_path == "" then
          client_data[5] = Plugins.unicode.a2u(client_data[5])
        end
        local msg = table.concat({
          "自动异步检测",
          "server:  nil",
          "============================",
          "client:  time=" .. client_data[1],
          "args=" .. client_data[4],
          client_data[5]
        }, "\n")
        game.instance:event_notify("客户端-主动上报信息", msg)
        log.error(msg)
      end
    end
  })
  log.debug("自动异步检测已加载")
end
return function(l)
  l.async_check = async_check
  l.begin_async_check = begin_check
  return true
end
