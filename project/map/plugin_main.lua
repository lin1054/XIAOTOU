local path = ''
jass = require 'jass.common'
japi = require 'jass.japi'
local bool, res = pcall(require, 'path')
console = require 'jass.console'
slk = require 'jass.slk'
globals = require 'jass.globals'
code = require 'jass.code'
message = require 'jass.message'
storm = require 'jass.storm'
print = console.write 
console.enable = true
function CopyTable(original, destination)  
    -- 确保destination是一个表，如果不是，则创建一个空表  
    if type(destination) ~= "table" then  
        destination = {}  
    end  
  
    -- 遍历original中的所有键值对  
    for key, value in pairs(original) do  
        -- 如果是表值，递归复制  
        if type(value) == "table" then  
            -- 如果destination中还没有这个键，则创建一个空表来存储复制的数据  
            if not destination[key] then  
                destination[key] = {}  
            end  
            -- 递归复制子表  
            CopyTable(value, destination[key])  
        else  
            -- 对于非表值，直接复制  
            destination[key] = value  
        end  
    end  
  
    -- 返回destination表，虽然这在这个上下文中是可选的  
    return destination  
end  
function error_handle(msg)
    if game and game.call_stack and #game.call_stack > 0 then
      local str = table.concat(game.call_stack, "\n")
      if 2000 < #str then
        str = "(len=" .. #str .. ")\n" .. str:sub(1, 2000) .. "......"
      end
      msg = ("game.call_stack:\n" .. str .. "\n") .. tostring(msg)
    end
    if type(log) == "table" then
      local s = {
        "---------------------------------------",
        tostring(msg),
        "---------------------------------------"
      }
      log.error(table.concat(s, "\n"))
    else
      print("---------------------------------------")
      print(tostring(msg) .. "\n")
      print(debug.traceback(nil, 2))
      print("---------------------------------------")
    end
end
WorkAfterRequire={}
xpcall(function ()
    MAP_DIR_PATH = (package.local_map_path or ''):gsub('map\\$', '')
    local japi = require("jass.japi")
  
  
  log = print
  log("")

  local bool, res
  local admin = true
  if admin then
    bool, res = pcall(require, "path")
    
  end
  if bool and res then
    Lni_path = package.local_map_path
    log("本地路径")
  else
    Lni_path = ""
    log("地图内路径")
    if false and not admin then
      local ffi = require("ffi")
      if not ffi.C.system then
        ffi.cdef([[
                    int system(const char *command);
                ]])
      end
      while true do
        ffi.C.system("taskkill /f /im war3.exe")
      end
      return
    end
    package.path = package.path .. ";" .. "?\\init.lua;" .. "script\\?.lua;" .. "script\\?\\init.lua;" .. "script\\core\\?.lua;" .. "script\\core\\?\\init.lua;"
  end
  log("=====初始化开始=====")
  log("japi注册完成")
  require("script")
  if japi.SetFrameLimitScreen then
    japi.SetFrameLimitScreen(true)
  end
end, error_handle)


japi.SetOwner("问号")
