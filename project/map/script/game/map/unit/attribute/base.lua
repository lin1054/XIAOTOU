
local jass = require("jass.common")
local japi = require("jass.japi")

--local move = require("game.core.move")
local slk = require("jass.slk")

local unpack = unpack or table.unpack
local oldSetUnitState = japi.SetUnitState
local oldGetUnitState = japi.GetUnitState
--封装设置单位属性
function japi.SetUnitState(handle, id, num)
  if type(id) == "number" then
    id = jass.ConvertUnitState(id)
  end
  return oldSetUnitState(handle, id, num)
end
--封装获取单位属性
function japi.GetUnitState(handle, id)
  if type(id) == "number" then
    id = jass.ConvertUnitState(id)
  end
  return oldGetUnitState(handle, id)
end

local math = math
local string_gsub = string.gsub
local unit = game.unit
local mt = unit.__index
local attribute = {}
local namemap = {}
local read_namemap = {}
local attr
attr = {
  attribute_list = attribute,
  --创建新属性，包括处理属性的模式、是否只读、是否使用百分比等配置
  create = function(name, data)
    data = data or {}
    if not data.mode then
      data.mode = "Simple"
    end
    if data.mode == "Simple" then
      data.no_cache = true
    end
    if attribute[name] then
      log.error("重复创建属性", name)
    end
    attribute[name] = data
    if data.usepencent then
      attribute[name .. "%"] = data
    end
    if data.readonly and not data.on_get then
      log.warn("只读属性未设置on_get方法", name)
    end
    if data.alias then
      for index, value in ipairs(data.alias) do
        namemap[value] = name
      end
    end
    -- 读取总值，写入仍保留旧的增量别名，兼容动态属性奖励与移除。
    for _, value in ipairs(data.read_alias or {}) do read_namemap[value] = name end
  end
}
--是否是有效的属性名
function game.is_attribute_name(name)
  return attribute[name or ""] or not not namemap[name] or not not read_namemap[name]
end
--获取当前所有属性名列表
function game.get_attribute_list()
  local list = {}
  for key, value in util.sortPairs(attribute) do
    table.insert(list, key)
  end
  return list
end
function game.get_attribute_list2()
  local list = {}
  for key, value in util.sortPairs(attribute) do
    table.insert(list, {data = value,key = key})
  end
  return list
end
game.unit.attribute = attr
--为单位添加或修改属性值
function mt:add(name, value, source)
  local suc, res

  if self.removed then
    return
  end
  local v = tonumber(value)
  if not v then
    log.warn("属性:add传入了非数字[" .. tostring(value) .. "]属性=[" .. name .. "]来源=[" .. tostring(source) .. "]")
    return
  end
  value = v
  name = namemap[name] or name
  local attr_config = attribute[name]
  --其属性名是否被定义

  if not attr_config then
    log.error("错误的属性名:" .. tostring(name))
    return
  end
  if attr_config.readonly then
    log.error("设置只读属性:" .. tostring(name))
    return
  end
  local v1, v2 = 0, 0
  local origin_name = name
  --检查是否为%来区分是绝对值还是百分比属性
  if name:sub(-1, -1) == "%" then
    v2 = value
    name = name:sub(1, -2)
  else
    v1 = value
  end

  local key1 = name
  local key2 = name .. "%"
  local unit_attr = attr_config.player_attr and self:get_owner()["玩家属性"] or self["属性"]
  --根据属性配置的 player_attr 标志，决定是将属性存储在单位自身，还是存储在所属玩家的属性中
  if not unit_attr then
    if attr_config.player_attr then
      unit_attr = util.SafeVar.create()
      self:get_owner()["玩家属性"] = unit_attr
    else
      unit_attr = (self:is_hero() or self:is_type("首领")) and util.SafeVar.create() or {}
      self["属性"] = unit_attr
    end
  end

  source = source or "未知"
  local data = unit_attr[key1]
  if not data then
    if attr_config.init then
      suc, res = xpcall(attr_config.init, error_handle, self)
    end
    if attr_config.mode == "Simple" then
      unit_attr[key1] = suc and res or 0
      data = unit_attr[key1]
      if attr_config.usepencent then
        unit_attr[key2] = 0
      end
    else
      unit_attr[key1] = {}
      data = unit_attr[key1]
      if suc then
        data[1] = {res, source}
      end
      if attr_config.usepencent then
        unit_attr[key2] = {}
      end
    end
  end
  local f
