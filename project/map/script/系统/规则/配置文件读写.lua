
local instances = {}
local mt = {}
mt.__index = mt
local save_json_file = function(name, data)
  local is_global = data.__is_global
  local file_name = data.__file_name or util.mapPath("config", name .. (is_global and "" or "-" .. game.player.self:get_name()) .. ".json")
  data = util.json.encode(data)
  storm.save(file_name, data)
end

function mt:save()
  local name = instances[self]
  save_json_file(name, self)
end

function game.load_json_file(name, is_global)
  if instances[name] then
    return instances[name]
  end
  local file_name = util.mapPath("config", name .. (is_global and "" or "-" .. game.player.self:get_name()) .. ".json")
  local data = storm.load(file_name) or ""
  local flag, ret = false, {__file_name = file_name, __is_global = is_global}
  if #data == 0 then
    setmetatable(ret, mt)
    instances[name] = ret
    instances[ret] = name
    return ret
  else
    flag, ret = pcall(util.json.decode, data)
    if not flag then
      log.warn(S("配置文件加载失败", file_name))
      ret = {__file_name = file_name, __is_global = is_global}
    end
    if not ret.__file_name then
      ret.__file_name = file_name
    end
    if not ret.__is_global and is_global then
      ret.__is_global = is_global
    end
    setmetatable(ret, mt)
    instances[name] = ret
    instances[ret] = name
    return ret
  end
end
