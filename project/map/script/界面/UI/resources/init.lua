
ui.resources = {}
local file_list = {
  "资源栏",
  "控制台",
}
local file_list2 = {
  ['资源栏'] = require("界面.UI.resources.资源栏"),
  ['控制台'] = require("界面.UI.resources.控制台"),
}
local function resize(tbl, parent)
  for key, value in pairs(tbl) do
    if type(value) == "table" then
      resize(value, tbl)
    elseif (key == "w" or key == "pw") and not tbl._dont_resize_scale then
      tbl[key] = value / ui.scalew
    elseif (key == "h" or key == "ph") and not tbl._dont_resize_scale then
      tbl[key] = value / ui.scaleh
    end
  end
end

--此处迎合静态加密稍微迭代了一下
for _, k in ipairs(file_list) do
  local flag, ret = xpcall(function (...)
    return file_list2[k]
  end, error_handle)  -- 使用 xpcall 处理错误
  if flag then
    print("模块内容:", ret)
    resize(ret)
    ui.resources[k] = function(name)  -- 提取模块名称
      local data = ret[name] or {}
      return function(info)
        info = info or {}
        for index, value in pairs(data) do
          if info[index] == nil then
            info[index] = type(value) == "table" and table.clone(value) or value
          end
        end
        return info
      end
    end
  else
    print("界面UI加载错误: " .. k)  -- 处理加载错误
  end
end
