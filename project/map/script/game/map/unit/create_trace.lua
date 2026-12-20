-- Diagnostic state only: never use these local observations to change gameplay.
-- No extra native calls, timers, or handle references are allocated here.
local T = {}
local ring, cursor, count, serial = {}, 0, 0, 0
local active
local failed = {}
local function now() return game.clock and game.clock() or -1 end
function T.record(stage, detail)
  cursor = cursor % 96 + 1
  count = math.min(count + 1, 96)
  ring[cursor] = tostring(now())..' '..stage..' '..tostring(detail or '')
end
function T.snapshot()
  local lines = {}
  for i = 1, count do lines[i] = ring[(cursor-count+i-1)%96+1] end
  return table.concat(lines, '\n')
end
local function emit(text)
  -- Diagnostic output must not mask the original native error.
  if log and log.debug then pcall(log.debug, text) end
end
function T.begin(kind, id, owner, x, y, face)
  serial = serial + 1
  local stack = game.call_stack or {}
  local c = {id=serial, parent=active, seen={}, handles={}}
  active = c
  T.record('create/begin', ('seq=%d parent=%s kind=%s type=%s owner=%s x=%s y=%s face=%s caller=%s'):format(
    c.id, c.parent and c.parent.id or '-', kind, tostring(id), tostring(owner), tostring(x), tostring(y), tostring(face), tostring(stack[#stack])))
  return c
end
function T.observe(handle, stage)
  if not active or not handle or handle == 0 then return end
  if not active.seen[handle] and #active.handles < 16 then
    active.seen[handle] = true
    active.handles[#active.handles+1] = handle
    T.record('create/observed', 'seq='..active.id..' handle='..tostring(handle)..' via='..stage)
  end
end
function T.finish(c, ok, handle)
  active = c.parent
  local success = ok and handle and handle ~= 0
  T.record(success and 'create/native-return' or 'create/native-failed', 'seq='..c.id..' result='..tostring(handle))
  if not success then
    failed[#failed+1] = c
    if #failed > 8 then table.remove(failed, 1) end
    -- Do not retain parent chains after the call has completed.
    c.parent = nil
    emit('unit-create-trace/v1\n'..T.snapshot())
  end
end
function T.unknown(handle)
  for i = #failed, 1, -1 do
    local c = failed[i]
    if c.seen[handle] and not c.reported then
      c.reported = true
      emit('unit-create-trace/orphan-observed seq='..c.id..' handle='..tostring(handle)..
        ' (observed during failed native call; not proof of ownership)\n'..debug.traceback('', 3))
      return
    end
  end
end
return T
