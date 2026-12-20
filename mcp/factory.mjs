import { McpServer } from '@modelcontextprotocol/server';
import * as z from 'zod/v4';
import { createProject, DOCS, HANDBOOK, productionInput } from './project.mjs';

export function createServer(project = createProject(), { localStdio = false } = {}) {
const server = new McpServer({ name: 'xiaotou-project', version: '1.0.0' });
const empty = z.object({}).strict();
const readOnly = { readOnlyHint: true, destructiveHint: false, openWorldHint: false };
const mutating = { readOnlyHint: false, destructiveHint: false, idempotentHint: false, openWorldHint: false };

function tool(name, description, inputSchema, action, annotations = readOnly) {
  server.registerTool(name, { description, inputSchema, annotations }, async args => {
    try {
      const result = await action(args);
      return { content: [{ type: 'text', text: JSON.stringify(result, null, 2) }] };
    } catch (error) {
      return { isError: true, content: [{ type: 'text', text: JSON.stringify({ error: error.message, details: error.result }, null, 2) }] };
    }
  });
}

tool('project_status', '查看小偷魔兽地图工程路径、工具、地图构建记录及正在运行的魔兽进程。不会打包或启动。', empty, () => project.status());
tool('check_paths', '调用工程 Check 入口，检查 W2L、启动器、魔兽和地图输入路径。只配置打包时可用 project_status 查看 W2L。', empty, () => project.check());
if (localStdio) {
  tool('run_production', '本机地图生产。Plan 只读预览，Quick 快验（默认），Verify 全测，Build 快验并打包，Play 快验并按需打包后启动游戏，Release 全测打包并核对包内文件。Verify 和 Release 不接受 scope。除 Plan 外按需导出流程，exportFlow=true 强制导出。打包会替换测试地图，只有明确要试玩时才用 Play。',
    productionInput, args => project.production(args), { ...mutating, destructiveHint: true });
}
tool('build_map', '调用 W2L 打包入口，刷新区域导出并替换本地测试地图。客户端超时建议至少 360 秒。', empty, () => project.build(), { ...mutating, destructiveHint: true });
tool('launch_game', '启动本地测试地图。默认使用已有地图；skipBuild=false时先打包。若魔兽已运行则拒绝，不关闭当前游戏。成功仅表示启动请求已提交。',
  z.object({ skipBuild: z.boolean().default(true) }).strict(), args => project.launch(args), mutating);
tool('list_tests', '列出tools/test-thief.ps1登记的测试名称及默认5项回归。', empty, () => project.listTests());
tool('run_tests', '运行指定allowlist内Lua测试，缺省运行5项回归；all=true运行既有完整测试。最长300秒，客户端超时至少360秒。测试与打包/启动互斥。',
  z.object({ tests: z.array(z.string().min(1).max(80)).min(1).max(200).optional(), all: z.boolean().default(false) }).strict(), args => project.runTests(args), mutating);
tool('read_runtime_log', '读取配置魔兽目录下最新运行日志尾部，最多128KiB。onlyErrors保留错误及栈上下文，contains是普通文本筛选。错误计数仅针对已扫描尾部。',
  z.object({ lines: z.number().int().min(1).max(500).default(120), onlyErrors: z.boolean().default(false), contains: z.string().max(100).optional() }).strict(), args => project.readLog(args));
const pages = localStdio ? { ...DOCS, ...HANDBOOK } : DOCS;
const guide = localStdio ? '本机还可用 handbook 读知识库目录，handbook-01 至 handbook-14 读取对应章节。' : '';
tool('read_project_doc', '读取固定项目文档，index 为模块索引，operations 为打包启动说明，gameplay 为玩法说明。查改代码前先读 index。' + guide,
  z.object({ document: z.enum(Object.keys(pages)).default('index') }).strict(), args => project.readDoc(args));

for (const document of Object.keys(DOCS)) {
  const uri = `xiaotou://project/${document}`;
  server.registerResource(document, uri, { description: DOCS[document], mimeType: 'text/markdown' }, async () => {
    const result = await project.readDoc({ document });
    return { contents: [{ uri, mimeType: 'text/markdown', text: result.text }] };
  });
}

return server;
}

