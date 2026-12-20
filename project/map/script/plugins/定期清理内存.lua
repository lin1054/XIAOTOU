local jass = require("jass.common")
local dbg = require("jass.debug")
local collectgarbage = collectgarbage
local unit = game.unit
local mover = game.mover_class
local effect = game.effect_class
local item = game.item
local math = math
local table = table
local mri = require("util.MemoryReferenceInfo")
local DebugInfoMap = {}
local type_list = {
  {"+dlb", "button\t"},
  {"+dlg", "dialog\t"},
  {
    "+w3d",
    "可破坏物"
  },
  {"+EIP", "effect\t"},
  {"+EIm", "effect\t"},
  {"+rev", "event\t"},
  {"alvt", "event\t"},
  {"bevt", "event\t"},
  {"devt", "event\t"},
  {"gevt", "event\t"},
  {"gfvt", "event\t"},
  {"pcvt", "event\t"},
  {"pevt", "event\t"},
  {"psvt", "event\t"},
  {"tmet", "event\t"},
  {"tmvt", "event\t"},
  {
    "uevt",
    "单位事件"
  },
  {"+flt", "filter\t"},
  {
    "+fgm",
    "迷雾修正"
  },
  {"+frc", "force\t"},
  {"+grp", "group\t"},
  {"ghth", "哈希表\t"},
  {"item", "item\t"},
  {"+loc", "坐标\t"},
  {"+mdb", "多面板\t"},
  {"+ply", "player\t"},
  {"+rct", "rect\t"},
  {"+agr", "region\t"},
  {"+snd", "sound\t"},
  {"+tmr", "timer\t"},
  {"+tid", "倒计时\t"},
  {"+trg", "trg\t"},
  {
    "+tac",
    "触发动作"
  },
  {
    "tcnd",
    "触发条件"
  },
  {"+w3u", "unit\t"}
}
local type_map = {}
for i, v in ipairs(type_list) do
  type_map[v[1]] = v[2]
end
local last_data = {}
game.instance:event_path("script\\plugins\\定期清理内存.lua:59")("游戏-通关波数")(function(trg, num)
  if num % 7 == 0 then
    japi.ReleaseAllModel()
  end
end)

