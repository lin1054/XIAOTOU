local gc_time = 180
local min_handle = 9999
local dbg = require("jass.debug")
local pool = {}
local pool_time = {}
local handle_looped = {}
local max_looped = 999999
local handle_birth_time = {}
local life_time = 9999
local target_eff = {}
local models = {}
local SetUnitModel = japi.SetUnitModel
local EXSetEffectXY = japi.EXSetEffectXY
local EXSetEffectZ = japi.EXSetEffectZ
local EXSetEffectVisible = japi.EXSetEffectVisible
local UnBindEffect = japi.UnBindEffect
local BindEffect = japi.BindEffect
local native_AddSpecialEffect = jass.AddSpecialEffect
local native_AddSpecialEffectTarget = jass.AddSpecialEffectTarget
local native_DestroyEffect = jass.DestroyEffect
local clock = game.clock
local wait = game.wait
local table_remove = table.remove
local table_insert = table.insert
local handle_ref = dbg.handle_ref
local handle_unref = dbg.handle_unref
local EXSetEffectSize = japi.EXSetEffectSize
local EXSetEffectSpeed = japi.EXSetEffectSpeed
local EXSetEffectColor = japi.EXSetEffectColor
local EXEffectMatReset = japi.EXEffectMatReset
local EXPlayEffectAnimation = japi.EXPlayEffectAnimation
game.nAddSpecialEffect = native_AddSpecialEffect
game.nAddSpecialEffectTarget = native_AddSpecialEffectTarget
game.nDestroyEffect = native_DestroyEffect
local enable_auto_check = 1000
local total_create = 0
local totol_destroy = 0
local showing = 0
local total_looped = 0
life_time = life_time * 1000
gc_time = gc_time * 1000
local dump_eff_data = function(print)
  local list = game.get_showing_effect_models()
  local l = {}
  for index, value in pairs(list) do
    l[#l + 1] = {index, value}
  end
  table.sort(l, function(a, b)
    return a[2] > b[2]
  end)
  for i = 1, #l do
    print("特效存留:", l[i][2], l[i][1])
  end
end
local effect_gc = function()
  local t = clock() - gc_time
  for i = #pool_time, min_handle, -1 do
    if t > pool_time[i] then
      local handle = pool[i]
      pool[i] = nil
      pool_time[i] = nil
      models[handle] = nil
      handle_looped[handle] = nil
      handle_birth_time[handle] = nil
      native_DestroyEffect(handle)
      handle_unref(handle)
      game.handle2modle_info[handle] = nil
      totol_destroy = totol_destroy + 1
    else
      break
    end
  end
  if enable_auto_check and showing >= enable_auto_check then
    enable_auto_check = false
    dump_eff_data(log.warn)
  end
end
rawset(jass, "AddSpecialEffect", function(model, x, y)
  if model == " " then
    model = ""
  end
  showing = showing + 1
  local handle
  if pool[1] then
    handle = table_remove(pool, 1)
    table_remove(pool_time, 1)
    effect_gc()
    if model ~= "" then
      EXSetEffectVisible(handle, true)
    end
    SetUnitModel(handle, model)
    models[handle] = model
    EXSetEffectXY(handle, x, y)
    EXSetEffectZ(handle, 3)
    EXSetEffectSize(handle, 1)
    EXSetEffectSpeed(handle, 1)
    EXSetEffectColor(handle, 4294967295)
    EXEffectMatReset(handle)
    total_looped = total_looped + 1
  else
    handle = native_AddSpecialEffect("model\\empty2.mdx", x, y)
    SetUnitModel(handle, model)
    handle_looped[handle] = 0
    handle_birth_time[handle] = clock() + life_time
    models[handle] = model
    handle_ref(handle)
    total_create = total_create + 1
  end
  return handle
end)
rawset(jass, "AddSpecialEffectTarget", function(model, unit_handle, part)
  if model == " " then
    model = ""
  end
  showing = showing + 1
  local handle
  if pool[1] then
    handle = table_remove(pool, 1)
    table_remove(pool_time, 1)
    effect_gc()
    if model ~= "" then
      EXSetEffectVisible(handle, true)
    end
    SetUnitModel(handle, model)
    models[handle] = model
    EXSetEffectZ(handle, 3)
    EXSetEffectSize(handle, 1)
    EXSetEffectSpeed(handle, 1)
    EXSetEffectColor(handle, 4294967295)
    EXEffectMatReset(handle)
    BindEffect(unit_handle, part, handle)
    target_eff[handle] = true
    total_looped = total_looped + 1
  else
    handle = native_AddSpecialEffect("model\\empty2.mdx", 0, 0)
    SetUnitModel(handle, model)
    handle_looped[handle] = 0
    handle_birth_time[handle] = clock() + life_time
    models[handle] = model
    BindEffect(unit_handle, part, handle)
    handle_ref(handle)
    target_eff[handle] = true
    total_create = total_create + 1
  end
  EXPlayEffectAnimation(handle, "birth", "")
  return handle
end)
rawset(jass, "DestroyEffect", function(handle)
  local t = 0
  if game.handle2modle_info[handle] then
    t = game.handle2modle_info[handle].death and game.handle2modle_info[handle].death.time or 0
    if game.handle2modle_info[handle].death then
      EXPlayEffectAnimation(handle, "death", "")
    end
  else
    t = EXPlayEffectAnimation(handle, "death", "")
    if Debug or game.config.admin then
      --log.warn("没有模型信息", handle, t, debug.traceback())
    end
  end
  wait(t, function()
    showing = showing - 1
    if target_eff[handle] then
      UnBindEffect(handle)
      target_eff[handle] = nil
    end
    models[handle] = nil
    SetUnitModel(handle, "model\\empty2.mdx")
    EXSetEffectVisible(handle, false)
    handle_looped[handle] = handle_looped[handle] + 1
    if clock() > handle_birth_time[handle] or handle_looped[handle] > max_looped then
      handle_looped[handle] = nil
      handle_birth_time[handle] = nil
      native_DestroyEffect(handle)
      handle_unref(handle)
      game.handle2modle_info[handle] = nil
      totol_destroy = totol_destroy + 1
      return
    end
    table_insert(pool, handle)
    table_insert(pool_time, clock())
  end)
end)

function game.get_effect_pool_data()
  return total_create, totol_destroy, showing, total_looped, #pool
end

function game.get_showing_effect_models()
  local list = {}
  for key, value in pairs(models) do
    list[value] = (list[value] or 0) + 1
  end
  return list
end
