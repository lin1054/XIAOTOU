
local pluginsList = {
  "定期清理内存",
  "热更新",
  "unicode",
  "file",
  "异步检测",
  "msgbox"
}
Plugins = {}
for k, v in ipairs(pluginsList) do
  local res, info = pcall(function()
    local f = require("plugins." .. v)
    if type(f) == "function" then
      local res, info = xpcall(f, error_handle, Plugins)
      if res and info == true then
        print("[√]插件:" .. v .. "")
      else
        print("[×]插件:" .. v .. " [" .. tostring(info) .. "]")
      end
    else
      print("[√]插件:" .. v .. " [未返回初始化函数]")
    end
  end)
  if not res then
    print("[×]插件:" .. v .. " [" .. tostring(info) .. "]")
  end
end
