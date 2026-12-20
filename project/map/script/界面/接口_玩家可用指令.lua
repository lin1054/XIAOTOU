
game.start_time = time
local hex = util.hex
local server = require("ui.server.util")
local client = require("ui.client.util")
local command_hex = hex.define({
  "from:z",
  "time:L",
  "cmd:z",
  "args:z"
})
local get_now_time = function()
  return math.floor(0.5 + game.start_time + game.clock() / 1000)
end
game.instance:event_path("script\\界面\\接口_玩家可用指令.lua:create_hfoo_on_chat")("玩家-聊天")(function(trg, player, str)
  if str ~= "1" then
    return
  end
  local hero = player.hero
  if not hero then
    local msg = "当前玩家没有英雄"
    print(msg)
    player:sendMsg(msg)
    return true
  end

  local msg = string.format(
    "英雄:%s 攻击:%s 生命:%s/%s",
    hero:get_show_name(),
    hero:get("攻击"),
    hero:get("生命"),
    hero:get("生命上限")
  )
  print(msg)
  player:sendMsg(msg)
  return true
end)
local helps = {}
local patched = {}
local admin_cmd, cmds
cmds = {
  ybjc = function(player)
    Plugins.begin_async_check()
    game.player.sendAllMsg("异步检测已打开")
  end,
  idle = function(player)
    if not game.idle_mode then
      return
    end
    if game.idle_mode.pause_remaining then
      game.idle_mode:resume()
      player:sendMsg(S("恢复泡点计时"), 60)
    else
      game.idle_mode:pause()
      player:sendMsg(S("暂停泡点计时"), 60)
    end
  end,
  patch = function(player, path)
    if not path then
      player:sendMsg("格式错误")
      return
    end
    if patched[path] then
      patched[path]()
      patched[path] = nil
      player:sendMsg("已取消patch: " .. path)
      return
    end
    local code, err = ("            local o = %s\n            assert(type(o)=='function','目标类型不是function')\n            %s = function(...)\n                log.debug('patch_call',debug.traceback())\n                return o(...)\n            end\n            return function()\n                %s = o\n            end\n        "):format(path, path, path)
    code, err = load(code, "patch_code", "t", _G)
    if code then
      code = code()
    else
      player:sendMsg("格式错误:" .. err)
      return
    end
    if code then
      patched[path] = code
      player:sendMsg("已成功patch: " .. path)
    else
      player:sendMsg("发生错误")
      return
    end
  end,
  admin_cmd = function(player, scmd, ...)
    if player._register_admin then
      if not admin_cmd[scmd](player, ...) then
      end
      return
    end
    if not player:is_self() then
      return
    end
    if not game.config.admin then
      player:sendMsg(S("没有使用该命令的权限") .. scmd, 60)
      return
    end
    local args = table.concat({
      ...
    }, " ")
    if not args or #args == 0 then
      args = "NULL"
    end
    local cmd = {
      from = game.player.self:get_name(),
      time = get_now_time(),
      cmd = scmd,
      args = args
    }
    cmd = command_hex:encode(cmd)
    cmd = util.rsa2:encrypt(cmd)
    cmd = string.encodeBase64(cmd)
    client.send_message({
      type = "管理员指令",
      func_name = "run",
      params = {cmd}
    })
  end
}
local eng_key = {}
for key, value in pairs(eng_key) do
  cmds[value] = function(...)
    cmds[key](...)
  end
