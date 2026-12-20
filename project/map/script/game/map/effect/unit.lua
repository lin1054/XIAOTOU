
local mt = game.unit.__index
local effect = require("game.map.effect")
local dbg = require("jass.debug")
local jass = require("jass.common")
local rect = require("game.core.rect")

function mt:effect_data(data, listA, cover)
  return game.unit_add_effect(self, data, listA, cover)
end

function mt:remove_effect_data(list)
  return game.unit_remove_effect(list)
end

function mt:add_effect(part, model, cover, data)
  local j_eff
  if not self.UnitEffectData then
    self.UnitEffectData = {}
  end
  if game.config["隐藏所有特效"] == 1 then
    model = ""
  end
  local effect_data = self.UnitEffectData
  if cover == 1 then
    if not effect_data[part .. model] then
      j_eff = jass.AddSpecialEffectTarget(model, self.handle, part)
      effect_data[part .. model] = {num = 1, effect = j_eff}
    else
      effect_data[part .. model].num = effect_data[part .. model].num + 1
      j_eff = effect_data[part .. model].effect
    end
  else
    j_eff = jass.AddSpecialEffectTarget(model, self.handle, part)
  end
  local eff = setmetatable({handle = j_eff}, effect)
  eff.model = model
  eff.unit = self
  eff.socket = part
  if cover == 1 then
    eff.UnitEffectData = effect_data
  end
  if not self._effect_list then
    self._effect_list = {}
  end
  table.insert(self._effect_list, eff)
  if Debug and #self._effect_list >= 50 then
    log.warn("单位身上特效超过50个", self, #self._effect_list)
    local l = {}
    for index, e in ipairs(self._effect_list) do
      l[e.model] = (l[e.model] or 0) + 1
    end
    var_dump(l, "特效数")
  end
  return eff
end

function mt:effect(data)
  return game.unit_effect(self, data)
end

function mt:removeAllEffects()
  if self._effect_list then
    local list = self._effect_list
    self._effect_list = nil
    for i, eff in ipairs(list) do
      japi.EXSetEffectVisible(eff.handle, false)
      eff.immediate_remove = true
      eff:remove()
    end
  end
end

function game.unit.__index:set_rotate_world(x, y, z)
  if not z then
    return
  end
  self:set_facing(z, true)
end

function game.unit.__index:get_point(flag)
  if self._dummy_point then
    return self._dummy_point
  end
  if self.removed then
    return self._last_point:copy()
  else
    return game.point(math.floor(0.5 + jass.GetUnitX(self.handle)), math.floor(0.5 + jass.GetUnitY(self.handle)), flag and self:get_high(true))
  end
end

function game.unit.__index:set_point_mover(loc, high)
  self.point = loc
  jass.SetUnitX(self.handle, math.floor(loc[1] + 0.5))
  jass.SetUnitY(self.handle, math.floor(loc[2] + 0.5))
  self:set_high(high or loc[3] or 0, true)
end

--无高度干扰
function game.unit.__index:set_point_mover2(loc)
  self.point = loc
  jass.SetUnitX(self.handle, math.floor(loc[1] + 0.5))
  jass.SetUnitY(self.handle, math.floor(loc[2] + 0.5))
end

function game.unit.__index:set_position_mover(where, path, super)
  if where:get_point():is_block(path, super) then
    return false
  end
  local x, y = where:get_point():get()
  local x1, y1, x2, y2 = rect.map:get()
  if x < x1 then
    x = x1
  elseif x2 < x then
    x = x2
  end
  if y < y1 then
    y = y1
  elseif y2 < y then
    y = y2
  end
  self:set_point_mover(game.point(x, y, rawget(where, 3) or self.high))
  return true
end

function game.unit_add_effect(hero, data, listA, cover)
  local list, eft
  if listA then
    list = listA
  else
    list = {}
  end
  local dataB = {}
  for k, v in pairs(data) do
    table.insert(dataB, {
      [1] = k,
      [2] = v
    })
  end
  table.sort(dataB, function(a, b)
    return a[1] < b[1]
  end)
  for k, v in ipairs(dataB) do
    if type(v[2]) == "table" then
      for o, e in pairs(v[2]) do
        eft = hero:add_effect(v[1], e, cover)
        table.insert(list, eft)
      end
    else
      eft = hero:add_effect(v[1], v[2], cover)
      table.insert(list, eft)
    end
  end
  return list
end

function game.unit_remove_effect(list)
  if type(list) == "table" then
    for k, v in ipairs(list) do
      if v then
        v:remove()
      end
    end
  elseif list then
    list:remove()
  end
end
