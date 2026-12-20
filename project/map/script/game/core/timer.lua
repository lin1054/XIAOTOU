
local setmetatable = setmetatable
local ipairs = ipairs
local pairs = pairs
local table_insert = table.insert
local math_max = math.max
local math_floor = math.floor
--当前帧数
--记录最大帧数
--当前处理的计时器队列的索引
--存储空闲的计时器队列
--记录每帧的计时器队列
local cur_frame = 0
local max_frame = 0
local cur_index = 0
local free_queue = {}
local timer = {}
--最大时间阈值 监控性能
local max_time = 0.016
local cpu_clock = os.clock

-- Detailed profiling owns native timing objects only while explicitly enabled.
-- The ordinary slow-callback watchdog uses Lua's process clock without handles.
local function elapsed(clock, precise)
  if precise then
    local seconds = japi.timer_end(clock)
    japi.timer_destroy(clock)
    return seconds
  end
  return cpu_clock() - clock
end
game.all_timers = setmetatable({}, {__mode = "kv"})
--分配一个新的计时器队列，如果有空闲队列则重用
local alloc_queue = function()
  local n = #free_queue
  if 0 < n then
    local r = free_queue[n]
    free_queue[n] = nil
    return r
  else
    return {}
  end
end
--计时器超时
local m_timeout = function(self, timeout)
  local ti = cur_frame + timeout
  local q = timer[ti]
  if q == nil then
    q = alloc_queue()
    timer[ti] = q
  end
  self.timeout_frame = ti
  q[#q + 1] = self
end


local cur_warn_count = 0
local max_warn_count = 50
--处理计时器触发时的逻辑
local m_wakeup = function(self)
  --是否删除
  if self.removed then
    return
  end
  self.interval = max_frame - self.last_wakeup
  self.last_wakeup = max_frame
  --将当前计时器调试信息添加到队列中 方便定位错误
  game.call_stack[#game.call_stack + 1] = self._extra_info or self._src .. ":" .. self._line
  local error_h = function(msg)
    msg = msg or ""
    msg = "计时器报错:" .. msg .. "\n附加信息:" .. tostring(self._extra_info) .. "\n注册信息:" .. self._src .. ":" .. self._line
    error_handle(msg, true)
  end
  game._total_event_count = game._total_event_count + 1
  local precise = not not game._performance_data
  local clock = precise and japi.timer_start() or cpu_clock()
  xpcall(self.on_timer, error_h, self)
  table.remove(game.call_stack)
  local t = elapsed(clock, precise)
  local s = self._extra_info or self._src .. ":" .. self._line
  --查验相关性能数据
  if game._performance_data then
    local data = game._performance_data[s]
    if not data then
      game._performance_data[s] = {
        sum = t,
        count = 1,
        max = t,
        min = t,
        type = "timer"
      }
      data = game._performance_data[s]
    else
      data.count = data.count + 1
      data.sum = data.sum + t
      if t > data.max then
        data.max = t
      elseif t < data.min then
        data.min = t
      end
    end
  end
  if cur_warn_count < max_warn_count and t > max_time and game.GetFps() <= game.config["低帧率阈值"] then
    log.debug("计时器耗时过长" .. t, game.GetFps(), s)
    cur_warn_count = cur_warn_count + 1
  end
  if self.removed or self.pause_remaining then
    return
  end
  if self.timeout then
    m_timeout(self, self.timeout)
    self.looped = (self.looped or 0) + 1
  else
    self.removed = true
    game.all_timers[self] = nil
  end
end

--处理所有计时器回调
local on_tick = function()
  local q = timer[cur_frame]
  if q == nil then
    cur_index = 0
    return
  end
  for i = cur_index + 1, #q do
    local callback = q[i]
    cur_index = i
    q[i] = nil
    if callback then
      m_wakeup(callback)
    end
  end
  cur_index = 0
  timer[cur_frame] = nil
  free_queue[#free_queue + 1] = q
end

--返回当前时间
function game.clock()
  return cur_frame
end

--返回当前所有计时器数量
function game.timer_size()
  local n = 0
  for _, ts in pairs(timer) do
    n = n + #ts
  end
  return n
end


--调试 打印当前所有计时器堆栈信息
function game.debug_print_timer()
  if game.enable_debug_timer ~= true then
    return
  end
  local map = {}
  for _, ts in pairs(timer) do
    for index, t in ipairs(ts) do
      if t.traceback then
        map[t.traceback] = (map[t.traceback] or 0) + 1
      end
    end
  end
  for info, count in pairs(map) do
    print("计时器数量", count, info)
  end
end

--初始化计时器 保存调用源信息和堆栈信息
function game.init_timer(timer)
  local info = debug.getinfo(3, "Sl")
  if info then
    timer._src = info.short_src
    timer._line = info.currentline
  end
  game.all_timers[timer] = true
  timer.create_frame = cur_frame
  if game.enable_debug_timer then
    timer.traceback = debug.traceback(1)
  end
end

--启动一个全局计时器
local jass = require("jass.common")
local jtimer = jass.CreateTimer()
require("jass.debug").handle_ref(jtimer)
jass.TimerStart(jtimer, 0.01, true, function()
  local delta = 10
  if cur_index ~= 0 then
    cur_frame = cur_frame - 1
  end
  max_frame = max_frame + delta
      --定期更新所有计时器
  while cur_frame < max_frame do
    cur_frame = cur_frame + 1
    on_tick()
  end
  --确保在窗口最小化时也能正常运行 或者在特定时间执行特定操作 如相关UI的窗口刷新效果
  pcall(function()
    local c = os.clock()
    local delta = c - (ui.last_on_update_clock or 0)
    if isWindowIconic and isWindowIconic() and _G.WindowEventCallBack2 then
      if not ui then
        return
      end
      if 0.166 < delta then
        _G.WindowEventCallBack2(10)
      end
    end
  end)
end)
local mt = {}
local api = {}
mt.__index = api
mt.type = "timer"
--移除计时器 并调用on_remove回调
function api:remove()
  if self.removed then
    return
  end
  self.removed = true
  local ti = self.timeout_frame
  local q = timer[ti]
  if q then
    for i = #q, 1, -1 do
      if q[i] == self then
        q[i] = false
        break
      end
    end
  end
  if self.on_remove then
    self:on_remove()
  end
  game.all_timers[self] = nil
end
--更新计时器剩余时间
function api:set_remaining(new_timeout)
  new_timeout = math_max(math_floor(new_timeout) or 1, 1)
  if self.removed then
    return
  end
  if self.pause_remaining then
    self.pause_remaining = new_timeout
    return
  end
  local ti = self.timeout_frame
  local q = timer[ti]
  if q then
    for i = #q, 1, -1 do
      if q[i] == self then
        q[i] = false
        break
      end
    end
  end
  self.timeout = new_timeout
  m_timeout(self, self.timeout)
end
--获取计时器剩余时间
function api:get_remaining()
  if self.removed then
    return 0
  end
  if self.pause_remaining then
    return self.pause_remaining
  end
  if self.timeout_frame == cur_frame then
    return self.timeout or 0
  end
  return self.timeout_frame - cur_frame
end
--判断计时器是否被暂停
function api:is_pause()
  return not not self.pause_remaining
end
--暂停计时器 并将剩余时间保存至pause_remaining
function api:pause()
  if self.pause_remaining then
    return
  end
  self.pause_remaining = self:get_remaining()
  local ti = self.timeout_frame
  local q = timer[ti]
  if q then
    for i = #q, 1, -1 do
      if q[i] == self then
        q[i] = false
        return
      end
    end
  end
end
--恢复被暂停的计时器
function api:resume()
  if self.pause_remaining then
    m_timeout(self, self.pause_remaining)
    self.pause_remaining = nil
  end
end

--创建单次等待计时器
--时间
--回调函数
--额外信息
function game.wait(timeout, on_timer, extra_info)
  if timeout == nil or on_timer == nil then
    print("计时器参数不对", timeout, on_timer, debug.traceback())
  end
  local timeout = math_max(math_floor(timeout) or 1, 1)
  local t = setmetatable({
    on_timer = on_timer,
    interval = 0,
    last_wakeup = cur_frame,
    _extra_info = extra_info
  }, mt)
  game.init_timer(t)
  m_timeout(t, timeout)
  return t
end

--创建一个循环计时器
--时间
--回调函数
--是否马上运行一次
--额外信息
function game.loop(timeout, on_timer, resume_immediately, extra_info)
  if timeout == nil or on_timer == nil then
    print("计时器参数不对", timeout, on_timer, debug.traceback())
  end
  local t = setmetatable({
    timeout = math_max(math_floor(timeout) or 1, 1),
    on_timer = on_timer,
    interval = 0,
    last_wakeup = cur_frame,
    looped = 0,
    _extra_info = extra_info
  }, mt)
  game.init_timer(t)
  if resume_immediately then
    m_wakeup(t)
  else
    m_timeout(t, t.timeout)
  end
  return t
end

--创建一个带次数限制的计时器
function game.timer(timeout, count, on_timer, ...)
  if timeout == nil or count == nil or on_timer == nil then
    print("计时器参数不对", timeout, count, on_timer, debug.traceback())
  end
  local t
  if count == 0 then
    t = game.loop(timeout, on_timer, ...)
    local info = debug.getinfo(2, "Sl")
    if info then
      t._src = info.short_src
      t._line = info.currentline
    end
    return t
  end
  t = game.loop(timeout, function(t)
    if count <= 0 then
      t:remove()
      return
    end
    count = count - 1
    on_timer(t)
    if count <= 0 then
      t:remove()
    end
  end, ...)
  local info = debug.getinfo(2, "Sl")
  if info then
    t._src = info.short_src
    t._line = info.currentline
  end
  return t
end

--单次带路径信息的计时器
function game.wait_path(path)
  return function(...)
    local timer = game.wait(...)
    local args = {
      ...
    }
    local last = args[#args]
    if type(last) == "string" then
      path = path .. "&" .. last
    end
    timer._extra_info = path
    return timer
  end
end
--循环带路径信息的计时器
function game.loop_path(path)
  return function(...)
    local timer = game.loop(...)
    local args = {
      ...
    }
    local last = args[#args]
    if type(last) == "string" then
      path = path .. "&" .. last
    end
    timer._extra_info = path
    return timer
  end
end
--多次带路径信息的计时器
function game.timer_path(path)
  return function(...)
    local timer = game.timer(...)
    local args = {
      ...
    }
    local last = args[#args]
    if type(last) == "string" then
      path = path .. "&" .. last
    end
    timer._extra_info = path
    return timer
  end
end
--为对象U创建一个检查所有计时器列表检验的系统 并定期清理和检验
local utimer_initialize = function(u)
  if not u._timers then
    u._timers = {}
  end
  --如果目标超25个计时器则将其回调至第一个
  if #u._timers > (u._timer_auto_clear or 25) then
    u._timers[1]:on_timer()
  end
  if #u._timers > 0 then
    return
  end
  --每10秒检查有无需要清理的废除计时器
  u._timers[1] = game.loop(10000, function()
    local timers = u._timers
    for i = #timers, 2, -1 do
      if timers[i].removed then
        local len = #timers
        timers[i] = timers[len]
        timers[len] = nil
      end
    end
    if #timers == 1 then
      timers[1]:remove()
      timers[1] = nil
    end
    --动态调控
    u._timer_auto_clear = math.max(25, #timers * 2)
  end)
end
--面向单位等待计时器
function game.uwait(u, timeout, on_timer, ...)
  utimer_initialize(u)
  local t = game.wait(timeout, on_timer, ...)
  local info = debug.getinfo(2, "Sl")
  if info then
    t._src = info.short_src
    t._line = info.currentline
  end
  table_insert(u._timers, t)
  return t
end
--面向单位循环计时器
function game.uloop(u, timeout, on_timer, ...)
  utimer_initialize(u)
  local t = game.loop(timeout, on_timer, ...)
  local info = debug.getinfo(2, "Sl")
  if info then
    t._src = info.short_src
    t._line = info.currentline
  end
  table_insert(u._timers, t)
  return t
end
--面向单位次数计时器
function game.utimer(u, timeout, count, on_timer, ...)
  utimer_initialize(u)
  local t = game.timer(timeout, count, on_timer, ...)
  local info = debug.getinfo(2, "Sl")
  if info then
    t._src = info.short_src
    t._line = info.currentline
  end
  table_insert(u._timers, t)
  return t
end
--data为总表
--time=时间 loop=是否循环 func=回调函数 title=计时器对话框标题
--player=玩家 removed=计时器是否被移除  pause=暂停计时器 jtm=计时器
--timer=包含计时器信息的表 计时器 时间 函数
--高级计时器  提供计时器对话框显示
function game.timer_ex(data)
  local time = data.time
  local loop = data.loop or false
  local func = data.func
  local title = data.title
  local player = data.player
  local removed
  local pause_count = 0
  local jtm = jass.CreateTimer()
  local timer = {
    handle = jtm,
    time = time,
    func = func
  }
  jass.TimerStart(jtm, time, loop, function()
    if not loop then
      timer:remove()
    end
    if timer.func then
      timer:func()
    end
  end)

--计时器对话框
  local time_dialog
--创建计时器对话框
  function timer:create_timer_dialog(title)
    time_dialog = jass.CreateTimerDialog(jtm)
    dbg.handle_ref(time_dialog)
    jass.TimerDialogSetTitle(time_dialog, title)
    if player then
      if player:is_self() then
        jass.TimerDialogDisplay(time_dialog, true)
      end
    else
      jass.TimerDialogDisplay(time_dialog, true)
    end
    timer.timer_dialog = time_dialog
  end
--显示对话框
  function timer:show()
    jass.TimerDialogDisplay(timer.timer_dialog, true)
  end
--隐藏对话框
  function timer:hide()
    jass.TimerDialogDisplay(timer.timer_dialog, false)
  end
--设置标题
  function timer:set_title(title)
    jass.TimerDialogSetTitle(timer.time_dialog, title)
  end
--重置
  function timer:reset(time)
    jass.TimerStart(jtm, time, loop, function()
      if not loop then
        timer:remove()
      end
      if timer.func then
        timer:func()
      end
    end)
    if 0 < pause_count then
      jass.PauseTimer(jtm)
    end
  end
--暂停计时器
  function timer:pause()
    if pause_count == 0 then
      jass.PauseTimer(jtm)
    end
    pause_count = pause_count + 1
  end
--恢复计时器
  function timer:resume()
    pause_count = pause_count - 1
    if pause_count == 0 then
      jass.ResumeTimer(jtm)
    end
  end
--处于暂停中
  function timer:is_pause()
    return 0 < pause_count
  end
--获取计时器剩余时间
  function timer:get_remaining()
    return jass.TimerGetRemaining(jtm)
  end
--移除计时器
  function timer:remove()
    if removed then
      return
    end
    removed = true
    if timer.timer_dialog then
      jass.DestroyTimerDialog(timer.timer_dialog)
      dbg.handle_unref(timer.timer_dialog)
    end
    jass.PauseTimer(jtm)
    jass.DestroyTimer(jtm)
    jtm = nil
  end
--创建计时器对话框
  if title then
    timer:create_timer_dialog(title)
  end
  return timer
end