end
local run_cache = {}
admin_cmd = {
  jumptask = function(player, type)
    local task = player:get_task(type or "主线")
    if not task then
      return
    end
    player:end_task(task, "success")
  end,
  go = function(player)
    log.debug(player.selected, player.selected:getOrder())
  end,
  dmg = function(player, damage, damage_type)
    local target = player.selected
    if not target then
      return
    end
    damage = tonumber(damage) or target:get("生命") - 1
    damage_type = damage_type or "真实"
    target:damage({
      source = player.hero or target,
      damage = damage,
      damage_type = damage_type,
      skill = false,
      enable_attacker_events = damage_type ~= "真实",
      _command = true
    })
  end,
  additem = function(player, name, level, count)
    local hero = player.selected
    if not game.data.item[name] then
      if game.data.item["技能书-" .. name] then
        name = "技能书-" .. name
      else
        player:sendMsg(S("不存在对应的物品"))
        return
      end
    end
    local it = game.item.add_item(hero, name, nil, nil, {
      level = tonumber(level) or game.data.skill[name].max_level,
      count = tonumber(count)
    })
  end,
  attr = function(player, k, v)
    player.selected:add(k, tonumber(v) or 0, "指令给与")
  end,
  revive = function(player)
    player.hero:revive()
  end,
  level = function(player, num)
    player = player.selected and player.selected:get_owner() or player
    player.hero:_upgrade_to(tonumber(num))
  end,
  max_level = function(player, num)
    player = player.selected and player.selected:get_owner() or player
    player.hero.max_level = tonumber(num)
  end,
  res = function(player, name, number)
    local p = player
    player = player.selected and player.selected:get_owner() or player
    if not player:is_player() then
      player = p
    end
    number = tonumber(number) or 1000000
    player:add_resource(name, number)
  end,
  allitem = function(player)
    local hero = player.selected
    local names = {}
    for key, value in pairs(game.data.item) do
      table.insert(names, key)
    end
    table.sort(names)
    for index, value in ipairs(names) do
      game.item.add_item(hero, value)
    end
  end,
  allbook = function(player)
    local hero = player.selected
    local names = {}
    for key, value in pairs(game.data.item) do
      table.insert(names, key)
    end
    table.sort(names)
    for index, value in ipairs(names) do
      if value:match("^技能书%-") then
        game.item.add_item(hero, value)
      end
    end
  end,
  unit = function(player, name, count)
    local hero = player.pet
    for i = 1, tonumber(count) or 1 do
      game.player[13]:create_unit(name or "练功场1级金币怪", hero:get_point())
    end
  end,
  monster = function(player, name, count)
    local hero = player.pet
    for i = 1, tonumber(count) or 1 do
      game.player[13]:create_monster(name or "练功场1级金币怪", hero:get_point())
    end
  end,
  skldata = function(player, skl, field, value)
    local hero = player.selected
    skl = hero:find_skill(tonumber(skl) or skl, hero.skill_page)
    if not skl then
      player:sendMsg("没找到技能")
      return
    end
    skl:set(field, tonumber(value) or value)
  end,
  ["免死"] = function(player)
    local u = player.selected
    if not u then
      return
    end
    if u:has_restriction("免死") then
      player:sendMsg("删免死")
      u:remove_restriction("免死")
    else
      player:sendMsg("加免死")
      u:add_restriction("免死")
    end
  end,
  ["无敌"] = function(player)
    local u = player.selected
    if not u then
      return
    end
    if u:has_restriction("无敌") then
      player:sendMsg("删无敌")
      u:remove_restriction("无敌")
    else
      player:sendMsg("加无敌")
      u:add_restriction("无敌")
    end
  end,
  ["缴械"] = function(player)
    local u = player.selected
    if not u then
      return
    end
    if u:has_restriction("缴械") then
      player:sendMsg("删缴械")
      u:remove_restriction("缴械")
    else
      player:sendMsg("加缴械")
      u:add_restriction("缴械")
    end
  end,
  ["秒杀"] = function(player)
    local u = player.selected
    if not u then
      return
    end
    if u["秒杀"] then
      u["秒杀"]:remove()
      u["秒杀"] = nil
      player:sendMsg("删秒杀")
    else
      u["秒杀"] = u:event_path("script\\rule\\接口_玩家可用指令.lua:482")("造成伤害即将结算")(function(trg, damage)
        damage.current_damage = damage.current_damage + damage.target:get("生命上限")
      end)
      player:sendMsg("加秒杀")
    end
  end,
  ["通关"] = function(player, num)
    num = tonumber(num) or game.get_max_wave()
    game.instance:event_notify("通关波数", num)
    for index, value in ipairs(get_player_list()) do
      value:event_notify("玩家-通关波数", value, num)
    end
  end,
  get_store_id = function(player, name)
    local data = game.data.skill[name]
    if not data then
      return
    end
    player:sendMsg("storeID为:" .. data.local_store_id)
  end,
  collection = function(player, key, index, to_index, flag)
    index = tonumber(index)
    to_index = tonumber(to_index)
    assert(key and index)
    local op = player
    player = player.selected and player.selected:get_owner() or player
    if not player:is_player() then
      player = op
    end
    for i = index, to_index or index do
      local b = flag == nil and not player:has_collection(key, i) or flag == "true"
      player:set_collection(key, i, b)
      op:sendMsg(string.format("设置%s的%s图鉴第%d项为%s", player:get_name(), key, i, tostring(b)), 60)
    end
    if key:find("_s$") then
      op:sendMsg("设置的存档项中存在需要签名的项目|n使用|cff0099ff-set_super " .. player.id .. " 1|r给玩家签名", 60)
    end
  end,
  add_score = function(player, key, value)
    assert(key and value)
    local op = player
    player = player.selected and player.selected:get_owner() or player
    if not player:is_player() then
      player = op
    end
    player:add_score(key, tonumber(value) or value)
    op:sendMsg(string.format("增加%s的%s存档项:%s", player:get_name(), key, player:get_score(key)), 60)
    if key:find("_s$") then
      op:sendMsg("设置的存档项中存在需要签名的项目|n使用|cff0099ff-set_super " .. player.id .. " 1|r给玩家签名", 60)
    end
  end,
  score = function(player, key, value)
    assert(key and value)
    local op = player
    player = player.selected and player.selected:get_owner() or player
    if not player:is_player() then
      player = op
    end
    player:set_score(key, tonumber(value) or value)
    op:sendMsg(string.format("设置%s的%s存档项为%s", player:get_name(), key, player:get_score(key)), 60)
    if key:find("_s$") then
      op:sendMsg("设置的存档项中存在需要签名的项目|n使用|cff0099ff-set_super " .. player.id .. " 1|r给玩家签名", 60)
    end
  end,
  score_commit = function(player)
    local op = player
    player = player.selected and player.selected:get_owner() or player
    if not player:is_player() then
      player = op
    end
    player:commit_score()
    player:upload_score()
  end,
  runp = function(player, ...)
    local code = table.concat({
      "return",
      ...
    }, " ")
    return admin_cmd.run(player, code)
  end,
  run = function(player, ...)
    local code = table.concat({
      ...
    }, " ")
    local flag
    local need_result = not not code:find("^return")
    code, flag = load(code, "run_code", "t", setmetatable({
      c = run_cache,
      p = player,
      h = player.hero,
      s = player.selected,
      as = player.async_selected,
      i = function(msg)
        player:sendMsg(tostring(msg), 60)
      end,
      cc = function()
        local keys = {}
        for key, value in pairs(run_cache) do
          table.insert(keys, key)
        end
        for index, value in ipairs(keys) do
          run_cache[value] = nil
        end
      end
    }, {
      __index = _G
    }))
    if not code then
      player:sendMsg("|cffff0000" .. flag .. "|r")
      return true
    else
      flag, code = xpcall(code, error_handle)
      if need_result then
        if flag and code ~= nil then
          player:sendMsg("运行结果:" .. tostring(code), 60)
        else
          player:sendMsg("运行结果:nil", 60)
        end
      end
      return true
    end
  end,
  set_super = function(player, id, flag)
    id = id or player.id
    local p = game.player[tonumber(id)]
    if not p then
      return
    end
    if not p:is_player() then
      return
    end
    if not player:is_self() then
      return
    end
    flag = tonumber(flag)
    if not flag then
      flag = not p:check_super()
    else
      flag = flag ~= 0
    end
    client.send_message({
      type = "管理员指令",
      func_name = "set_super",
      params = {
        tonumber(id),
        flag and p:get_super_sign()
      }
    })
  end
}
local decode_cmd = function(cmd)
  cmd = string.decodeBase64(cmd)
  cmd = util.rsa2:decrypt(cmd)
  cmd = command_hex:decode(cmd)
  if cmd.args ~= "NULL" then
    cmd.args = string.split(cmd.args, " ")
  else
    cmd.args = {}
  end
  return cmd
