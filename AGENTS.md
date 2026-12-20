# 项目开发入口

实际工程在 [project](project/)，先阅读 [模块索引](project/项目模块内容索引.md)。路径由 `scripts/local-tools.json` 选择。变更工程结构、入口和数据流时同步更新索引。

日常在仓库根目录执行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/production.ps1 -Action Quick`。完整验收用 Release，开发试玩用 Play。具体入口见 [说明](README.md)。成品只读取包内脚本，改动必须重新打包。
