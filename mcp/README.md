# 小偷地图 MCP

这是可选的开发工具。地图本身和工作区的[制作脚本](../scripts/production.ps1)不依赖 MCP。建议先在本机使用 stdio，它不需要启动 HTTP 服务。

## 首次连接

使用 Windows 和 Node.js 20 或更高版本。在仓库的 `mcp` 目录打开 PowerShell，运行以下命令。

```powershell
npm ci --ignore-scripts
npm test
npm run config
```

测试使用临时目录和本机回环端口，不会打包、启动游戏或申请公网地址。`npm run config` 生成只适用于当前电脑的 `client-config.json`。将该文件中的 `xiaotou-project` 条目合并到支持 `mcpServers` 的客户端中，然后重启连接。移动仓库或更换 Node.js 路径后重新生成此文件。

本机服务通过 [scripts/local-tools.json](../scripts/local-tools.json) 选择 [project](../project) 目录。HTTP 和临时分享默认也指向 `../project`。显式指定的 `XIAOTOU_PROJECT_ROOT` 优先级更高。换电脑后若仍连接旧目录，请检查此变量。为了避免误改其他地图，`run_production` 要求服务和制作脚本使用同一个工程。

要运行地图相关命令，先按[仓库说明](../README.md)运行根目录的 `首次配置.cmd`，至少选择测试和打包，生成工程的 `tools/local-tools.json`。再在此目录运行 `npm run smoke`，确认能读取模块索引、检查工具并执行一项 Lua 测试。已配置魔兽时还会读取最近的游戏日志。此命令不会打包或启动游戏。

## 用助手制作地图

本机的 `run_production` 使用与[制作台](../制作台使用说明.md)相同的流程。

| 目标 | 工具参数 | 执行结果 |
| --- | --- | --- |
| 看看改了什么 | `{"action":"Plan"}` | 只读预览，结果在 `stdout` |
| 检查改动 | `{}` | 默认 Quick，根据变化选组 |
| 单独检查装备 | `{"action":"Quick","scope":"gear"}` | 验证装备逻辑 |
| 全量测试 | `{"action":"Verify"}` | 不打包 |
| 导出并打包 | `{"action":"Build","exportFlow":true}` | 快验后更新测试地图 |
| 试玩 | `{"action":"Play"}` | 快验通过后按需打包并请求启动 |
| 完整交付 | `{"action":"Release"}` | 全测、打包、验包，不上传地图 |

Plan、Quick、Build 和 Play 支持 `scope`，可选 `auto`、`core`、`flow`、`gear`、`skill`、`ui`、`combat`、`profile`、`all`。除 Plan 外，制作流程会按需导出配置，`exportFlow: true` 可强制导出。查看 `summary` 获取测试数量、步骤耗时和日志位置。Play 发现魔兽已运行时会停止。地图输入未变且成品校验通过时，Play 复用上次的包，返回 `summary.reusedMap: true`。启动请求提交后仍需确认实机载入。

## 其他工具

本机共 9 个工具，远程连接只提供下表 8 个工具。

| 名称 | 用途 |
| --- | --- |
| `read_project_doc` | 读取固定文档，查改代码前先读 `{"document":"index"}` |
| `project_status` | 查看工程、工具、进程和上次打包、启动记录 |
| `check_paths` | 检查全部工具和输入路径，需配置 W2L、启动器和魔兽 |
| `list_tests` | 查询可执行的 Lua 测试 |
| `run_tests` | 缺省运行 5 项，也可传 `{"tests":["shop-empty-button"]}` 或 `{"all":true}` |
| `build_map` | 直接打包并替换本地测试地图 |
| `launch_game` | 默认启动现有地图，传 `{"skipBuild":false}` 时先打包 |
| `read_runtime_log` | 读取最新日志尾部，支持 `lines`、`onlyErrors`、`contains` |

3 个资源分别是 `xiaotou://project/index`、`xiaotou://project/operations`、`xiaotou://project/gameplay`，对应模块索引、打包说明和当前玩法。本机还可用 `read_project_doc` 读取 [知识库目录](../war3lua知识库/README.md)，传 `{"document":"handbook"}` 查看目录，或用 `handbook-01` 至 `handbook-14` 读取对应章节。单篇最多 64 KiB。远程访问不开放知识库。

工作区制作脚本和 MCP 共用工程内的 `.vscode/mcp-operation.lock`。生产、打包和全测最长各 300 秒，建议本机客户端超时至少 360 秒。中断连接后先检查进程和日志，避免重复运行。不要移除仍在使用的锁。

## 远程协作与提交

按需选择[临时分享](一键分享说明.md)或[加密 VPN 连接](远程连接说明.md)。只有主动开启分享才需要相应服务。连接者可在你的电脑上打包和启动游戏，请只授权可信人员。

仓库只保留源码、测试、锁定依赖清单和配置示例。`node_modules/`、`bin/`、`.secrets/`、`client-config.json`、`remote-settings.json` 和分享配置由本机生成，已加入忽略规则。请勿强制提交它们。
