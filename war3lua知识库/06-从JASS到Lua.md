# 06　从 JASS 到 Lua

想查进图后为什么没有出现界面，按顺序确认以下入口。

1. [war3map.j](../project/map/war3map.j) 的原生初始化通过 `exec-lua:plugin_main` 让游戏插件进入 Lua。
2. [plugin_main.lua](../project/map/plugin_main.lua) 加载 `jass.common`、`jass.japi`、`jass.storm` 等接口，使用 [path.lua](../project/map/path.lua) 的包内搜索规则，再执行 `require("script")`。
3. [script/init.lua](../project/map/script/init.lua) 准备运行时，加载 `initxlsx`、基础库、`game`、`ui`、`界面`、`系统` 等模块，随后执行 `WorkAfterRequire` 中登记的回调。
4. [系统/init.lua](../project/map/script/系统/init.lua) 在回调中装配机制、关卡，调用 `require('game.map.thief').start()`。从 [engine.lua](../project/map/script/game/map/thief/engine.lua) 追踪开局和玩家状态。

`require('game.map.thief')` 会按模块路径查找文件或目录里的 `init.lua`。新增 Lua 文件后，必须从现有入口引入才会执行。

**Git 版只加载包内 Lua。** 本地保存后重新打包并开新局。看到旧界面时先查实际载入的地图，确认包内文件与源码一致。