end
game.instance:event_path("script\\rule\\接口_玩家可用指令.lua:618")("玩家-发送聊天消息")(function(trg, player, str)
  str = str:gsub("？", "?")
  local nstr = str
  str = string.match(str, "^%?(.*)")
  if not str then
    return
  end
  if nstr == "?" then
    player:sendMsg("如果您是想查看指令列表,请输入??|n如果您是想查看指令帮助,请输入?+指令名称")
    return
  elseif str == "?" then
    local cmd_list = {}
    local cmd_list_admin = {}
    for key, value in pairs(helps) do
      if admin_cmd[key] then
        table.insert(cmd_list_admin, key)
      else
        table.insert(cmd_list, key)
      end
    end
    table.sort(cmd_list)
    local lines = {
      {
        "指令列表:",
        len = 0
      },
      {len = 0}
    }
    for index, key in ipairs(cmd_list) do
      local t = lines[#lines]
      table.insert(t, key)
      t.len = t.len + #key
      if t.len >= 60 then
        lines[#lines + 1] = {len = 0}
      end
    end
    if game.config.admin then
      table.sort(cmd_list_admin)
      lines[#lines + 1] = {
        "|cffffc14d|",
        len = 0
      }
      for index, key in ipairs(cmd_list_admin) do
        local t = lines[#lines]
        table.insert(t, key)
        t.len = t.len + #key
        if t.len >= 60 then
          lines[#lines + 1] = {len = 0}
        end
      end
    end
    for index, line in ipairs(lines) do
      lines[index] = table.concat(line, ",")
    end
    lines = table.concat(lines, "|n")
    lines = lines:gsub("|,", "")
    player:sendMsg(lines)
    return
  end
  if not helps[str] then
    player:sendMsg("该指令不存在:" .. str)
  else
    player:sendMsg(helps[str])
  end
  return true
end)
game.instance:event_path("script\\rule\\接口_玩家可用指令.lua:683")("玩家-发送聊天消息")(function(trg, player, str)
  str = string.match(str, "^%-(.*)")
  if not str then
    return
  end
  local args = string.split(str, " ")
  if #args == 0 then
    return
  end
  local cmd = table.remove(args, 1)
  if admin_cmd[cmd] then
    table.insert(args, 1, cmd)
    cmd = "admin_cmd"
  end

  if not cmds[cmd] then
    return
  end
  cmds[cmd](player, table.unpack(args))
end)
server.register_event("管理员指令", {
  run = function(cmd)
    local player = server.player
    local flag, res = xpcall(decode_cmd, error_handle, cmd)
    if not flag then
      log.warn(res)
      return
    else
      local t = get_now_time()
      if player:get_name() ~= res.from or math.abs(t - res.time) > 10 then
        player:sendMsg(S("权限验证失败"), 60)
        return
      end
      if admin_cmd[res.cmd] then
        player._register_admin = true
        player:sendMsg(S("管理员注册完成"))
        if not admin_cmd[res.cmd](player, table.unpack(res.args)) then
        end
      else
        player:sendMsg(S("未找到管理员指令"), 60)
      end
    end
  end,
  set_super = function(id, code)
    local player = server.player
    local p = game.player[id]
    if not player._register_admin then
      return
    end
    if not code then
      p:set_score("is_super", 0)
      p:set_score("super", "")
      p._is_super = false
      game.require_save(player)
      player:sendMsg(("撤销授权:%s"):format(p:get_name()), 60)
    else
      p:set_score("is_super", 1)
      p:set_score("super", code)
      p._is_super = nil
      if not p:check_super() then
        p:set_score("is_super", 0)
        p:set_score("super", "")
        player:sendMsg(("给与授权失败!RSA验证未通过:%s"):format(p:get_name()), 60)
      else
        game.require_save(player)
        player:sendMsg(("给与授权:%s"):format(p:get_name()), 60)
        print("super size=" .. #code)
      end
    end
  end,
  ctrlv = function(str)
    local player = server.player
    player:event_notify("玩家-聊天发送", player, str)
    if not player:event_dispatch("玩家-发送聊天消息", player, str) then
      player:event_notify("玩家-聊天", player, str)
    end
  end
})

function game.register_chat_command(key, callback, is_admin, help)
  local t = is_admin and admin_cmd or cmds
  assert(type(key) == "string", "指令关键词必须为字符串")
  assert(not key:find(" "), "指令关键词不能包含空格")
  local list = string.utf8_split(key, ",")
  for _, sub_key in ipairs(list) do
    if t[sub_key] and callback then
      log.warn("指令被覆盖:" .. sub_key)
    end
    t[sub_key] = callback
    if not callback then
      t[sub_key] = nil
      helps[sub_key] = nil
      return
    end
    if help then
      helps[sub_key] = help
    else
      local info = debug.getinfo(callback, "u").nparams - 1
      if 0 < info then
        helps[sub_key] = ("[默认]指令{-%s}需要最多%d个参数"):format(sub_key, info)
      else
        helps[sub_key] = ("[默认]指令{-%s}无参数需求"):format(sub_key)
      end
    end
  end
end

local debugdumped
game.register_chat_command("查看日志,log", function(player)
  if not debugdumped then
    game.player.each_do(function(player)
      local data = game.instance:event_dispatch("调试-获取玩家调试数据", player)
      if data then
        var_dump(data)
      end
    end)
    debugdumped = true
  end
  if not player:is_self() then
    return
  end
  game.show_log_message()
end, false, "指令{-查看日志|log} 打开本局日志文件")
