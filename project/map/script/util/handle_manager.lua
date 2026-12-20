class.handle_manager = {
  create = function()
    local object = {
      top = 1,
      stack = {},
      map = {},
      id_table = {},
      __index = class.handle_manager
    }
    setmetatable(object, object)
    return object
  end,
  destroy = function(self)
  end,
  allocate = function(self)
    local _id = self.top
    local stack = self.stack
    if #stack == 0 then
      _id = self.top
      self.top = self.top + 1
    else
      _id = stack[#stack]
      table.remove(stack, #stack)
      self.map[_id] = nil
    end
    self.id_table[_id] = 1
    return _id
  end,
  free = function(self, _id)
    if self.id_table[_id] == nil and self.map[_id] ~= nil then
      print("重复回收", _id, debug.traceback())
    elseif self.id_table[_id] == nil then
      print("非法回收", _id, debug.traceback())
    end
    if self.map[_id] == nil and self.id_table[_id] ~= nil then
      self.map[_id] = 1
      self.id_table[_id] = nil
      table.insert(self.stack, _id)
    end
  end
}
return class.handle_manager
