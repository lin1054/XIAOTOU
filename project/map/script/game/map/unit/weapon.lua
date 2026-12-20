
local mt = {}
local weapon = {}
setmetatable(weapon, mt)
mt.__index = mt
weapon.__index = mt
weapon.ATTACK_TYPE_LEVEL = 1
mt.type = "weapon"
weapon._default_weapon_data = {
  name = "拳头",
  art = "",
  melee = true,
  sound = false,
  hit_effect = false,
  lightning_id = "",
  attack_type = "物理",
  attack_range = 0,
  body_effect = false,
  attack_skill = false
}
weapon._list = {}
game.weapon = weapon

function mt:__tostring()
  return string.format("weapon:%s", self.name)
end

function mt:get_art()
  return self.art
end

function mt:get_name()
  return self.name
end

function mt:is_melee()
  return self.melee
end

function mt:get_sound()
  return self.sound
end

local sound = game.sound

function mt:on_hit(dmg)
  local u = dmg.target
  if self.hit_effect and self.hit_effect ~= "" then
    game.effect_ex({
      follow = u,
      name = self.hit_effect
    })
  end
  if self.sound and self.sound ~= "" then
    local mdl = u:get_model()
    local armor = mdl and mdl.armor_sound or "肉体"
    local weapon_type = self.sound
    game.sound.unit(weapon_type .. armor, u)
  end
end

function mt:get_attack_type()
  return self.attack_type
end

function weapon.new(data)
  local wp = setmetatable(table.clone(data), mt)
  if weapon._list[wp.name] then
    log.warn("武器重复注册:%s", wp.name)
  end
  weapon._list[wp.name] = wp
  return wp
end

function weapon.get(name)
  return weapon._list[name]
end

local unit = game.unit.__index
unit._weapon = nil
unit._weapon_eid = nil
unit._weapon_beff = nil
unit._weapon_attack_skill = nil
local unit_remove_weapon = function(self)
  if self._weapon_eid then
    self:remove_attack_type(self._weapon_eid)
    self._weapon_eid = nil
  end
  if self._weapon_beff then
    self._weapon_beff:remove()
    self._weapon_beff = nil
  end
  if self._weapon_attack_skill then
    self._weapon_attack_skill:remove()
    self._weapon_attack_skill = nil
  end
  if self._weapon_attack_range then
    self:add("攻击距离", -self._weapon_attack_range)
    self._weapon_attack_range = nil
  end
  self._weapon = nil
end
local unit_set_weapon = function(self, wp)
  assert(type(wp) == "table" and wp.type == mt.type, "传入的武器对象错误" .. tostring(wp))
  if wp == self._weapon then
    return true
  end
  unit_remove_weapon(self)
  self._weapon = wp
  if wp.attack_type and wp.attack_type ~= "" then
    self._weapon_eid = self:add_attack_type(wp.attack_type, weapon.ATTACK_TYPE_LEVEL)
  end
  if wp.body_effect and wp.body_effect ~= "" then
    self._weapon_beff = game.effect_ex({
      follow = self,
      name = wp.body_effect
    })
  end
  if wp.attack_skill and wp.attack_skill ~= "" then
    self._weapon_attack_skill = self:add_skill(wp.attack_skill)
  end
  self._weapon_attack_range = wp.attack_range
  self:add("攻击距离", wp.attack_range)
  return true
end
local _wid = 0

function unit:add_weapon(wp, level)
  local op = wp
  if type(wp) == "string" then
    wp = weapon.get(wp)
  end
  if not type(wp) == "table" and wp.type == mt.type then
    log.warn("传入的武器对象错误:" .. unit.name .. "->" .. tostring(op))
    return
  end
  _wid = _wid + 1
  level = level or 1
  if not self._weapons then
    self._weapons = {
      {
        wp,
        level,
        _wid
      }
    }
  else
    table.insert(self._weapons, {
      wp,
      level,
      _wid
    })
    table.sort(self._weapons, function(a, b)
      return a[2] > b[2] or a[2] == b[2] and a[3] > b[3]
    end)
  end
  if self._weapon ~= self._weapons[1][1] then
    if self._weapon then
      unit_remove_weapon(self)
    end
    unit_set_weapon(self, self._weapons[1][1])
  end
  return _wid
end

function unit:remove_all_weapon()
  if self._weapon then
    unit_remove_weapon(self)
  end
  self._weapons = nil
end

function unit:remove_weapon(wp)
  if not self._weapons then
    return false
  end
  local wps = self._weapons
  for i = 1, #wps do
    if wps[i][1] == wp or wps[i][3] == wp then
      local tvp = wps[i][1]
      table.remove(wps, i)
      if self._weapon == tvp then
        unit_remove_weapon(self)
        if wps[1] then
          unit_set_weapon(self, wps[1][1])
        end
      end
      return true
    end
  end
  return false
end

function unit:get_weapon()
  if not self._weapon then
    return weapon.get("拳头")
  end
  return self._weapon
end

function unit:get_weapon_skill()
  return self._weapon_attack_skill
end

weapon.new(weapon._default_weapon_data)
-- for index, data in ipairs(XLS["武器"]) do
--   weapon.new(data)
-- end
return weapon
