

function extends(...)
  local parents = {
    ...
  }
  local count = select("#", ...)
  return function(child_class)
    local parent_class = parents[1]
    local tbl = {}
    local mt = getmetatable(parent_class)
    if mt ~= nil then
      tbl.__tostring = mt.__tostring
      tbl.__call = mt.__call
    end
    if count == 1 then
      tbl.__index = parent_class
    else
      function tbl:__index(key)
        for i = 1, count do
          local v = parents[i]
          
          if v and v[key] then
            return v[key]
          end
        end
      end
    end
    setmetatable(child_class, tbl)
    return child_class
  end
end

class = {
  __newindex = function(self, name, value)
    if not rawget(value, "create") then
      function value.create(...)
        return value.new(nil, ...)
      end
    end
    if not rawget(value, "add_child") then
      function value.add_child(...)
        return value.new(...)
      end
    end
    if not rawget(value, "get_instance") then
      function value.get_instance()
        local instance = value.instance
        
        if instance == nil then
          instance = value.create()
          value.instance = instance
        end
        return instance
      end
    end
    rawset(self, name, value)
    if class.panel and not class.panel["add_" .. name] then
      class.panel["add_" .. name] = function(parent, ...)
        return parent:add(value, ...)
      end
    end
  end
}
setmetatable(class, class)
