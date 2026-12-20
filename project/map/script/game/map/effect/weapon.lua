
local mt = game.unit.__index

function mt:add_weapon_eff(data)
  local force = data.force
  if not self.weapon_eff_data then
    self.weapon_eff_data = {}
  end
  if not self.weapon_eff_data[data.weapon_effect_key or "weapon"] then
    self.weapon_eff_data[data.weapon_effect_key or "weapon"] = {}
  end
  local wp = self.weapon_eff_data[data.weapon_effect_key or "weapon"]
  local eff = setmetatable({
    handle = nil,
    remove = function(self)
      if self.removed then
        return
      end
      table.removeValue(wp, self)
      self:hide()
      self.removed = true
    end,
    hide = function(self, flag)
      if self.removed then
        return
      end
      self.hiding = self.hiding or flag == nil
      if not self.handle then
        return
      end
      self.handle:remove()
      self.handle = nil
      if self.hiding then
        for index, value in ipairs(wp) do
          if not value.hiding then
            value:show()
            return
          end
        end
      end
    end,
    show = function(self)
      if self.removed then
        return
      end
      if self.handle then
        return
      end
      self.hiding = false
      if wp[1] then
        wp[1]:hide(true)
      end
      table.removeValue(wp, self)
      table.insert(wp, 1, self)
      local jhandle = self.follow:add_effect(self.socket, self.model)
      self.handle = jhandle
    end
  }, {__index = data})
  if force then
    eff.weapon_level = 11
    eff:show()
  else
    eff.weapon_level = math.range(eff.weapon_level, 0, 10)
    local idx = #wp + 1
    for index, value in ipairs(wp) do
      if eff.weapon_level >= value.weapon_level or value.hiding then
        idx = index
        break
      end
    end
    if idx == 1 then
      eff:show()
    else
      table.insert(wp, idx, eff)
    end
  end
  if data.time then
    self:wait_path("script\\game\\map\\effect\\weapon.lua:80")(data.time * 1000, function()
      eff:remove()
    end)
  end
  return eff
end
