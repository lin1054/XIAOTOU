
local jlog = require("jass.log")
local jass = require("jass.common")
local fname = "_玩家" .. tostring(jass.GetPlayerId(jass.GetLocalPlayer()) + 1) .. ".log"
jlog.path = util.mapPath("日志\\" .. string.split(jlog.path, "\\")[2]):gsub("%.log", fname)
local clock

local function getClock()
  if not clock then
    if game and game.clock then
      clock = game.clock
      return getClock()
    else
      return -1
    end
  else
    return clock()
  end
end

local max_error = 20
local cur_error = 0
log = setmetatable({
  level = 1,
  trace = function(...)
    local s = ("%d] %s"):format(getClock(), table.concat({
      ...
    }, "\t"))
    if log.level <= 1 then
      print("[Trace " .. s)
    end
    if s:find("\n") then
      local s = string.split(s, "\n")
      for _, value in ipairs(s) do
        jlog.trace(value)
      end
    else
      jlog.trace(s)
    end
  end,
  debug = function(...)
    local s = ("%d] %s"):format(getClock(), table.concat({
      ...
    }, "\t"))
    if log.level <= 2 then
      print("[Debug " .. s)
    end
    if s:find("\n") then
      local s = string.split(s, "\n")
      for _, value in ipairs(s) do
        jlog.debug(value)
      end
    else
      jlog.debug(s)
    end
  end,
  info = function(...)
    local s = ("%d] %s"):format(getClock(), table.concat({
      ...
    }, "\t"))
    if log.level <= 3 then
      print("[Info " .. s)
    end
    if s:find("\n") then
      local s = string.split(s, "\n")
      for _, value in ipairs(s) do
        jlog.info(value)
      end
    else
      jlog.info(s)
    end
  end,
  warn = function(...)
    local s = ("%d] %s"):format(getClock(), table.concat({
      ...
    }, "\t"))
    if log.level <= 4 then
      print("[Warn " .. s)
    end
    if s:find("\n") then
      local s = string.split(s, "\n")
      for _, value in ipairs(s) do
        jlog.warn(value)
      end
    else
      jlog.warn(s)
    end
    if game.show_ui_log and game.player and game.player.sendAllMsg and not game.hotfix_loading then
      game.player.sendAllMsg("", "|cff42ffe0(点击复制)|cffff9100[Warn" .. s, 30, function()
        japi.set_copy_str(s)
        game.player.self:show_simple_message("已复制到剪贴板")
      end)
    end
    log.hasinitlog = true
  end,
  error = function(...)
    game.player.self:sendMsg("|CffFF0000游戏发生底层错误，请将日志发给作者，此消息大多不会影响游戏正常运行，请协助管理员解决此问题|r")
    local s = ("%d] %s\r\n%s"):format(getClock(), table.concat({
      ...
    }, "\t"), debug.traceback())
    if log.level <= 5 then
      print("[Error " .. s)
    end
    cur_error = cur_error + 1
    if cur_error > max_error then
      return
    end
    -- 底层error会添加调用栈。整条提交，避免每个堆栈行再生成一份堆栈。
    jlog.error(s)
    if game.show_ui_log and game.player and game.player.sendAllMsg and not game.hotfix_loading then
      game.player.sendAllMsg("", "|cff42ffe0(点击复制)|cffff0000[Error" .. s, 30, function()
        japi.set_copy_str(s)
        game.player.self:show_simple_message("已复制到剪贴板")
      end)
    end
    log.hasinitlog = true
    if not game["已选难度"] then
      if not game._init_error then
        game._init_error = {s}
      elseif #game._init_error < 3 then
        game._init_error[#game._init_error + 1] = s
      end
    end
  end,
  fatal = function(...)
    local s = ("%d] %s\r\n%s"):format(getClock(), table.concat({
      ...
    }, "\t"), debug.traceback())
    if log.level <= 6 then
      print("[Fatal " .. s)
    end
    cur_error = cur_error + 1
    if cur_error > max_error then
      return
    end
    if s:find("\n") then
      local s = string.split(s, "\n")
      for _, value in ipairs(s) do
        jlog.fatal(value)
      end
    else
      jlog.fatal(s)
    end
    if game.show_ui_log and game.player and game.player.sendAllMsg and not game.hotfix_loading then
      game.player.sendAllMsg("|cff000000[Fatal" .. s)
    end
    log.hasinitlog = true
    error(s)
  end
}, {
  __call = function(self, ...)
    log.debug(...)
  end
})
log.level = 2
log.trace("日志系统装载完毕")
log.debug("日志系统装载完毕")
log.info("日志系统装载完毕")

function game.show_log_message()
  if not japi.GetWar3Path or not Shell then
    return
  end
  local s = japi.GetWar3Path() .. "\\" .. jlog.path
  game.player.self:sendMsg(S("系统信息图标"), "|cff66acee[点击此处打开本局日志文件]|r", 120, function()
    Shell("explorer /select,\"" .. Plugins.unicode.u2a(s) .. "\"")
  end)
end

function game.open_log_dir()
  if not japi.GetWar3Path or not Shell then
    return
  end
  local s = japi.GetWar3Path() .. "\\" .. jlog.path
  Shell("explorer /select,\"" .. Plugins.unicode.u2a(s) .. "\"")
end
