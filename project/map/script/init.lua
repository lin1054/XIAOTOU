game = {}
game.instance = {}
game.call_stack = {}
local runtime = require("jass.runtime")
storm = require("jass.storm")
japi = require("jass.japi")
jass = require("jass.common")
dbg = require("jass.debug")
runtime.error_handle = error_handle
runtime.handle_level = 0
runtime.sleep = false
MAP_NAME = "NewGame"
S = setmetatable({}, {
    __index = function(self, key)
        log.warn("字符串缺失", key)
        return key
    end,
    __call = function(self, key, arg, ...)
        local s = self[key or ""]
        if arg then
            return s:format(arg, ...)
        end
        return s
    end
})
game.config = {}
function string.split(str, p)
    local rt = {}
    for w in str:gmatch('[^]' .. p .. ']+') do
        table.insert(rt, w)
    end
    return rt
end
xpcall(function()
    WorkAfterRequire = {}
    print("开始加载基础框架")
    game.config.debug = true
    require("initxlsx")

    require("base")
    print("------------base------------")
    require("util")
    print("------------util------------")
    print("框架载入完毕，开始载入game类")
    require("game")
    print("------------game------------")

    require("ui")
    print("------------ui------------")
    require '界面'
    print("------------界面------------")
   require '系统'
    print("------------界面------------")
    require("plugins")
    print("------------plugins------------")
    require 'data'
    print("------------data------------")

    require("lightGodJapi")
     print("------------lightGodJapi------------")
    --     require 'MyServer' ({
    --     ['IP'] = "127.0.0.1:10006",
    --     ['CelebList'] = {
    --         --排行榜配置
    --         {
    --             name = "test",
    --             min = 1,
    --             max = 100,
    --         },
    --     }
    -- })
    for _, f in ipairs(WorkAfterRequire) do
        f()
    end
end, error_handle)
local japi = require 'jass.japi'

local GetWindowWidth = japi.GetWindowWidth
local GetWindowHeight = japi.GetWindowHeight
local IsWindowMode = japi.IsWindowMode
local SetWindowSize = japi.SetWindowSize
