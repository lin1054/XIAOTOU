
local runtime = require("jass.runtime")
local japi = require("jass.japi")
local instance = game.instance
local max_time = 0.0166
local max_trigger_on_frame = 100
local cur_frame = -1
local cur_trigger_count = 0
local cur_warn_count = 0
local max_warn_count = 100
local cur_max = 0
local sended
local cpu_clock = os.clock

-- Preserve the watchdog in normal play without allocating a native timer per
-- listener. Explicit performance sessions retain the precise JAPI measurements.
local function elapsed(clock, precise)
  if precise then
    local seconds = japi.timer_end(clock)
    japi.timer_destroy(clock)
    return seconds
  end
  return cpu_clock() - clock
end

--事件分发逻辑 通过name找到目标对象的事件列表  并按顺序执行每个事件处理函数
function game.event_dispatch(obj, name, ...)
  local events = obj.events
  if not events then
    return
  end
  local event = events[name]
  if not event then
    return
  end
  for i = #event, 1, -1 do
    local frame = game.clock()
    if frame == cur_frame then
      cur_trigger_count = cur_trigger_count + 1
    else
      cur_frame = frame
      cur_max = math.max(cur_max, cur_trigger_count)
      cur_trigger_count = 1
    end
    local flag, res, clock, precise
    local t = 0
    --检查嵌套调用的深度
    if #game.call_stack > max_trigger_on_frame then
      error_handle(table.concat({
        "触发嵌套过多:" .. name,
        cur_frame,
        cur_max,
        obj,
        ...
      }, "\n"), true)
      if not sended then
        sended = true
        game.instance:event_notify("客户端-主动上报信息", "嵌套过多快照")
      end
      flag = true
    else
      game.call_stack[#game.call_stack + 1] = event[i]._extra_info or event[i]._src .. ":" .. event[i]._line
      game.call_stack.cur_max = math.max(game.call_stack.max or 0, #game.call_stack)
      local error_h = function(msg)
        msg = msg or ""
        msg = "触发器报错:" .. msg .. "\n附加信息:" .. tostring(event[i]._extra_info) .. "\n注册信息:" .. event[i]._src .. ":" .. event[i]._line
        runtime.error_handle(msg, true)
      end
      game._total_event_count = game._total_event_count + 1
      precise = not not game._performance_data
      clock = precise and japi.timer_start() or cpu_clock()
      flag, res = xpcall(event[i], error_h, ...)
      table.remove(game.call_stack)
    end
    if flag and res ~= nil then
      if clock then
        t = elapsed(clock, precise)
      end
      local s = event[i]._extra_info or event[i]._src .. ":" .. event[i]._line
      if game._performance_data then
        local data = game._performance_data[s]
        if not data then
          game._performance_data[s] = {
            sum = t,
            count = 1,
            max = t,
            min = t,
            type = "event"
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
        log.debug("事件耗时过长" .. t, game.GetFps(), s, "\n", obj, name, ...)
        cur_warn_count = cur_warn_count + 1
      end
      return res
    end
    if clock then
      t = elapsed(clock, precise)
    end
    local s = event[i]._extra_info or event[i]._src .. ":" .. event[i]._line
    if game._performance_data then
      local data = game._performance_data[s]
      if not data then
        game._performance_data[s] = {
          sum = t,
          count = 1,
          max = t,
          min = t,
          type = "event"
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
      log.debug("事件耗时过长" .. t, game.GetFps(), s, "\n", obj, name, ...)
      cur_warn_count = cur_warn_count + 1
    end
  end
end
--在特定事件发生时通知事件的监听者，执行与事件相关的代码。它会遍历该事件的所有注册处理程序（即函数），并执行它们
function game.event_notify(obj, name, ...)
  --print(name,"action")
  local events = obj.events

  if not events then
    return
  end
  local event = events[name]
  if not event then
    return
  end
  for i = #event, 1, -1 do
    local frame = game.clock()
    if frame == cur_frame then
      cur_trigger_count = cur_trigger_count + 1
    else
      cur_frame = frame
      cur_max = math.max(cur_max, cur_trigger_count)
      cur_trigger_count = 1
    end
    local clock, precise
    local t = 0
    if #game.call_stack > max_trigger_on_frame then
      error_handle(table.concat({
        "触发嵌套过多:" .. name,
        cur_frame,
        cur_max,
        obj,
        ...
      }, "\n"), true)
      if not sended then
        sended = true
        game.instance:event_notify("客户端-主动上报信息", "嵌套过多快照")
      end
    else
      game.call_stack[#game.call_stack + 1] = event[i]._extra_info or event[i]._src .. ":" .. event[i]._line
      game.call_stack.cur_max = math.max(game.call_stack.max or 0, #game.call_stack)
      local error_h = function(msg)
        msg = msg or ""
        msg = "触发器报错:" .. msg .. "\n附加信息:" .. tostring(event[i]._extra_info) .. "\n注册信息:" .. event[i]._src .. ":" .. event[i]._line
        runtime.error_handle(msg, true)
      end
      game._total_event_count = game._total_event_count + 1
      precise = not not game._performance_data
      clock = precise and japi.timer_start() or cpu_clock()
      xpcall(event[i], error_h, ...)
      table.remove(game.call_stack)
    end
    if clock then
      t = elapsed(clock, precise)
    end
    local s = event[i]._extra_info or event[i]._src .. ":" .. event[i]._line
    if game._performance_data then
      local data = game._performance_data[s]
      if not data then
        game._performance_data[s] = {
          sum = t,
          count = 1,
          max = t,
          min = t,
          type = "event"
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
      log.debug("事件耗时过长" .. t, game.GetFps(), s, "\n", obj, name, ...)
      cur_warn_count = cur_warn_count + 1
    end
  end
end
  --对象
  --事件名
  --游戏任意事件保存器
function game.event_register(obj, name)
  --即将注册的事件表
  local events = obj.events

  if not events then
    events = {}
    obj.events = events
  end
  local event = events[name]
  if not event then
    event = {}
    events[name] = event

    function event:remove()
      events[name] = nil
    end
  end
  return function(f, ...)
    local trg = game.trigger(event, f, ...)
    game.instance:event_notify("游戏-注册事件", name, trg)
    return trg
  end
end

function instance:event_dispatch(name, ...)
  return game.event_dispatch(self, name, ...)
end

function instance:event_notify(name, ...)
  return game.event_notify(self, name, ...)
end

function instance:event(name)
  return game.event_register(self, name)
end

function instance:event_path(path)
  return function(name)
    local func = game.event_register(self, name)
    return function(...)
      local trg = func(...)
      trg._extra_info = path
      return trg
    end
  end
end