function get_jass_handle_list()
  local count = dbg.handlemax()
  local types = {}
  for i = 1, count do
    local handle = 1048576 + i
    local info = dbg.handledef(handle)
    if info and info.type then
      local str = type_map[info.type] or "未知\t"
      local num = types[str] or 0
      num = num + 1
      types[str] = num
    end
  end
  local list = {}
  for k, v in util.sortPairs(types) do
    list[#list + 1] = string.format("%s=%d#%d", k, v, v - (last_data[k] or 0))
  end
  return list
end

function display_jass_object(f)
  local count = dbg.handlemax()
  local types = {}
  local all_count = 0
  local unit_pos_map = {}
  local effect_pos_map = {}
  for i = 1, count do
    local handle = 1048576 + i
    local info = dbg.handledef(handle)
    if info and info.type then
      local str = type_map[info.type] or "未知\t"
      local num = types[str] or 0
      num = num + 1
      all_count = all_count + 1
      types[str] = num
      local handle_info = DebugInfoMap[handle]
      if handle_info then
        if str == "unit" then
          local count = unit_pos_map[handle_info] or 0
          unit_pos_map[handle_info] = count + 1
        elseif str == "effect" then
          local count = effect_pos_map[handle_info] or 0
          effect_pos_map[handle_info] = count + 1
        end
      end
    end
  end
  log.debug("--------------start------------")
  for k, v in util.sortPairs(types) do
    log.debug("类型", k, "数量", v, "变动", v - (last_data[k] or 0))
    last_data[k] = v
  end
  log.debug("统计数量", all_count, "底层获取数量", dbg.handlecount())
  if f or game.player.self._debug then
    for info, count in pairs(unit_pos_map) do
      log.debug("单位数量以及出生信息", count .. "个", info)
      log.debug("=======")
    end
    for info, count in pairs(effect_pos_map) do
      log.debug("特效数量以及出生信息", count .. "个", info)
      log.debug("=======")
    end
  end
  log.debug("--------------end------------")
  log.debug("")
end

local rawpairs = function(t)
  return next, t, nil
end
local Real = {}
for name, func in pairs(jass) do
  Real[name] = func
end
local hookFunc = function(name, callback)
  rawset(jass, name, callback)
end
local unhookFunc = function(name)
  rawset(jass, name, Real[name])
end
local unit_cache = {}
local warn_count_unit_1s = 50
local effect_cache = {}
local warn_count_effect_1s = 1000
local silent_time = 5000
local lt = -silent_time
local hookCreate2 = function()
  local name = "CreateUnit"
  hookFunc(name, function(...)
    local retval = Real[name](...)
    if retval and 0 < retval then
      local t = game.clock()
      if #unit_cache > warn_count_unit_1s then
        local time = table.remove(unit_cache, warn_count_unit_1s + 1)
        if t - time < 1000 and t - lt > silent_time then
          lt = t
          log.warn("error:1秒内生成的unit过多")
          display_jass_object(true)
        end
      end
      table.insert(unit_cache, 1, t)
      DebugInfoMap[retval] = debug.traceback(1)
    end
    return retval
  end)
  local name = "AddSpecialEffectTarget"
  hookFunc(name, function(...)
    local retval = Real[name](...)
    if retval and 0 < retval then
      local t = game.clock()
      if #effect_cache > warn_count_effect_1s then
        local time = table.remove(effect_cache, warn_count_effect_1s + 1)
        if t - time < 1000 and t - lt > silent_time then
          lt = t
          log.warn("error:1秒内生成的effect过多")
          display_jass_object(true)
        end
      end
      table.insert(effect_cache, 1, t)
      DebugInfoMap[retval] = debug.traceback(1)
    end
    return retval
  end)
  local name = "AddSpecialEffect"
  hookFunc(name, function(...)
    local retval = Real[name](...)
    if retval and 0 < retval then
      local t = game.clock()
      if #effect_cache > warn_count_effect_1s then
        local time = table.remove(effect_cache, warn_count_effect_1s + 1)
        if t - time < 1000 and t - lt > silent_time then
          lt = t
          log.warn("error:1秒内生成的effect过多")
          display_jass_object(true)
        end
      end
      table.insert(effect_cache, 1, t)
      DebugInfoMap[retval] = debug.traceback(1)
    end
    return retval
  end)
end
local hookCreate = function(name)
  hookFunc(name, function(...)
    local retval = Real[name](...)
    if retval and 0 < retval then
      DebugInfoMap[retval] = debug.traceback(1)
    end
    return retval
  end)
end
local hookDestroy = function(name)
  hookFunc(name, function(handle)
    if handle and 0 < handle then
      DebugInfoMap[handle] = nil
    end
    return Real[name](handle)
  end)
end
local enableDebug = function(bool)
  if bool then
    hookCreate("CreateUnit")
    hookCreate("AddSpecialEffect")
    hookCreate("AddSpecialEffectTarget")
    hookDestroy("RemoveUnit")
    hookDestroy("DestroyEffect")
  else
    unhookFunc("CreateUnit")
    unhookFunc("AddSpecialEffect")
    unhookFunc("AddSpecialEffectTarget")
    unhookFunc("RemoveUnit")
    unhookFunc("DestroyEffect")
  end
end
game.instance:event_path("script\\plugins\\定期清理内存.lua:275")("玩家-聊天")(function(trg, player, str)
  if str == "-debug_timer" then
    game.enable_debug_timer = true
    log.debug("开启计时器debug")
  end
  if str == "-ttt" then
    local storm = require("jass.storm")
    local seach_api = function(str)
      if str == nil then
        return
      end
      local type_map = {
        integer = "I",
        real = "R",
        string = "S",
        boolean = "B",
        code = "C"
      }
      str:gsub("native%s+([%w_]+)%s+takes%s+(.-)%s+returns%s+([%w_]+)%s-\n", function(name, params, rettype)
        local param_type = {"("}
        params:gsub("(%w+)%s+(%w+)", function(type, name)
          if type_map[type] ~= nil then
            table.insert(param_type, type_map[type])
          else
            table.insert(param_type, "H" .. type .. ";")
          end
        end)
        table.insert(param_type, ")")
        if rettype == "nothing" then
          table.insert(param_type, "V")
        elseif type_map[rettype] ~= nil then
          table.insert(param_type, type_map[rettype])
        else
          table.insert(param_type, "H" .. rettype .. ";")
          local func = jass[name]
          rawset(jass, name, function(...)
            local handle = func(...)
            log.debug(name, handle, ...)
            return handle
          end)
        end
      end)
    end
    local script = storm.load("scripts\\common.j")
    seach_api(script)
  end
  if str == "-debug_mem" then
    player._debug = player._debug ~= true
    enableDebug(player._debug)
    return
  end
end)
local rawpairs = function(t)
  return next, t, nil
end

function unit:__gc()
  if self.removed then
    return
  end
  log.debug(("[单位]失去引用但是没有被移除:[%s]"):format(self:get_name()))
  if game._performance_data then
    game.end_performance_test()
  end
end

function mover:__gc()
  if self.removed then
    return
  end
  log.debug(("[运动]失去引用但是没有被移除:[%s][%s]"):format(self.source:get_name(), self.skill and self.skill.name))
end

function effect:__gc()
  if self.removed then
    return
  end
  log.debug(("[特效]失去引用但是没有被移除:[%s][%s]"):format(tostring(self.name), self.model))
end
game.instance:event_path("script\\plugins\\定期清理内存.lua:380")("游戏结束")(function()
  collectgarbage()
  if not base.release then
    log.debug("==========================")
    log.debug("统计已经被移除但是依然被引用的单位")
    for self in pairs(unit.removed_units) do
      log.debug(("++++单位[%s][%s][%d]"):format(self:get_name(), self.id, self.uuid))
      log.debug("所有者:" .. self:get_owner():get_name())
      if self.model then
        log.debug("模型:" .. self.model)
      end
    end
    log.debug("==========================")
    log.debug("统计已经被移除但是依然被引用的运动器")
    local callback_list = {
      "on_move",
      "on_hit",
      "on_remove",
      "on_block",
      "on_finish"
    }
    for self in pairs(mover.removed_mover) do
      log.debug(("++++运动器 name[%s] id[%s] model[%s]"):format(self.mover:get_name(), self.id, self.model))
      for i = 1, #callback_list do
        local name = callback_list[i]
        local f = self[name]
        if f then
          local info = debug.getinfo(f, "S")
          log.debug(("[%s] - %s : %d"):format(name, info.source, info.linedefined))
        end
      end
    end
  end
  unit.__gc = nil
  mover.__gc = nil
  effect.__gc = nil
end)
local g = {}
local need_prt, timer
local show_id = false
game.wait_path("script\\plugins\\定期清理内存.lua:429")(0, function()
  game.register_chat_command("memcheck", function(player, id)
    id = tonumber(id) or 1
    if player:is_self() then
      if g[id] then
        player:sendMsg("已输出")
        local u = g[id]
        u = game.unit.from_uuid(u)
        if not u then
          player:sendMsg("单位已被正常移除")
        end
        mri.m_cMethods.DumpMemorySnapshotSingleObject("./", "SingleObjRef-Object", -1, u:get_show_name(), u)
        if not japi.GetWar3Path or not Shell then
          return
        end
        Shell("explorer ,\"" .. japi.GetWar3Path() .. "\"")
      else
        player:sendMsg("未找到ID")
      end
    end
  end, true, "指令{-memcheck 引用ID}|n查看单位的引用数据,需要先用domem确定ID")
  game.register_chat_command("domem", function(player)
    show_id = true
    timer:on_timer()
    show_id = false
  end, false, "指令{-domem}|n立刻进行一次内存统计,需要查看单位ID的话使用memprt")
end)
local last_data_lua_memory = collectgarbage("count")
local last_data_war3_memory = japi.GetUsedMemory()
return function()
  timer = game.loop_path("script\\plugins\\定期清理内存.lua:459")(30000, function()
    -- 自动报告只读取当前内存，避免每30秒强制完整GC造成停顿。
    -- 手动-domem仍先完整回收，便于检查真正存活的引用。
    if show_id then collectgarbage("collect") end
    local lua_memory = collectgarbage("count")
    local war3_memory = japi.GetUsedMemory()
    log.debug("------------Lua定期报告-----------")
    log.debug(("时间: %.f"):format(game.clock() / 1000))
    if game.damage_registration_stats then
      local active,stale,rebuilds=game.damage_registration_stats()
      log.debug(('伤害事件注册 active=%d stale=%d rebuilds=%d'):format(active,stale,rebuilds))
    end
    log.debug(("内存[%.3fk] (%s)"):format(lua_memory, tostring(lua_memory - last_data_lua_memory)))
    last_data_lua_memory = lua_memory
    log.debug(("war3内存[%dMB] (%s)"):format(war3_memory, tostring(war3_memory - last_data_war3_memory)))
    last_data_war3_memory = war3_memory
    log.debug(("jass句柄数[%d],历史最大句柄[%d]"):format(dbg.handlecount(), dbg.handlemax()))
    log.debug(("计时器 正常[%d]"):format(game.timer_size()))
    log.debug(("ui计时器 正常[%d]"):format(ui.timer_size()))
    local trg_data = {}
    local trg_total = 0
    for trigger in pairs(game.all_triggers) do
      if Debug then
        local src = trigger._src .. ":" .. trigger._line
        trg_data[src] = (trg_data[src] or 0) + 1
      end
      trg_total = trg_total + 1
    end
    if Debug then
      local trg_data2 = {}
      for key, value in pairs(trg_data) do
        table.insert(trg_data2, {key, value})
      end
      trg_data = nil
      table.sort(trg_data2, function(a, b)
        return a[2] > b[2]
      end)
      for i = 1, 3 do
        if trg_data2[i] then
          log.debug(("触发器统计:[数量%d][src:%s]"):format(trg_data2[i][2], trg_data2[i][1]))
        end
      end
    end
    log.debug(("触发器 正常[%d]"):format(trg_total))
    local unit_normal_count = 0
    local creature_normal_count = 0
    local unit_dead_count = 0
    local creature_dead_count = 0
    local unit_removed_count = 0
    local creature_removed_count = 0
    for _, u in ipairs(unit.all_units_list) do
      if u:is_alive() then
        if u:get_class() then
          unit_normal_count = unit_normal_count + 1
        else
          creature_normal_count = creature_normal_count + 1
        end
      elseif u:get_class() then
        unit_dead_count = unit_dead_count + 1
      else
        creature_dead_count = creature_dead_count + 1
      end
    end
    g = {}
    for u in pairs(unit.removed_units) do
      if u:get_class() then
        unit_removed_count = unit_removed_count + 1
      else
        table.insert(g, u.uuid)
        creature_removed_count = creature_removed_count + 1
      end
    end
    local item_all_count, item_removed_count, item_owner_count, item_using_count = 0, 0, 0, 0
    for i in pairs(item.all_items) do
      item_all_count = item_all_count + 1
    end
    for i in pairs(item.removed_items) do
      item_removed_count = item_removed_count + 1
    end
    for i in pairs(item.owner_items) do
      item_owner_count = item_owner_count + 1
    end
    for i in pairs(item.using_items) do
      item_using_count = item_using_count + 1
    end
    log.debug(("单位 正常[%d],死亡[%d],等待释放[%d]"):format(creature_normal_count, creature_dead_count, creature_removed_count))
    log.debug(("马甲 正常[%d],死亡[%d],等待释放[%d]"):format(unit_normal_count, unit_dead_count, unit_removed_count))
    local total_create, totol_destroy, showing, total_looped, idie_count = game.get_effect_pool_data()
    log.debug(("*特效池 创建[%d],销毁[%d],显示[%d],待机[%d],循环次数[%d]"):format(total_create, totol_destroy, showing, idie_count, total_looped))
    log.debug(("物品 正常[%d],持有[%d],装备中[%d],等待释放[%d]"):format(item_all_count, item_owner_count, item_using_count, item_removed_count))
    local count1 = #mover.mover_group
    local count2 = 0
    for _ in pairs(mover.removed_mover) do
      count2 = count2 + 1
    end
    log.debug(("运动器 正常[%d],等待释放[%d]"):format(count1, count2))
    if 300 < creature_removed_count then
      game.player.sendAllMsg("等待移除的单位数量:" .. creature_removed_count .. "。可能出现内存泄漏或逻辑错误，请提供日志")
      game.player.sendAllMsg("等待移除的单位数量:" .. creature_removed_count .. "。可能出现内存泄漏或逻辑错误，请提供日志")
      game.player.sendAllMsg("等待移除的单位数量:" .. creature_removed_count .. "。可能出现内存泄漏或逻辑错误，请提供日志")
      if Debug or game.config.admin then
        game.player.sendAllMsg("查询泄露单位-domem")
      end
    end
    if show_id then
      table.sort(g)
      local t = game.clock()
      for index, u in ipairs(g) do
        u = game.unit.from_uuid(u)
        if u then


          print(string.format("ID:%d单位:%s|%d,创建时间%d,移除时间%d,已泄露时间%d", index, u:get_name(), u.uuid, u._init_time, u._removed_time, t - u._removed_time))
          if index == 1 then
            game.player.sendAllMsg(string.format("自动输出第一个:ID:%d单位:%s|%d,创建时间%d,移除时间%d,已泄露时间%d", index, u:get_name(), u.uuid, u._init_time, u._removed_time, t - u._removed_time))
            mri.m_cMethods.DumpMemorySnapshotSingleObject("./", "SingleObjRef-Object", -1, u:get_show_name(), u)
            if japi.GetWar3Path and Shell then
              --Shell("explorer ,\"" .. japi.GetWar3Path() .. "\"")
            end
          end
        end
      end
    end
    log.debug("-----------------------------------------------------------")
    display_jass_object()
    game.instance:event_notify("游戏-内存GC")
  end)
  return true
end
