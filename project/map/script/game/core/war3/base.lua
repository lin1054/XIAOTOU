
local jass = require("jass.common")
local debug = require("jass.debug")
war3 = {}
local actions = {}
local conditions = {}
local condition_count = {}

function war3.CreateTrigger(call_back, condition)
  local trg = jass.CreateTrigger()
  debug.handle_ref(trg)
  if call_back then
    local act = jass.TriggerAddAction(trg, call_back)
    debug.handle_ref(act)
    actions[trg] = act
  end
  if condition then
    local jcon
    if condition_count[condition] then
      jcon = condition_count[condition][1]
      condition_count[condition][2] = condition_count[condition][2] + 1
    else
      jcon = jass.Condition(condition)
      debug.handle_ref(jcon)
      condition_count[condition] = {jcon, 1}
    end
    jass.TriggerAddCondition(trg, jcon)
    conditions[trg] = condition
  end
  return trg
end

function war3.DestroyTrigger(trg)
  if actions[trg] then
    jass.TriggerRemoveAction(trg, actions[trg])
    debug.handle_unref(actions[trg])
    actions[trg] = nil
  end
  if conditions[trg] then
    local condition = conditions[trg]
    condition_count[condition][2] = condition_count[condition][2] - 1
    jass.TriggerRemoveCondition(trg, condition_count[condition][1])
    if condition_count[condition][2] == 0 then
      jass.DestroyBoolExpr(condition_count[condition][1])
      debug.handle_unref(condition_count[condition][1])
      condition_count[condition] = nil
    end
    conditions[trg] = nil
  end
  jass.DestroyTrigger(trg)
  debug.handle_unref(trg)
end

war3.ids1 = {}
war3.ids2 = {}
war3.ht = InitHashtable()
local ht = war3.ht

function war3._id(a)
  local r = (">I4"):pack(a)
  war3.ids1[a] = r
  war3.ids2[r] = a
  return r
end

function war3.id2string(a)
  return war3.ids1[a] or war3._id(a)
end

function war3.__id2(a)
  local r = (">I4"):unpack(a)
  war3.ids2[a] = r
  war3.ids1[r] = a
  return r
end

function war3.string2id(a)
  return war3.ids2[a] or war3.__id2(a)
end

function war3.is_unit_handle(handle)
  RemoveSavedHandle(ht, 1, 1)
  SaveFogStateHandle(ht, 1, 1, handle)
  return LoadUnitHandle(ht, 1, 1) ~= nil
end
