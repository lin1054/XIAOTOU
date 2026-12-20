
XLS = require("xlsx")

package.loaded.xlsx = nil
XLS:init()

-- local lni = require("lni-loader")
XLS.init = nil
collectgarbage("collect")
if XLS["游戏全局配置"] then
    local split = function(str, p)
      local rt = {}
      str:gsub("[^" .. p .. "]+", function(w)
        table.insert(rt, w)
      end)
      return rt
    end
    for index, value in ipairs(XLS["游戏全局配置"]) do
      local v = value["字段值"]
      if value["数组分割符"] and #value["数组分割符"] > 0 then
        v = split(v, value["数组分割符"]) or {}
        if value["是否为数字"] then
          for i, var in ipairs(v) do
            var = tonumber(var)
            if not var then
              print("***配置文件错误:游戏全局配置:" .. value["字段名"] .. "的第" .. i .. "个值不是数字")
            end
            v[i] = var
          end
        else
          for index, value in ipairs(v) do
            if value ~= "" then
              v[value] = true
            end
          end
        end
      elseif value["是否为数字"] then
        v = tonumber(v)
        if not v then
          print("***配置文件错误:游戏全局配置:" .. value["字段名"] .. "不是数字")
        end
      end
      game.config[value["字段名"]] = v
    end
    if game.config["游戏版本号"] then
      local version = game.config["游戏版本号"]
      print("版本号", version)
      if version:match("^%d+%.%d+%.%d+$") then
        local vn = split(version, ".")
        local v = tonumber(vn[1]) * 10000 + tonumber(vn[2]) * 1000 + tonumber(vn[3])
        game.config["游戏版本号"] = v
      end
    end
  end
  