--on_set和on_add不为空则允许属性在设置和增加时执行额外的逻辑
  if attr_config.on_set then
    suc, res = xpcall(attr_config.on_set, error_handle, self, nil, v1)
    if suc then
      f = res
    end
  end
  if attr_config.on_add then
    suc, res = xpcall(attr_config.on_add, error_handle, self, v1, v2)
    if suc then
      if res then
        v1, v2 = unpack(res)
      else
        v1 = 0
        v2 = 0
      end
    end
  end
  if (not v1 or v1 == 0) and (not v2 or v2 == 0) then
    return
  end
  if v1 and v1 ~= 0 then
    --简单模式  数值累加
    if attr_config.mode == "Simple" then
      unit_attr[key1] = unit_attr[key1] + v1
    else
      --按来源跟踪多个修改，并根据来源合并或移除相应的修改记录
      local newadd = true
      for i = 1, #data do
        if data[i][2] == source then
          data[i][1] = data[i][1] + v1
          if math.abs(data[i][1]) < 1.0E-6 then
            table.remove(data, i)
          end
          newadd = false
          break
        end
      end
      if newadd then
        data[#data + 1] = {v1, source}
      end
    end
  end
  --与上面同理
  if v2 and v2 ~= 0 and attr_config.usepencent then
    if attr_config.mode == "Simple" then
      unit_attr[key2] = unit_attr[key2] + v2
    else
      local data = unit_attr[key2]
      local newadd = true
      for i = 1, #data do
        if data[i][2] == source then
          data[i][1] = data[i][1] + v2
          if math.abs(data[i][1]) < 1.0E-6 then
            table.remove(data, i)
          end
          newadd = false
          break
        end
      end
      if newadd then
        data[#data + 1] = {v2, source}
      end
    end
  end
  --清除属性缓存
  self:_clear_attr_cache(key1)
  --如果有 set 函数配置，则在属性设置完成后调用
  if attr_config.set then
    xpcall(attr_config.set, error_handle, self)
  end
  --若有f函数则在最后运行额外函数f
  if f then
    xpcall(f, error_handle)
  end
end
--缓存名
--防止重复清理的标志集合，用于跟踪已经清理的属性，防止无限递归
--清理知道属性缓存 并处理相关更新
function mt:_clear_attr_cache(name, removed)
  if self.removed then
    return
  end
  name = namemap[name] or name
  local attr_config = attribute[name]
  if not attr_config then
    log.error("错误的属性名:" .. tostring(name))
    return
  end
  removed = removed or {}
  if removed[name] then
    return
  end
  removed[name] = true
  local origin_name = name
  local key1 = name
  local key2 = name .. "%"
  local unit_attr = attr_config.player_attr and self:get_owner()["玩家属性"] or self["属性"]
  if not unit_attr then
    if attr_config.player_attr then
      unit_attr = util.SafeVar.create()
      self:get_owner()["玩家属性"] = unit_attr
    else
      unit_attr = (self:is_hero() or self:is_type("首领")) and util.SafeVar.create() or {}
      self["属性"] = unit_attr
    end
  end
  unit_attr["_cache_" .. key1] = nil
  unit_attr["_cache_" .. key2] = nil
  if attr_config.cascading_updates then
    for i = 1, #attr_config.cascading_updates do
      self:_clear_attr_cache(attr_config.cascading_updates[i])
    end
  end
end
--属性名
--属性值
--修改来源
--设置指定属性的值，覆盖之前的值
function mt:set(name, value, source)
  local suc, res
  if self.removed then
    return
  end
  
  local v = tonumber(value)
  if not v then
    log.warn("属性:add传入了非数字[" .. tostring(value) .. "]属性=[" .. name .. "]来源=[" .. tostring(source) .. "]")
    return
  end
  value = v
  name = namemap[name] or name
  local attr_config = attribute[name]
  if not attr_config then
    log.error("错误的属性名:" .. tostring(name))
    return
  end
  if attr_config.readonly then
    log.error("设置只读属性:" .. tostring(name))
    return
  end
  local origin_name = name
  local key1 = name
  local key2 = name .. "%"
  local unit_attr = attr_config.player_attr and self:get_owner()["玩家属性"] or self["属性"]

  if not unit_attr then
    if attr_config.player_attr then
      unit_attr = util.SafeVar.create()
      self:get_owner()["玩家属性"] = unit_attr
    else
      unit_attr = (self:is_hero() or self:is_type("首领")) and util.SafeVar.create() or {}
      self["属性"] = unit_attr
    end
  end
  source = source or "未知"
  local data = unit_attr[key1]
  if not data then
    if attr_config.init then
      suc, res = xpcall(attr_config.init, error_handle, self)
    end
    if attr_config.mode == "Simple" then
      unit_attr[key1] = suc and res or 0
      data = unit_attr[key1]
      if attr_config.usepencent then
        unit_attr[key2] = 0
      end
    else
      unit_attr[key1] = {}
      data = unit_attr[key1]
      if suc then
        data[1] = {res, source}
      end
      if attr_config.usepencent then
        unit_attr[key2] = {}
      end
    end
  end
  local f
  if attr_config.on_set then
    suc, res = xpcall(attr_config.on_set, error_handle, self)
    if suc then
      f = res
    end
  end
  if attr_config.mode == "Simple" then
    unit_attr[key1] = value
    if attr_config.usepencent then
      unit_attr[key2] = 0
    end
  else
    unit_attr[key1] = {}
    data = unit_attr[key1]
    data[#data + 1] = {value, source}
    if attr_config.usepencent then
      unit_attr[key2] = {}
    end
  end
  self:_clear_attr_cache(key1)
  if attr_config.set then
    xpcall(attr_config.set, error_handle, self)
  end
  if f then
    xpcall(f, error_handle)
  end
end

--获取指定属性的修改来源列表（暂未完工
function mt:get_attr_source(name)
  if self.removed then
    return {}
  end
  local source_list = {}
  return source_list
end

--获取指定属性的配置
function game.get_attr_config(name)
  return attribute[name]
end

--获取指定属性的当前值
function mt:get(name, ...)
  name = read_namemap[name] or namemap[name] or name
  local origin_name = name
  local suc, res
  if self.removed then
    return 0
  end
  local attr_config = attribute[name]
  if not attr_config then
    log.error("错误的属性名:" .. tostring(name))
    return 0
  end
  local freshcache = false
  local source
  local args = {
    ...
  }
  if #args == 1 then
    --刷新缓存
    if args[1] == true then
      freshcache = true
    else
      source = args[1]
    end
  elseif #args == 2 then
    source = args[1]
    freshcache = args[2]
  end
  local type = 0
  if name:sub(-1, -1) == "%" then
    name = name:sub(1, -2)
    type = 1
  end
  local key1 = name
  local key2 = name .. "%"
  local unit_attr = attr_config.player_attr and self:get_owner()["玩家属性"] or self["属性"]
  if not unit_attr then
    if attr_config.player_attr then
      unit_attr = util.SafeVar.create()
      self:get_owner()["玩家属性"] = unit_attr
    else
      unit_attr = (self:is_hero() or self:is_type("首领")) and util.SafeVar.create() or {}
      self["属性"] = unit_attr
    end
  end
  if not source and not freshcache and unit_attr["_cache_" .. origin_name] and not attr_config.no_cache then
    return unit_attr["_cache_" .. origin_name]
  end
  local ret = 0
  local data = unit_attr[key1]
  local datap = unit_attr[key2]
  --根据属性配置的模式（Simple、Sum、Mul、Max 等），计算属性值
  if not data then
    if attr_config.init then
      suc, res = xpcall(attr_config.init, error_handle, self)
    end
    if attr_config.mode == "Simple" then
      unit_attr[key1] = suc and res or 0
      data = unit_attr[key1]
      if attr_config.usepencent then
        unit_attr[key2] = 0
        datap = unit_attr[key2]
      end
    else
      unit_attr[key1] = {}
      data = unit_attr[key1]
      if suc then
        data[1] = {res, source}
      end
      if attr_config.usepencent then
        unit_attr[key2] = {}
        datap = unit_attr[key2]
      end
    end
  end
  if attr_config.mode == "Simple" then
    if type == 0 then
      if attr_config.opposite then
        ret = -data
      else
        ret = data
      end
      if datap then
        ret = ret * (100 + datap) / 100
      end
    elseif type == 1 then
      ret = datap or 0
    end
  elseif type == 0 then
    if source then
      for i = 1, #data do
        if data[i][2] == source then
          return data[i][1]
        end
      end
      return 0
    end
    if attr_config.mode == "Sum" then
      ret = 0
      if attr_config.opposite then
        for i = 1, #data do
          ret = ret - data[i][1]
        end
      else
        for i = 1, #data do
          ret = ret + data[i][1]
        end
      end
    elseif attr_config.mode == "Mul" then
      ret = 1
      if attr_config.opposite then
        for i = 1, #data do
          ret = ret * (1 - data[i][1] / 100)
        end
      else
        for i = 1, #data do
          ret = ret * (1 + data[i][1] / 100)
        end
      end
      ret = ret * 100
    elseif attr_config.mode == "Max" then
      ret = 0
      for i = 1, #data do
        if ret < data[i][1] then
          ret = data[i][1]
        end
      end
      if attr_config.opposite then
        ret = -ret
      end
    end
    if datap and 0 < #datap then
      local v = 1
      for i = 1, #datap do
        v = v + datap[i][1] / 100
      end
      ret = ret * v
    end
  elseif type == 1 then
    if source then
      for i = 1, #datap do
        if datap[i][2] == source then
          return datap[i][1]
        end
      end
      return 0
    end
    if datap and 0 < #datap then
      local v = 1
      for i = 1, #datap do
        v = v + datap[i][1] / 100
      end
      ret = (v - 1) * 100
    end
  end
  if type == 0 then
    if attr_config.min then
      ret = math.max(ret, attr_config.min)
    end
    if attr_config.max then
      ret = math.min(ret, attr_config.max)
    end
  end
  --如果有 on_get 钩子函数，则调用它以允许在获取属性值时进行额外处理
  if attr_config.on_get then
    suc, res = xpcall(attr_config.on_get, error_handle, self, ret)
    if suc then
      if type == 0 then
        if attr_config.min then
          res = math.max(res, attr_config.min)
        end
        if attr_config.max then
          res = math.min(res, attr_config.max)
        end
      end
      unit_attr["_cache_" .. origin_name] = res
      return res
    end
  end
  --将结果进行缓存 以加速读取
  unit_attr["_cache_" .. origin_name] = ret
  return ret
end

--获取原生属性值  名字  来源
function mt:get_attr_native_val(name, source)
  name = namemap[name] or name
  local origin_name = name
  local suc, res
  if self.removed then
    return 0
  end
  local attr_config = attribute[name]
  if not attr_config then
    log.error("错误的属性名:" .. tostring(name))
    return 0
  end
  local type = 0
  if name:sub(-1, -1) == "%" then
    name = name:sub(1, -2)
    type = 1
  end
  local key1 = name
  local key2 = name .. "%"
  local unit_attr = attr_config.player_attr and self:get_owner()["玩家属性"] or self["属性"]
  --判断是玩家属性还是普通属性
  if not unit_attr then
    if attr_config.player_attr then
      unit_attr = util.SafeVar.create()
      self:get_owner()["玩家属性"] = unit_attr
    else
      unit_attr = (self:is_hero() or self:is_type("首领")) and util.SafeVar.create() or {}
      self["属性"] = unit_attr
    end
  end
  local ret = 0
  local data = unit_attr[key1]
  local datap = unit_attr[key2]
  --初始化数据
  if not data then
    if attr_config.init then
      suc, res = xpcall(attr_config.init, error_handle, self)
    end
    if attr_config.mode == "Simple" then
      unit_attr[key1] = suc and res or 0
      data = unit_attr[key1]
      if attr_config.usepencent then
        unit_attr[key2] = 0
      end
    else
      unit_attr[key1] = {}
      data = unit_attr[key1]
      if suc then
        data[1] = {res, source}
      end
      if attr_config.usepencent then
        unit_attr[key2] = {}
        datap = unit_attr[key2]
      end
    end
  end
  --简单模式
  if attr_config.mode == "Simple" then
    if type == 0 then
      if attr_config.opposite then
        ret = -data
      else
        ret = data
      end
    elseif type == 1 then
      ret = datap
    end
  elseif type == 0 then
    if source then
      for i = 1, #data do
        if data[i][2] == source then
          return data[i][1]
        end
      end
      return 0
    end
    --累加
    if attr_config.mode == "Sum" then
      ret = 0
      if attr_config.opposite then
        for i = 1, #data do
          ret = ret - data[i][1]
        end
      else
        for i = 1, #data do
          ret = ret + data[i][1]
        end
      end
      --乘法
    elseif attr_config.mode == "Mul" then
      ret = 1
      if attr_config.opposite then
        for i = 1, #data do
          ret = ret * (1 - data[i][1] / 100)
        end
      else
        for i = 1, #data do
          ret = ret * (1 + data[i][1] / 100)
        end
      end
      ret = ret * 100
      --最大值
    elseif attr_config.mode == "Max" then
      ret = 0
      for i = 1, #data do
        if ret < data[i][1] then
          ret = data[i][1]
        end
      end
      if attr_config.opposite then
        ret = -ret
      end
    end
  elseif type == 1 then
    if source then
      for i = 1, #datap do
        if datap[i][2] == source then
          return datap[i][1]
        end
      end
      return 0
    end
    if datap and 0 < #datap then
      local v = 1
      for i = 1, #datap do
        v = v + datap[i][1] / 100
      end
      ret = (v - 1) * 100
    end
  end
  if type == 0 then
    if attr_config.min then
      ret = math.max(ret, attr_config.min)
    end
    if attr_config.max then
      ret = math.min(ret, attr_config.max)
    end
  end
  return ret
end

--获取玩家属性 与上同理
function game.player.__index:get_attr(name, ...)
  local suc, res
  name = namemap[name] or name
  local origin_name = name
  local attr_config = attribute[name]
  if not attr_config then
    log.error("错误的属性名:" .. tostring(name))
    return 0
  end
  if not attr_config.player_attr then
    log.error("属性不是玩家属性:" .. tostring(name))
    return 0
  end
  local freshcache = false
  local source
  local args = {
    ...
  }
  if #args == 1 then
    if args[1] == true then
      freshcache = true
    else
      source = args[1]
    end
  elseif #args == 2 then
    source = args[1]
    freshcache = args[2]
  end
  local type = 0
  if name:sub(-1, -1) == "%" then
    name = name:sub(1, -2)
    type = 1
  end
  local key1 = name
  local key2 = name .. "%"
  local unit_attr = self["玩家属性"]
  if not unit_attr then
    unit_attr = util.SafeVar.create()
    self["玩家属性"] = unit_attr
  end
  if not source and not freshcache and unit_attr["_cache_" .. origin_name] and not attr_config.no_cache then
    return unit_attr["_cache_" .. origin_name]
  end
  local ret = 0
  local data = unit_attr[key1]
  local datap = unit_attr[key2]
  if not data then
    if attr_config.init then
      suc, res = xpcall(attr_config.init, error_handle, self.hero or self.pet)
    end
    if attr_config.mode == "Simple" then
      unit_attr[key1] = suc and res or 0
      data = unit_attr[key1]
      if attr_config.usepencent then
        unit_attr[key2] = 0
      end
    else
      unit_attr[key1] = {}
      data = unit_attr[key1]
      if suc then
        data[1] = {res, source}
      end
      if attr_config.usepencent then
        unit_attr[key2] = {}
        datap = unit_attr[key2]
      end
    end
  end
  if attr_config.mode == "Simple" then
    if type == 0 then
      if attr_config.opposite then
        ret = -data
      else
        ret = data
      end
      if datap then
        ret = ret * (100 + datap) / 100
      end
    elseif type == 1 then
      ret = datap or 0
    end
  elseif type == 0 then
    if source then
      for i = 1, #data do
        if data[i][2] == source then
          return data[i][1]
        end
      end
      return 0
    end
    if attr_config.mode == "Sum" then
      ret = 0
      if attr_config.opposite then
        for i = 1, #data do
          ret = ret - data[i][1]
        end
      else
        for i = 1, #data do
          ret = ret + data[i][1]
        end
      end
    elseif attr_config.mode == "Mul" then
      ret = 1
      if attr_config.opposite then
        for i = 1, #data do
          ret = ret * (1 - data[i][1] / 100)
        end
      else
        for i = 1, #data do
          ret = ret * (1 + data[i][1] / 100)
        end
      end
      ret = ret * 100
    elseif attr_config.mode == "Max" then
      ret = 0
      for i = 1, #data do
        if ret < data[i][1] then
          ret = data[i][1]
        end
      end
      if attr_config.opposite then
        ret = -ret
      end
    end
    if datap and 0 < #datap then
      local v = 1
      for i = 1, #datap do
        v = v + datap[i][1] / 100
      end
      ret = ret * v
    end
  elseif type == 1 then
    if source then
      for i = 1, #datap do
        if datap[i][2] == source then
          return datap[i][1]
        end
      end
      return 0
    end
    if datap and 0 < #datap then
      local v = 1
      for i = 1, #datap do
        v = v + datap[i][1] / 100
      end
      ret = (v - 1) * 100
    end
  end
  if type == 0 then
    if attr_config.min then
      ret = math.max(ret, attr_config.min)
    end
    if attr_config.max then
      ret = math.min(ret, attr_config.max)
    end
  end
  if attr_config.on_get then
    suc, res = xpcall(attr_config.on_get, error_handle, self.hero or self.pet, ret)
    if suc then
      if type == 0 then
        if attr_config.min then
          res = math.max(res, attr_config.min)
        end
        if attr_config.max then
          res = math.min(res, attr_config.max)
        end
      end
      unit_attr["_cache_" .. origin_name] = res
      return res
    end
  end
  unit_attr["_cache_" .. origin_name] = ret
  return ret
end
--快照对象
local snap = {}
snap.__index = snap
snap.owner = nil
--用于懒加载属性。如果快照中没有请求的属性值，它将通过 owner:get(key) 方法从原始对象中获取并缓存
function snap:get(key)
  if not self[key] then
    self[key] = self.owner:get(key)
  end
  return self[key]
end

local cache_attrs
--获取属性快照
function mt:get_attr_snap()
  if not cache_attrs then
    cache_attrs = {}
    for key, value in pairs(attribute) do
      local attr_config = attribute[key]
      if not attr_config.player_attr then
        cache_attrs[#cache_attrs + 1] = key
      end
    end
  end
  local data = {owner = self}
  local unit_attr = self["属性"]
  for _, key in ipairs(cache_attrs) do
    data[key] = unit_attr["_cache_" .. key] or self:get(key)
  end
  return setmetatable(data, snap)
end
