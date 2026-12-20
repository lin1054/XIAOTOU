
local cache = require("util.model_info_pre")
--创建frame用于加载模型缓存
local frame = japi.FrameAddModel(japi.GetGameUI())
japi.FrameSetAbsolutePoint(frame, 0, -1, -1)
japi.FrameSetSize(frame, 0.001, 0.001)
japi.FrameSetModel2(frame, ".mdx", 0)
japi.FrameShow(frame, false)
local table_size = function(t)
  local i = 0
  for _, _ in pairs(t) do
    i = i + 1
  end
  return i
end
if type(cache) ~= "table" then
  print("model_info_pre返回错误1", cache, type(cache))
  cache = {}
  local code = storm.load("script\\util\\model_info_pre.lua") or ""
  local f, err = load(code)
  if f then
    cache = f()
  end
  if type(cache) ~= "table" then
    print("model_info_pre返回错误2", cache, type(cache), err)
    cache = {}
  else
    print("缓存模型数:" .. table_size(cache))
  end
else
  print("缓存模型数:" .. table_size(cache))
end
--返回模型信息  模型路径  是否不使用缓存
return function(path, no_cache)
  path = path:lower() --查询是否已有请求的模型信息 如果有，并且没有设置no_cache，则直接返回缓存的信息
  if not no_cache and cache[path] then
    return cache[path]
  end
  --如果缓存中没有直接匹配的模型路径，函数还会尝试去除路径末尾的'l'或'x'（可能代表不同版本的模型文件）后再进行查找
  if not no_cache and cache[path:gsub("l$", "x")] then
    return cache[path:gsub("l$", "x")]
  end
  if not no_cache and cache[path:gsub("x$", "l")] then
    return cache[path:gsub("x$", "l")]
  end
  --如果缓存中没有找到模型信息，并且没有设置no_cache，则会记录一条警告日志
  if not no_cache then
    log.debug("[warn]未缓存的模型 正在加入缓存中", path)
  end
  --使用UI框架加载指定的模型，并获取该模型的所有动画信息。
  --将获取的动画信息（包括动画名称、ID、时间和一个基于动画名称（去除非字母字符并小写化）的快捷引用）添加到模型中
  local info = {path = path}
  cache[path] = info
  japi.FrameSetModel2(frame, path, 0)
  local count = japi.FrameGetModelAnimationCount(frame)
  if 0 < count then
    for i = 0, count - 1 do
      local name, time = string.trim(japi.FrameGetModelAnimationName(frame, i)), japi.FrameGetModelAnimationTime(frame, i)
      local sort_name = name:match("^(%g*)") or ""
      sort_name = sort_name:lower()
      local data = {
        short_name = sort_name,
        id = i,
        name = name,
        time = time
      }
      table.insert(info, data)
      if not info[sort_name] then
        info[sort_name] = data
      end
    end
  end
  return info
end
