
local unit = game.unit
local buff = game.buff_class
local cur_uuid = 0

function unit.__index:find_buff(name, source)
  if not self.buffs or not self.buffs[name] then
    return
  end
  local list = self.buffs[name]
  for i = 1, #self.buffs[name] do
    local buff = self.buffs[name][i]
    if not source or buff.source == source or buff.source:get_owner() == source then
      return buff
    end
  end
end
function unit.__index:has_buff(name)
  if not self.buffs then
    return
  end
  return self.buffs[name] and #self.buffs[name] > 0
end
function unit.__index:remove_buff(name)
  if not self:has_buff(name) then
    return
  end
  self:find_buff(name):remove()
end
local gchash = 0
function unit.__index:add_buff(name, delay)
  local uuid = cur_uuid
  cur_uuid = cur_uuid + 1
  return function(bff)
    if self.removed then
      return
    end
    if self:is_type("特殊免伤") then
      return
    end
    local class = game.buff[name]
    if not class then
      log.error("未找到buff", name)
      return
    end
    
    if (self:get("护盾")or 0 )>0 and not self:get_owner():is_player() then
      if name=="击退" or name=='晕眩' then
        return
      end
    end
    local obj = {}
    obj.name = name
    local buff_data = game.data.buff[name]

    if buff_data then
      setmetatable(buff_data, {__index = class})
      setmetatable(obj, {__index = buff_data})
    else
      setmetatable(obj, {__index = class})
    end
    setmetatable(bff, {
      __index = obj,
      __tostring = buff.__tostring
    })
    if not self.buffs then
      self.buffs = {}
    end
    bff.name = bff.name or name
    bff.target = self
    bff.stack_count = bff.level or 1
    bff.max_stack = bff.max_level or 1
    if not bff.source and bff.skill then
      bff.source = bff.skill.owner
    end
    if not bff.source then
      bff.source = self
    end
    bff.uuid = uuid
    if delay then
      game.timer_path("script\\game\\map\\buff\\unit.lua:82")(delay * 1000, 1, function()
        if bff.removed then
          return
        end
        bff:add()
      end)
      return bff
    else
      return bff:add()
    end
  end
end
function unit:add_shield_simp(v)
  self:add("护盾",v)
  self:add("护盾上限",v)
  if self:get("护盾上限")<v then
      self:set("护盾上限",v)
  end
 
  
  if self:get("护盾")<0 then
      self:set("护盾",0)
      self:set("护盾上限",0)
  end
  if self:get("护盾上限")>self:get('生命上限') then
    self:set("护盾上限",self:get('生命上限'))
  end
  if self:get("护盾")>self:get("护盾上限") then
    self:set("护盾",self:get("护盾上限"))
  end
end
function unit.__index:get_buff_class_count(tp)
  local c = 0
  for b in self:each_buff() do
    if b.types and b.types[tp]==true then
      c=c+1
    end
  end
  return c
end
function unit.__index:remove_buff_class(tp)
  local c = 0
  
  for b in self:each_buff() do
    if b.types and b.types[tp]==true then
      b:remove()
      c=c+1
    end
  end
  return c
end
function unit.__index:has_buff_type(tp)
  for b in self:each_buff() do
    if type(b.types)=="table" then
      if b.types[tp] then
        return true
      end
    else
      if b.types == tp then
        return true
      end
    end
    
  end
  return false
end
function unit.__index:remove_buff_type(tp)
  for b in self:each_buff() do
    if type(b.types)=="table" then
      if b.types[tp] then
        b:remove()
      end
    else
      if b.types == tp then
        b:remove()
      end
    end
    
  end
  return false
end
function unit.__index:has_buff_class(tp)
  for b in self:each_buff() do
    if b[tp]==true or b.tag_name == tp then
      return true
    end
  end
  return false
end
function unit.__index:remove_class(tp)
  for b in self:each_buff() do
    if b[tp]==true then
      b:remove()
    end

  end
end
function unit.__index:each_buff(filter)
  if not self.buffs then
    return function()
    end
  end
  local buffs = {}
  for name, list in pairs(self.buffs) do
    if 0 < #list then
      for i = 1, #list do
        if not filter or filter(list[i]) then
          table.insert(buffs, list[i])
        end
      end
    end
  end
  table.sort(buffs, function(a, b)
    return a.uuid > b.uuid
  end)
  local i = 0
  local iter = function()
    i = i + 1
    if buffs[i] == nil then
      return nil
    else
      return buffs[i]
    end
  end
  return iter
end
