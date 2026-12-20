// Real local checks only: this script never calls build_map or launch_game.
import assert from 'node:assert/strict';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Client } from '@modelcontextprotocol/client';
import { StdioClientTransport } from '@modelcontextprotocol/client/stdio';

const serviceDir = path.dirname(fileURLToPath(import.meta.url));
const client = new Client({ name: 'xiaotou-smoke', version: '1.0.0' }, { versionNegotiation: { mode: 'auto' } });
const transport = new StdioClientTransport({
  command: process.execPath, args: [path.join(serviceDir, 'server.mjs')], cwd: serviceDir,
  env: { XIAOTOU_PROJECT_ROOT: process.env.XIAOTOU_PROJECT_ROOT || '' }, stderr: 'pipe',
});
const allowed = new Set(['read_project_doc', 'project_status', 'check_paths', 'list_tests', 'read_runtime_log', 'run_tests']);
const protocolErrors = [];
let stderr = '';
client.onerror = error => protocolErrors.push(error.message);
transport.stderr?.on('data', chunk => { stderr = (stderr + chunk.toString()).slice(-4096); });

async function call(name, args = {}) {
  assert.ok(allowed.has(name), `Smoke must not invoke ${name}`);
  if (name === 'run_tests') assert.deepEqual(args, { tests: ['shop-empty-button'] });
  const result = await client.callTool({ name, arguments: args }, { timeout: 90_000 });
  assert.notEqual(result.isError, true, `${name}: ${JSON.stringify(result.content)}`);
  return JSON.parse(result.content.filter(block => block.type === 'text').map(block => block.text).join(''));
}

try {
  await client.connect(transport, { timeout: 15_000 });
  assert.equal(client.getProtocolEra(), 'modern');
  assert.equal(client.getNegotiatedProtocolVersion(), '2026-07-28');
  const index = await call('read_project_doc', { document: 'index' });
  assert.ok(index.text.length > 0);
  const status = await call('project_status');
  assert.equal(typeof status.projectRoot, 'string');
  assert.equal(path.relative(status.projectRoot, index.path), '项目模块内容索引.md');
  assert.equal(typeof status.map.exists, 'boolean');
  assert.ok(status.tools && typeof status.tools === 'object');
  assert.ok(status.tools.w2l?.exists, '请先运行仓库根目录的首次配置.cmd，选择测试和打包以配置 W2L。');
  const fullCheck = !!(status.tools.warcraft?.path && status.tools.launcher?.path);
  if (fullCheck) {
    const checked = await call('check_paths');
    assert.equal(checked.exitCode, 0);
    assert.equal(checked.timedOut, false);
  }
  const listed = await call('list_tests');
  assert.equal(listed.count, listed.tests.length);
  assert.ok(listed.tests.includes('shop-empty-button'));
  const log = await call('read_runtime_log', { lines: 30 });
  assert.equal(typeof log.found, 'boolean');
  if (log.found) {
    assert.ok(Array.isArray(log.lines) && log.lines.length <= 30);
    assert.equal(typeof log.errorCountInScannedTail, 'number');
  }
  const tested = await call('run_tests', { tests: ['shop-empty-button'] });
  assert.deepEqual(tested.tests, ['shop-empty-button']);
  assert.equal(tested.results.length, 1);
  assert.equal(tested.results[0].exitCode, 0);
  assert.match(tested.results[0].stdout, /PASS:/);
  assert.deepEqual(protocolErrors, [], `Protocol/stdout errors; stderr tail: ${stderr}`);
  console.log(JSON.stringify({
    status: 'passed', protocolVersion: client.getNegotiatedProtocolVersion(), projectRoot: status.projectRoot,
    pathsChecked: fullCheck, toolsExist: Object.fromEntries(Object.entries(status.tools).map(([name, tool]) => [name, tool.exists])),
    testCount: listed.count, testsRun: tested.tests,
    runtimeLog: { found: log.found, path: log.path, returnedLines: log.lines?.length, errorCountInScannedTail: log.errorCountInScannedTail },
    processQueryError: status.processQueryError || null, stdoutProtocolErrors: protocolErrors,
    builtMap: false, launchedGame: false,
  }, null, 2));
} catch (error) {
  console.error(`MCP smoke failed: ${error.message}`);
  if (stderr) console.error(stderr);
  process.exitCode = 1;
} finally {
  await client.close();
}
