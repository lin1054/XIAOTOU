local setmetatable = setmetatable
local ipairs = ipairs
local pairs = pairs
local table_insert = table.insert
local math_max = math.max
local math_floor = math.floor
local cur_frame = 0
local max_frame = 0
local cur_index = 0
local free_queue = {}
local timer = {}
local max_time = 0.016
local cpu_clock = os.clock
local function elapsed(clock, precise)
  if precise then
    local seconds = japi.timer_end(clock)
    japi.timer_destroy(clock)
    return seconds
  end
  return cpu_clock() - clock
end
ui.all_timers = setmetatable({}, {__mode = "kv"})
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
local m_timeout = function(self, timeout)
  local ti = max_frame + timeout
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
local m_wakeup = function(self)
  if self.removed then
    return
  end
  self.interval = max_frame - self.last_wakeup
  self.last_wakeup = max_frame
  game.call_stack[#game.call_stack + 1] = self._extra_info or self._src .. ":" .. self._line
  local error_h = function(msg)
    msg = msg or ""
    msg = "计时器报错:" .. msg .. "\n附加信息:" .. tostring(self._extra_info) .. "\n注册信息:" .. self._src .. ":" .. self._line
    error_handle(msg, true)
  end
  local precise = not not game._performance_data
  local clock = precise and japi.timer_start() or cpu_clock()
  game._total_event_count = game._total_event_count + 1
  xpcall(self.on_timer, error_h, self)
  table.remove(game.call_stack)
  local t = elapsed(clock, precise)
  local s = self._extra_info or self._src .. ":" .. self._line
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
    ui.all_timers[self] = nil
  end
end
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

function ui.clock()
  return cur_frame
end

-- Read-only scheduling origin; unlike ui.clock(), this remains the current
-- render frame while overdue callback slots are being drained.
function ui.timer_frame()
  return max_frame
end

function ui.timer_size()
  local n = 0
  for _, ts in pairs(timer) do
    n = n + #ts
  end
  return n
end

function ui.debug_print_timer()
  if ui.enable_debug_timer ~= true then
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

function ui.init_timer(timer)
  local info = debug.getinfo(3, "Sl")
  if info then
    timer._src = info.short_src
    timer._line = info.currentline
  end
  ui.all_timers[timer] = true
  if ui.enable_debug_timer then
    timer.traceback = debug.traceback(1)
  end
end

function init_ui_timer()
  print("=========UI TIMER INITED==========")
  local jass = require("jass.common")
  ui.register_event({
    on_update = function(...)
      max_frame = math.ceil(os.clock() * 1000)
      local delta = max_frame - cur_frame
      if cur_index ~= 0 then
        cur_frame = cur_frame - 1
      end
      while cur_frame < max_frame do
        cur_frame = cur_frame + 1
        on_tick()
      end
    end
  })
end

local mt = {}
local api = {}
mt.__index = api
mt.type = "timer"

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
  ui.all_timers[self] = nil
end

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

function api:is_pause()
  return not not self.pause_remaining
end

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

function api:resume()
  if self.pause_remaining then
    m_timeout(self, self.pause_remaining)
    self.pause_remaining = nil
  end
end

function ui.wait(timeout, on_timer, extra_info)
  if timeout == nil or on_timer == nil then
    print("计时器参数不对", timeout, on_timer, debug.traceback())
  end
  local timeout = math_max(math_floor(timeout) or 1, 1)
  local t = setmetatable({
    on_timer = on_timer,
    interval = 0,
    last_wakeup = math.ceil(os.clock() * 1000),
    _extra_info = extra_info
  }, mt)
  local info = debug.getinfo(2, "Sl")
  if info then
    t._src = info.short_src
    t._line = info.currentline
  end
  ui.init_timer(t)
  m_timeout(t, timeout)
  return t
end

function ui.loop(timeout, on_timer, resume_immediately, extra_info)
  if timeout == nil or on_timer == nil then
    print("计时器参数不对", timeout, on_timer, debug.traceback())
  end
  local t = setmetatable({
    timeout = math_max(math_floor(timeout) or 1, 1),
    on_timer = on_timer,
    looped = 0,
    interval = 0,
    last_wakeup = math.ceil(os.clock() * 1000),
    _extra_info = extra_info
  }, mt)
  local info = debug.getinfo(2, "Sl")
  if info then
    t._src = info.short_src
    t._line = info.currentline
  end
  ui.init_timer(t)
  if resume_immediately then
    m_wakeup(t)
  else
    m_timeout(t, t.timeout)
  end
  return t
end

function ui.timer(timeout, count, on_timer, ...)
  if timeout == nil or count == nil or on_timer == nil then
    print("计时器参数不对", timeout, count, on_timer, debug.traceback())
  end
  local t
  if count == 0 then
    t = ui.loop_path("script\\ui\\base\\detail\\timer.lua:322")(timeout, on_timer, ...)
    return t
  end
  t = ui.loop(timeout, function(t)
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

function ui.wait_path(path)
  return function(...)
    local timer = ui.wait(...)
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

function ui.loop_path(path)
  return function(...)
    local timer = ui.loop(...)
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

function ui.timer_path(path)
  return function(...)
    local timer = ui.timer(...)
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

local utimer_initialize = function(u)
  if not u._uitimers then
    u._uitimers = {}
  end
  if #u._uitimers > (u._uitimer_auto_clear or 25) then
    u._uitimers[1]:on_timer()
  end
  if #u._uitimers > 0 then
    return
  end
  u._uitimers[1] = ui.loop_path("script\\ui\\base\\detail\\timer.lua:394")(10000, function()
    local timers = u._uitimers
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
    u._uitimer_auto_clear = math.max(25, #timers * 2)
  end)
end
