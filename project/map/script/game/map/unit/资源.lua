
local attr = game.unit.attribute
local default_resources = {}
for _, data in ipairs(XLS["货币资源配置"]) do
  if data.create_default or true then
    default_resources[data.name] = 0
  end
end

function game.get_resource_list()
  local list = {}
  for key, value in util.sortPairs(default_resources) do
    table.insert(list, key)
  end
  return list
end

local mt = game.player.__index
local resources = {}

function mt:init_resource()
  resources[self] = util.SafeVar.create(default_resources)
end

function mt:add_resource(resource_type, num, where,js,f)
  if not resources[self] then
    self:init_resource()
  end
  local cur = resources[self][resource_type]
  if not cur then
    log.warn("不存在的资源类型" .. resource_type)
    return false
  end
  local atr = "获取资源"
  if js then
    atr = "击杀获取资源"
  end
  local data = {resource_type = resource_type, num = num,flag = f}
  if self:event_dispatch("玩家-即将"..atr, self, data) then
    return false
  end
  self:event_notify("玩家-"..atr, self, data)
  num = data.num
  resources[self][resource_type] = cur + num
  
  if not where then
    return true
  end
  local x, y = where:get_point():get()
  local z = where:get_point():getZ()
  local position = game.point(x - 30, y, z + 30)
  game.instance:event_notify("UI飘字", {
    type = "获取资源",
    resource_type = resource_type,
    num = num,
    point = where:get_point(),
    player1 = self
  })
  return true
end

function mt:set_resource(resource_type, num)
  if not resources[self] then
    self:init_resource()
  end
  local cur = resources[self][resource_type]
  if not cur then
    log.warn("不存在的资源类型" .. resource_type)
    return false
  end
  resources[self][resource_type] = num
  return true
end

function mt:cost_resource(resource_type, num)
  if not resources[self] then
    self:init_resource()
  end
  local cur = resources[self][resource_type]
  if not cur then
    log.warn("不存在的资源类型" .. resource_type)
    return false
  end
  if num <= cur then
    resources[self][resource_type] = resources[self][resource_type] - num
    self:event_notify("玩家-消耗资源", self, {resource_type = resource_type, num = num})
    return true
  else
    return false
  end
end

function mt:get_resource(resource_type)
  if not resources[self] then
    self:init_resource()
  end
  local cur = resources[self][resource_type]
  if not cur then
    log.warn("不存在的资源类型" .. resource_type)
    return 0
  end
  return cur
end

local mt = game.unit.__index

function mt:add_resource(resource_type, num, where,js)
  if where == nil then
    where = self:get_point()
  end
  return self:get_controller():add_resource(resource_type, num, where,js)
end

function mt:set_resource(resource_type, num)
  return self:get_controller():set_resource(resource_type, num)
end

function mt:cost_resource(resource_type, num)
  return self:get_controller():cost_resource(resource_type, num)
end

function mt:get_resource(resource_type)
  return self:get_controller():get_resource(resource_type)
end

function game.is_resource_name(name)
  return not not default_resources[name or ""]
end

function game.get_resource_art(name)
  local data = XLS["货币资源配置Byname"][name]
  if data then
    return data.art
  end
  return ""
end

function game.get_resource_tip(name)
  local data = XLS["货币资源配置Byname"][name]
  if data then
    return data.tip
  end
  return nil
end
function game.get_resource_in_bag(name)
  local data = XLS["货币资源配置Byname"][name]
  if data then
    return data.create_default
  end
  return nil
end
