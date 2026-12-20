
local mt = {}
local model = {}
setmetatable(model, mt)
mt.__index = mt
model.__index = mt
mt.type = "modeldata"
model._list = {}
game.model = model
local state38 = jass.ConvertUnitState(38)

function mt:__tostring()
  return string.format("modeldata:%s", self.name)
end

function mt:init_unit(u)
  local eff_list = u._effect_list
  if eff_list then
    for _, eff in ipairs(eff_list) do
      japi.UnBindEffect(eff.handle)
    end
  end
  if u._model_weapon then
    u:remove_weapon(u._model_weapon)
    u._model_weapon = nil
  end
  if self.weapon and self.weapon ~= "" then
    u._model_weapon = u:add_weapon(self:get_weapon(), self.weapon_level or 0)
  end
  if game.enable_simple_mdl then
    if u:get_owner().id > 5 and not u.name:match("^%d级金币怪$") then
      local is_melee = u:isMelee()
      local is_boss = u:is_type("首领")
      local model = ""
      if is_boss then
        if is_melee then
          model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
        else
          model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
        end
      elseif is_melee then
        model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
      else
        model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
      end
      japi.SetUnitModel(u.handle, model)
    else
      japi.SetUnitModel(u.handle, self:get_path())
    end
  else
    japi.SetUnitModel(u.handle, self:get_path())
  end
  u.default_size = self:get_scale()
  u:set_size(1)
  u.art = self:get_art()
  japi.SetUnitState(u.handle, state38, self:get_model_atk_delay())
  u:set_high(self:get_move_hight())
  u:setColor(table.unpack(self.color))
  if eff_list then
    for _, eff in ipairs(eff_list) do
      if eff.handle then
        japi.BindEffect(u.handle, eff.socket, eff.handle)
      end
    end
  end
  if not u:is_alive() then
    u:set_animation("death", true)
  end
end

function mt:get_path()
  return self.path
end

function mt:get_scale()
  return self.scale
end

function mt:get_collision()
  return self.collision
end

function mt:get_sound_feedback()
  return self.sound_feedback
end

function mt:get_art()
  return self.art
end

function mt:get_model_atk_delay()
  return self.model_atk_delay
end

function mt:get_move_hight()
  return self.move_hight
end

function mt:get_weapon()
  return self.weapon
end

function mt:get_launch_point()
  return self.launch_point
end

function mt:get_impactZ()
  return self.impactZ
end

function model.new(data)
  local mdl = setmetatable(table.clone(data), mt)
  if model._list[mdl.name] then
    log.warn("模型重复注册:%s", mdl.name)
  end
  model._list[mdl.name] = mdl
  if type(mdl.weapon) == "string" and mdl.weapon ~= "" then
    mdl.weapon = game.weapon.get(mdl.weapon)
  else
    mdl.weapon = nil
  end
  return mdl
end

function model.get(name)
  return model._list[name]
end

local unit = game.unit.__index
unit.use_model_data = nil
unit._model = nil
local _mid = 0

function unit:add_model(mdl, level)
  local oname = mdl
  level = level or 1
  if type(mdl) == "string" then
    mdl = model.get(mdl)
  end
  if not mdl then
    log.warn("未找到模型数据", oname)
    return -1
  end
  assert(mdl.type == mt.type, "传入的模型对象错误:" .. mdl.type)
  _mid = _mid + 1
  local o
  if not self._model then
    self._model = {
      {
        mdl,
        level,
        _mid
      }
    }
  else
    table.insert(self._model, {
      mdl,
      level,
      _mid
    })
    o = self._model[1]
  end
  table.sort(self._model, function(a, b)
    return a[2] > b[2] or a[2] == b[2] and a[3] > b[3]
  end)
  if self._model[1] ~= o then
    self._model[1][1]:init_unit(self)
    self:event_notify("单位-模型改变", self, o)
  end
  return _mid
end

function unit:remove_model(mdl)
  local oname = mdl
  if type(mdl) == "string" then
    mdl = model.get(mdl)
  end
  if not mdl then
    log.warn("未找到模型数据", oname)
    return false
  end
  local types = self._model
  if not types then
    return false
  end
  local o = self._model[1]
  for i = 1, #types do
    if types[i][1] == mdl or types[i][3] == mdl then
      table.remove(types, i)
      if o ~= types[1] then
        if types[1] then
          types[1][1]:init_unit(self)
        end
        self:event_notify("单位-模型改变", self, o)
      end
      if #types == 0 then
        japi.SetUnitModel(self.handle, self:get_slk("file", ""))
        self.art = self:get_slk("Art", "")
        japi.SetUnitState(self.handle, state38, self:get_slk("dmgpt1", 0))
        self:set_high(self:get_slk("moveHeight", 0))
        self:setColor(100, 100, 100, 100)
        if self._model_weapon then
          self:remove_weapon(self._model_weapon)
          self._model_weapon = nil
        end
      end
      return true
    end
  end
  return false
end

function unit:get_model()
  if not self._model or not self._model[1] then
    return
  end
  return self._model[1][1]
end

function unit:get_model_file()
  if not self._model or not self._model[1] then
    return self:get_slk("file", "")
  end
  return self._model[1][1]:get_path()
end

for index, data in ipairs(XLS["模型"]) do
  model.new(data)
end
return model
