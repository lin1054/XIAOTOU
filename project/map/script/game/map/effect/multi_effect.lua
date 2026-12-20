
local meff = {}
local mt = {}
setmetatable(meff, meff)
meff.__index = mt
mt.list = nil
mt.removed = false

function mt:__tostring()
  return self:get_name()
end

function mt:get_name()
  local s = ("多重特效[%s] "):format(self.name or "未命名")
  for index, value in ipairs(self.list) do
    s = s .. tostring(value) .. "  "
  end
  return s
end

function mt:set_point(...)
  for index, value in ipairs(self.list) do
    value:set_point(...)
  end
end

function mt:get_point()
  self = self.list[1]
  return self:get_point()
end

function mt:set_high(...)
  for index, value in ipairs(self.list) do
    value:set_height(...)
  end
end

function mt:get_high(...)
  self = self.list[1]
  return self:get_height(...)
end

function mt:add_high(...)
  for index, value in ipairs(self.list) do
    value:add_high(...)
  end
end

function mt:set_height(...)
  for index, value in ipairs(self.list) do
    value:set_height(...)
  end
end

function mt:get_height(...)
  self = self.list[1]
  return self:get_height(...)
end

function mt:set_rotate(...)
  for index, value in ipairs(self.list) do
    value:set_rotate(...)
  end
end

function mt:set_rotate_world(...)
  for index, value in ipairs(self.list) do
    value:set_rotate_world(...)
  end
end

function mt:set_animation(...)
  for index, value in ipairs(self.list) do
    value:set_animation(...)
  end
end

function mt:setColor(...)
  for index, value in ipairs(self.list) do
    value:setColor(...)
  end
end

function mt:set_color_2(...)
  for index, value in ipairs(self.list) do
    value:set_color_2(...)
  end
end

function mt:setAlpha(...)
  for index, value in ipairs(self.list) do
    value:setAlpha(...)
  end
end

function mt:getAlpha(...)
  self = self.list[1]
  return self:getAlpha(...)
end

function mt:add_rotate(...)
  for index, value in ipairs(self.list) do
    value:add_rotate(...)
  end
end

function mt:set_rotate_ex(...)
  for index, value in ipairs(self.list) do
    value:set_rotate_ex(...)
  end
end

function mt:set_size(...)
  for index, value in ipairs(self.list) do
    value:set_rotate_ex(...)
  end
end

function mt:set_facing(...)
  for index, value in ipairs(self.list) do
    value:set_facing(...)
  end
end

function mt:get_facing(...)
  self = self.list[1]
  return self:get_facing(...)
end

function mt:set_speed(...)
  for index, value in ipairs(self.list) do
    value:set_speed(...)
  end
end

function mt:add_scale(...)
  for index, value in ipairs(self.list) do
    value:add_scale(...)
  end
end

function mt:set_scale(...)
  for index, value in ipairs(self.list) do
    value:set_scale(...)
  end
end

function mt:set_time(time)
  game.wait_path("script\\game\\map\\effect\\multi_effect.lua:156")(time * 1000, function()
    self:remove()
  end)
end

function mt:kill()
  self:remove()
end

function mt:set_position(...)
  local f = true
  for index, value in ipairs(self.list) do
    f = f and value:set_position(...)
  end
  return f
end

function mt:is_alive()
  if self.removed then
    return false
  end
  return true
end

function mt:is_pause_mover()
  return false
end

function mt:remove(...)
  if self.removed then
    return
  end
  self.removed = true
  for index, value in ipairs(self.list) do
    value:remove(...)
  end
end

function game.multi_effect(data)
  if data.name and not data._loaded_data then
    if game.data.effect[data.name] then
      for k, v in pairs(game.data.effect[data.name]) do
        if data[k] == nil then
          data[k] = type(v) == "table" and table.clone(v) or v
        end
      end
    else
      log.warn("特效物编不存在:" .. data.name)
      data.model = data.model or ""
      data.time = 1
    end
  end
  if data.enable == false then
    return
  end
  if not data.eff_list then
    return
  end
  local effect = setmetatable({
    list = {}
  }, {
    __index = meff,
    __tostring = mt.__tostring
  })
  for index, value in ipairs(data.eff_list) do
    local tempdata = {
      name = value,
      follow = data.follow,
      area = data.area,
      point = data.point
    }
    if data.inherit_args then
      for k, v in pairs(data.inherit_args) do
        tempdata[k] = v
      end
    end
    effect.list[index] = game.effect_ex(tempdata)
  end
  return effect
end

return meff
