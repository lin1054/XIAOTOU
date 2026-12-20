
local sort_f = function(a, b)
  local first, second = a[1], b[1]
  local t1, t2 = type(first), type(second)
  if t1 == "number" and t2 == "string" then
    return true
  elseif t1 == "string" and t2 == "number" then
    return false
  elseif t1 == "number" and t2 == "number" then
    return a[1] < b[1]
  end
  return tostring(a[1]) < tostring(b[1])
end
return function(t)
  local mt, func
  local sort = {}
  for k, v in pairs(t) do
    sort[#sort + 1] = {k, v}
  end
  table.sort(sort, sort_f)
  local n = 1
  return function()
    local v = sort[n]
    if not v then
      return
    end
    n = n + 1
    return v[1], v[2]
  end
end
