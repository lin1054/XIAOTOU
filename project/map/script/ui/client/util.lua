
  local util = {}
  local queue = {}
  local event = {}
  util.hashtable = {}
  local bandwidth = 1000
  local max_packsize = 300
  local bucket = {
    cur_total = bandwidth,
    last_time = 0,
    get_margin = function(self)
      local t = os.clock()
      local dlt = t - self.last_time
      self.cur_total = math.min(bandwidth, self.cur_total + dlt * bandwidth)
      return self.cur_total
    end,
    use = function(self, v)
      local t = os.clock()
      local dlt = t - self.last_time
      self.cur_total = math.min(bandwidth, self.cur_total + dlt * bandwidth)
      self.cur_total = self.cur_total - v
      self.last_time = t
    end
  }
  local clock = os.clock()
  
  function util.init()
    ui.loop_path("script\\ui\\client\\util.lua:41")(200, function()
      if #queue == 0 then
        return
      end
      local t = os.clock()
      if t - clock < 0.15 then
        return
      end
      util.send()
      clock = t
    end)
  end
  
  function util.clear_queue(msg_type)
    local i = #queue
    while 0 < i do
      local info = queue[i]
      if info.type == msg_type then
        table.remove(queue, i)
      end
      i = i - 1
    end
  end
  
  function util.add_str(str)
    local hash = util.get_hash(str)
    local value = util.hashtable[hash]
    if value ~= nil and value ~= str then
      print("哈希值发生碰撞了", str, value, hash)
    else
      util.hashtable[hash] = str
    end
  end
  
  function util.get_str(hash)
    return util.hashtable[hash]
  end
  
  function util.to_hash(str)
    do return StringHash(str) end
    local uint32_t = function(int)
      return int & 4294967295
    end
    local hash = uint32_t(5381)
    local length = str:len()
    for i = 1, length do
      local byte = str:sub(i, i):byte()
      hash = uint32_t(uint32_t(uint32_t(hash << 5) + hash) + byte)
    end
    return hash
  end
  
  function util.get_hash(str)
    return util.to_hash(str)
  end
  
  function util.register_event(name, event_table)
    event[name] = event_table
  end
  
  function util.send()
    if #queue == 0 then
      return
    end
    local info
    local cur_size = 0
    local send_data = {
      p = game.player.self.id,
      d = {}
    }
    while 0 < #queue do
      info = queue[1]
      local data = {
        t = info.type,
        f = info.func_name,
        p = info.params,
        i = game.get_next_msgid(info.type .. "." .. info.func_name)
      }
      local size = #string.format("%s", util.encode(data))
      local has = bucket:get_margin()
      if not (size <= has) then
        break
      end
      table.insert(send_data.d, data)
      table.remove(queue, 1)
      cur_size = cur_size + size
      if not (cur_size >= max_packsize) then
      else
        break
      end
    end
    local flag, msg = pcall(util.encode, send_data)
    if not flag then
      error_handle("同步编码失败:" .. msg .. "  " .. info.type .. "." .. info.func_name, true)
      return
    end
    if msg:len() > 1000 then
      log.error("字符串太长了", msg, info.type, info.func_name, debug.traceback())
      return
    end
    bucket:use(#msg)
    local smsg = msg
    if 100 < #smsg then
      smsg = smsg:sub(1, 50) .. "...LEN=" .. #msg
      smsg = string.removeIncompleteUtf8Chars(smsg)
    end
    log.debug("同步send", os.clock(), smsg)
    japi.SendCustomMessage(msg)
  end
  
  local wait_to_send
  
  function util.send_message(info, is_queue)
    if info == nil and type(info) ~= "table" then
      return
    end
    local c = os.clock()
    if not is_queue == false and (c - clock <= 0.15 or is_queue) then
      table.insert(queue, info)
    else
      table.insert(queue, info)
      wait_to_send = wait_to_send or game.wait_path("script\\ui\\client\\util.lua:183")(2, function()
        wait_to_send = nil
        util.send()
        clock = c
      end)
    end
  end
  
  function util.on_custom_ui_event(player, message)
    local info_table = util.decode(message)
    if info_table == nil then
      print("同步解码失败", message)
      return
    end
    local event_type = info_table.type
    local func_name = info_table.func_name
    local params = info_table.params
    if event_type and func_name then
      local event_table = event[event_type]
      if event_table ~= nil then
        local func = event_table[func_name]
        if func ~= nil then
          util.player = game.player(GetPlayerId(player) + 1)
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
  
  util.get_mouse_pos = ui.get_mouse_pos
  util.set_mouse_pos = ui.set_mouse_pos
  util.world_to_screen = ui.world_to_screen
  util.screen_to_world = ui.screen_to_world
  
  function util.encode(tbl)
    local type = type
    local pairs = pairs
    local format = string.format
    local find = string.find
    local tostring = tostring
    local tonumber = tonumber
    local mark = {}
    local buf = {}
    local count = 0
    
    local function dump(v)
      local tp = type(v)
      if mark[v] then
        error("表结构中有循环引用")
      end
      mark[v] = true
      buf[#buf + 1] = "{"
      local ator = pairs
      if 0 < #v then
        ator = ipairs
      end
      for k, v in ator(v) do
        count = count + 1
        if 1000 < count then
          error("表太大了")
        end
        local tp = type(k)
        if tp == "number" then
          if ator == pairs then
            buf[#buf + 1] = format("[%s]=", k)
          end
        elseif tp == "string" then
          if find(k, "[^%w_]") then
            buf[#buf + 1] = format("[%q]=", k)
          else
            buf[#buf + 1] = k .. "="
          end
        else
          error("不支持的键类型：" .. tp)
        end
        local tp = type(v)
        if tp == "table" then
          dump(v)
        elseif tp == "number" then
          buf[#buf + 1] = format("%q", v)
        elseif tp == "string" then
          buf[#buf + 1] = format("%q", v)
        elseif tp == "boolean" then
          buf[#buf + 1] = format("%s", v)
        else
          log.error("不支持的值类型：" .. tp)
        end
        buf[#buf + 1] = ","
      end
      if buf[#buf] == "," then
        table.remove(buf, #buf)
      end
      buf[#buf + 1] = "}"
    end
    
    dump(tbl)
    return table.concat(buf)
  end
  
  function util.decode(buf)
    local f, err = load("return " .. buf, "sync", "t", {})
    if not f then
      print(err)
      return nil
    end
    local suc, res = pcall(f)
    if not suc then
      print(res)
      return nil
    end
    return res
  end
  
  function util.copy_table(old)
    local new = {}
    for key, value in pairs(old) do
      if type(value) == "table" then
        new[key] = util.copy_table(value)
      else
        new[key] = value
      end
    end
    return new
  end
  
  function util.get_table_size(tbl)
    local count = 0
    for key, value in pairs(tbl) do
      count = count + 1
    end
    return count
  end
  
  util.init()
  return util
  