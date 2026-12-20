
local jass = require("jass.common")
local rect = require("game.core.rect")
local unit_class = game.unit
local dbg = require("jass.debug")
local region = {}
setmetatable(region, region)
local mt = {}
region.__index = mt
game.region = region
mt.type = "region"
mt.handle = jass.ConvertUnitState(0)
function region.create(...)
  local rgn = setmetatable({}, region)
  rgn.handle = jass.CreateRegion()
  dbg.handle_ref(rgn.handle)
  for _, rct in ipairs({
    ...
  }) do
    rgn = rgn + rct
  end
  return rgn
end

function mt:remove()
  if self.removed then
    return
  end
  self.removed = true
  jass.RemoveRegion(self.handle)
  if self.event_enter then
    war3.DestroyTrigger(self.event_enter)
  end
  if self.event_leave then
    war3.DestroyTrigger(self.event_leave)
  end
  dbg.handle_unref(self.handle)
  self.handle = nil
end

mt.event_enter = nil
mt.event_leave = nil
mt.event_order_player = nil
mt.event_order_unit_type = nil

function mt:event_set_player(p)
  self.event_order_player = p
end

function mt:event_set_unit_type(t)
  self.event_order_unit_type = t
end

local GetFilterUnit = jass.GetFilterUnit

function mt:event(name)
  if name == "区域-进入" and not self.event_enter then
    self.event_enter = war3.CreateTrigger()
    jass.TriggerRegisterEnterRegion(self.event_enter, self.handle, jass.Filter(function()
      local handle = GetFilterUnit()
      if game.unit_create_trace then game.unit_create_trace.observe(handle, 'region-enter') end
      local unit = unit_class.all_units[GetFilterUnit()]
      if unit and not unit._is_dummy then
        if self.event_order_player and unit:get_owner() ~= self.event_order_player then
          return
        end
        if self.event_order_unit_type and not unit:is_type(self.event_order_unit_type) then
          return
        end
        game.event_notify(self, name, unit, self)
        game.instance:event_notify(name, unit, self)
      elseif not unit then
        unit_class.region_enter_wait[handle] = function(unit)
          if unit._is_dummy then
            return
          end
          if self.event_order_player and unit:get_owner() ~= self.event_order_player then
            return
          end
          if self.event_order_unit_type and not unit:is_type(self.event_order_unit_type) then
            return
          end
          game.event_notify(self, name, unit, self)
          game.instance:event_notify(name, unit, self)
        end
      end
    end))
  end
  if name == "区域-离开" and not self.event_leave then
    self.event_leave = war3.CreateTrigger()
    jass.TriggerRegisterLeaveRegion(self.event_leave, self.handle, jass.Filter(function()
      local unit = unit_class.all_units[GetFilterUnit()]
      if unit and not unit._is_dummy then
        if self.event_order_player and unit:get_owner() ~= self.event_order_player then
          return
        end
        if self.event_order_unit_type and not unit:is_type(self.event_order_unit_type) then
          return
        end
        game.event_notify(self, name, unit, self)
        game.instance:event_notify(name, unit, self)
      end
    end))
  end
  return game.event_register(self, name)
end

function mt:event_path(path)
  return function(name)
    if name == "区域-进入" and not self.event_enter then
      self.event_enter = war3.CreateTrigger()
      jass.TriggerRegisterEnterRegion(self.event_enter, self.handle, jass.Filter(function()
        local handle = GetFilterUnit()
        if game.unit_create_trace then game.unit_create_trace.observe(handle, 'region-enter-path') end
        local unit = unit_class.all_units[GetFilterUnit()]
        if unit and not unit._is_dummy then
          if self.event_order_player and unit:get_owner() ~= self.event_order_player then
            return
          end
          if self.event_order_unit_type and not unit:is_type(self.event_order_unit_type) then
            return
          end
          game.event_notify(self, name, unit, self)
          game.instance:event_notify(name, unit, self)
        elseif not unit then
          unit_class.region_enter_wait[handle] = function(unit)
            if unit._is_dummy then
              return
            end
            if self.event_order_player and unit:get_owner() ~= self.event_order_player then
              return
            end
            if self.event_order_unit_type and not unit:is_type(self.event_order_unit_type) then
              return
            end
            game.event_notify(self, name, unit, self)
            game.instance:event_notify(name, unit, self)
          end
        end
      end))
    end
    if name == "区域-离开" and not self.event_leave then
      self.event_leave = war3.CreateTrigger()
      jass.TriggerRegisterLeaveRegion(self.event_leave, self.handle, jass.Filter(function()
        local unit = unit_class.all_units[GetFilterUnit()]
        if unit and not unit._is_dummy then
          if self.event_order_player and unit:get_owner() ~= self.event_order_player then
            return
          end
          if self.event_order_unit_type and not unit:is_type(self.event_order_unit_type) then
            return
          end
          game.event_notify(self, name, unit, self)
          game.instance:event_notify(name, unit, self)
        end
      end))
    end
    local func = game.event_register(self, name)
    return function(...)
      local trg = func(...)
      trg._extra_info = path
      return trg
    end
  end
end

function region:__add(other)
  if other.type == "rect" then
    jass.RegionAddRect(self.handle, rect.j_temp(other))
  elseif other.type == "point" then
    jass.RegionAddCell(self.handle, other:get())
  elseif other.type == "circle" then
    local x, y, r = other:get()
    local p0 = other:get_point()
    for x = x - r, x + r + 32, 32 do
      for y = y - r, y + r + 32, 32 do
        local p = game.point(x, y)
        if p * p0 <= r + 16 then
          jass.RegionAddCell(self.handle, x, y)
        end
      end
    end
  else
    jass.RegionAddCell(self.handle, other:get_point():get())
  end
  return self
end

function region:__sub(other)
  if other.type == "rect" then
    jass.RegionClearRect(self.handle, rect.j_temp(other))
  elseif other.type == "point" then
    jass.RegionClearCell(self.handle, other:get())
  elseif other.type == "circle" then
    local x, y, r = other:get()
    local p0 = other:get_point()
    for x = x - r, x + r + 32, 32 do
      for y = y - r, y + r + 32, 32 do
        local p = game.point(x, y)
        if p * p0 <= r + 16 then
          jass.RegionClearCell(self.handle, x, y)
        end
      end
    end
  else
    jass.RegionClearCell(self.handle, other:get_point():get())
  end
  return self
end

function region:__lt(dest)
  local x, y = dest:get_point():get()
  return jass.IsPointInRegion(self.handle, x, y)
end

function region:__call(...)
  return self.create(...)
end

return region
