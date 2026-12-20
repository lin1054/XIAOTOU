import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import * as fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { createProject, createStdioProject, DOCS } from '../project.mjs';

const TESTS = ['shop-empty-button', 'hero-portrait', 'custom-shop-input', 'selection-queue', 'inventory-ui'];
const success = (stdout = '') => ({ exitCode: 0, signal: null, timedOut: false, stdout, stderr: '', truncated: false });
const deferred = () => {
  let resolve;
  const promise = new Promise(done => { resolve = done; });
  return { promise, resolve };
};

async function fixture(t) {
  const temporary = await fs.mkdtemp(path.join(os.tmpdir(), 'xiaotou-mcp-test-'));
  // Cleanup only the directory this test created directly under the OS temp directory.
  t.after(async () => {
    assert.equal(path.dirname(temporary), path.resolve(os.tmpdir()));
    assert.ok(path.basename(temporary).startsWith('xiaotou-mcp-test-'));
    await fs.rm(temporary, { recursive: true, force: true });
  });
  const root = path.join(temporary, 'project');
  const gameRoot = path.join(temporary, 'game');
  const toolRoot = path.join(temporary, 'tool');
  const map = path.join(root, '.vscode/build/new_SLK.w3x');
  const primaryLogs = path.join(gameRoot, 'NewGame/日志');
  const earlyLogs = path.join(gameRoot, '日志');
  const lua = path.join(toolRoot, 'bin/w3x2lni-lua.exe');
  await Promise.all([
    'tools', '.vscode/tests', '.vscode/logs', '.vscode/build',
  ].map(relative => fs.mkdir(path.join(root, relative), { recursive: true })));
  await Promise.all([
    fs.mkdir(primaryLogs, { recursive: true }),
    fs.mkdir(earlyLogs, { recursive: true }),
    fs.mkdir(path.dirname(lua), { recursive: true }),
    fs.mkdir(path.join(temporary, 'scripts')),
  ]);
  const config = {
    w2l: path.join(toolRoot, 'w2l.exe'),
    launcher: path.join(toolRoot, 'YDWEConfig.exe'),
    warcraft: path.join(gameRoot, 'War3.exe'),
  };
  await Promise.all([
    fs.writeFile(path.join(temporary, 'scripts/local-tools.json'), JSON.stringify({ project: 'project' })),
    fs.writeFile(path.join(temporary, 'scripts/production.ps1'), '# fixture; fake runner only'),
    ...Object.values(config).map(file => fs.writeFile(file, 'ordinary fixture file; never execute')),
    fs.writeFile(lua, 'ordinary fixture file; never execute'),
    fs.writeFile(map, 'fixture map'),
    fs.writeFile(path.join(root, '.w3x'), 'fixture project'),
    fs.writeFile(path.join(root, 'tools/local-tools.json'), JSON.stringify(config)),
    fs.writeFile(path.join(root, 'tools/game.ps1'), '# fixture; fake runner only'),
    fs.writeFile(path.join(root, 'tools/test-thief.ps1'), `foreach ($test in @(\n${TESTS.map(name => ` '${name}'`).join(',\n')}\n)) {\n # fixture\n}\n`),
    ...TESTS.map(name => fs.writeFile(path.join(root, `.vscode/tests/${name}.lua`), '-- fixture')),
    ...Object.entries(DOCS).map(([id, file]) => fs.writeFile(path.join(root, file), `# Fixture ${id}\nallowed project documentation\n`)),
  ]);
  const calls = [];
  let hook;
  async function writeRecord(kind, overrides = {}) {
    const record = kind === 'build'
      ? { project: root, map, build: path.join(root, '.vscode/build/fake-build'), sha256: 'fixture', builtAt: new Date().toISOString() }
      : { launcherPid: 12345, map, launchedAt: new Date().toISOString() };
    await fs.writeFile(path.join(root, `.vscode/logs/last-${kind}.json`), JSON.stringify({ ...record, ...overrides }));
  }
  const runner = async (executable, args, options) => {
    const at = args.indexOf('-Action');
    const call = { executable, args: [...args], options: { ...options }, action: at < 0 ? 'Lua' : args[at + 1] };
    calls.push(call);
    const custom = await hook?.(call);
    if (custom !== undefined) return custom;
    if (args.includes('-LockToken')) {
      const summary = { action: call.action, ok: true, finishedAt: new Date().toISOString(), testCount: 4, map };
      await fs.writeFile(path.join(root, '.vscode/logs/last-production.json'), JSON.stringify(summary));
    }
    if (call.action === 'Processes') return success('[]');
    if (call.action === 'Build') await writeRecord('build');
    if (call.action === 'Launch') await writeRecord('launch');
    return success(`fake ${call.action}`);
  };
  return {
    root, temporary, gameRoot, primaryLogs, earlyLogs, map, lua, config, calls, runner, writeRecord,
    project: createProject({ projectRoot: root, workspaceRoot: temporary, runner }),
    setHook(value) { hook = value; },
    actions() { return calls.map(call => call.action); },
  };
}

test('status and Check use only their fixed actions and never build or launch', async t => {
  const f = await fixture(t);
  const status = await f.project.status();
  assert.equal(status.map.exists, true);
  assert.equal(status.tools.w2l.exists, true);
  assert.deepEqual(status.gameProcesses, []);
  await f.project.check();
  assert.deepEqual(f.actions(), ['Processes', 'Check']);
  for (const call of f.calls) {
    assert.equal(call.options.cwd, f.root);
    assert.ok(path.isAbsolute(call.args[call.args.indexOf('-File') + 1]));
    assert.equal(call.args[call.args.indexOf('-ProjectRoot') + 1], f.root);
  }
});

test('a fresh clone can report missing tools and a build-only setup can run Lua without Warcraft', async t => {
  const f = await fixture(t);
  const configPath = path.join(f.root, 'tools/local-tools.json');
  await fs.unlink(configPath);
  assert.equal((await f.project.status()).tools.w2l.exists, false);
  await assert.rejects(f.project.runTests({ tests: [TESTS[0]] }), /W2L/);
  await fs.writeFile(configPath, JSON.stringify({ w2l: f.config.w2l }));
  const { tools } = await f.project.status();
  assert.equal(tools.w2l.exists, true);
  assert.equal(tools.warcraft.exists, false);
  assert.equal((await f.project.readLog()).found, false);
  await f.project.runTests({ tests: [TESTS[0]] });
  assert.deepEqual(f.actions(), ['Processes', 'Processes', 'Lua']);
});

test('production rejects non-whitelisted actions, scopes, overrides and unrelated projects', async t => {
  const f = await fixture(t);
  for (const args of [
    { action: 'Launch' }, { action: 'Quick; exit' }, { scope: '../gear' }, { scope: '-File' },
    { action: 'Release', scope: 'gear' }, { action: 'Verify', scope: 'all' },
    { action: 'Plan', exportFlow: true },
    { exportFlow: 'true' }, { script: 'build.ps1' }, { lockToken: 'untrusted' },
  ]) await assert.rejects(f.project.production(args));
  await fs.writeFile(path.join(f.temporary, 'scripts/local-tools.json'), JSON.stringify({ project: 'game' }));
  await assert.rejects(f.project.production({ action: 'Build' }), /scripts[\\/]local-tools.json/);
  assert.deepEqual(f.calls, []);
});

test('production Plan previews without a lock or production log', async t => {
  const f = await fixture(t);
  f.setHook(async call => {
    assert.ok(!call.args.includes('-LockToken'));
    await assert.rejects(fs.access(path.join(f.root, '.vscode/mcp-operation.lock')), { code: 'ENOENT' });
  });
  const output = await f.project.production({ action: 'Plan', scope: 'core' });
  assert.equal(output.stdout, 'fake Plan');
  assert.deepEqual(f.actions(), ['Plan']);
});

test('production passes the owner token under one shared lock and only forwards allowed options', async t => {
  const f = await fixture(t);
  const lockFile = path.join(f.root, '.vscode/mcp-operation.lock');
  const other = createProject({ projectRoot: f.root, runner: f.runner });
  f.setHook(async call => {
    const lock = JSON.parse(await fs.readFile(lockFile, 'utf8'));
    assert.equal(lock.operation, 'production');
    assert.equal(call.args[call.args.indexOf('-LockToken') + 1], lock.token);
    assert.equal(call.args[call.args.indexOf('-File') + 1], await fs.realpath(path.join(f.temporary, 'scripts/production.ps1')));
    await assert.rejects(other.build(), /locked by another/);
  });
  assert.equal((await f.project.production()).summary.testCount, 4);
  assert.deepEqual(f.actions(), ['Quick']);
  assert.ok(!f.calls[0].args.includes('-ExportFlow'));
  await f.project.production({ action: 'Quick', scope: 'gear', exportFlow: true });
  assert.equal(f.calls[1].args[f.calls[1].args.indexOf('-Scope') + 1], 'gear');
  assert.ok(f.calls[1].args.includes('-ExportFlow'));
  assert.equal(f.calls[1].options.killTree, true);
  await assert.rejects(fs.access(lockFile), { code: 'ENOENT' });
});

test('production rejects missing or stale summaries, a wrong action and reported failures', async t => {
  const f = await fixture(t);
  f.setHook(() => success());
  await assert.rejects(f.project.production(), /fresh production summary/);
  for (const changes of [{ action: 'Verify' }, { ok: false }, { finishedAt: new Date(0).toISOString() }]) {
    const summary = { action: 'Quick', ok: true, finishedAt: new Date().toISOString(), ...changes };
    await fs.writeFile(path.join(f.root, '.vscode/logs/last-production.json'), JSON.stringify(summary));
    await assert.rejects(f.project.production(), /fresh production summary/);
  }
});

test('production requires fresh build and launch records, propagates failures and protects a running game', async t => {
  const f = await fixture(t);
  f.setHook(call => call.action === 'Processes' ? success('[{"ProcessId":42}]') : undefined);
  await assert.rejects(f.project.production({ action: 'Play' }), /already running/);
  assert.deepEqual(f.actions(), ['Processes']);
  f.setHook(call => call.action === 'Verify' ? { ...success(), exitCode: 1, stderr: 'failed tests' } : undefined);
  await assert.rejects(f.project.production({ action: 'Verify' }), /failed tests/);
  f.setHook(async call => {
    if (call.action === 'Play') await f.writeRecord('build');
  });
  await assert.rejects(f.project.production({ action: 'Release' }), /fresh result record/);
  await assert.rejects(f.project.production({ action: 'Play' }), /fresh result record/);
  f.setHook(async call => {
    if (call.action === 'Play') {
      await f.writeRecord('build');
      await f.writeRecord('launch');
    }
  });
  const played = await f.project.production({ action: 'Play', scope: 'skill' });
  assert.equal(played.build.map, f.map);
  assert.equal(played.launch.map, f.map);
  assert.equal(f.calls.at(-1).options.killTree, false);
  assert.deepEqual(f.actions(), ['Processes', 'Verify', 'Release', 'Processes', 'Play', 'Processes', 'Play']);
});

test('only Play can reuse a matching map and it still needs a fresh launch', async t => {
  const f = await fixture(t);
  const old = new Date(Date.now() - 60_000).toISOString();
  const sha256 = createHash('sha256').update('fixture map').digest('hex').toUpperCase();
  await f.writeRecord('build', { builtAt: old, sha256 });
  let launch = false;
  f.setHook(async call => {
    if (!call.args.includes('-LockToken')) return;
    if (launch) await f.writeRecord('launch');
    const summary = { action: call.action, ok: true, finishedAt: new Date().toISOString(), map: f.map, reusedMap: true };
    await fs.writeFile(path.join(f.root, '.vscode/logs/last-production.json'), JSON.stringify(summary));
    return success();
  });
  await assert.rejects(f.project.production({ action: 'Build' }), /fresh result record/);
  await assert.rejects(f.project.production({ action: 'Release' }), /fresh result record/);
  await assert.rejects(f.project.production({ action: 'Play' }), /launch.*fresh result record/);
  launch = true;
  assert.equal((await f.project.production({ action: 'Play' })).build.sha256, sha256);
  await fs.writeFile(f.map, 'different map');
  await assert.rejects(f.project.production({ action: 'Play' }), /SHA-256/);
});

test('single tests are selected from the exact allowlist and use the derived Lua executable', async t => {
  const f = await fixture(t);
  assert.deepEqual((await f.project.listTests()).tests, TESTS);
  const result = await f.project.runTests({ tests: ['shop-empty-button'] });
  assert.deepEqual(result.tests, ['shop-empty-button']);
  assert.equal(f.calls.length, 1);
  assert.equal(f.calls[0].executable, f.lua);
  assert.deepEqual(f.calls[0].args, [await fs.realpath(path.join(f.root, '.vscode/tests/shop-empty-button.lua'))]);
  assert.equal(f.calls[0].options.timeoutMs, 60_000);
  assert.equal(f.calls[0].options.killTree, true);
});

test('unknown test names, traversal, shell syntax and malformed selections never reach the runner', async t => {
  const f = await fixture(t);
  for (const name of ['not-listed', '../shop-empty-button', '..\\shop-empty-button', 'shop-empty-button; calc.exe', '$(calc.exe)', '`calc.exe`', '-Command', path.join(f.temporary, 'unlisted.lua')]) {
    await assert.rejects(f.project.runTests({ tests: [name] }), /Unknown test name/);
  }
  for (const tests of [[], 'shop-empty-button', [null], [1], [TESTS[0], TESTS[0]]]) {
    await assert.rejects(f.project.runTests({ tests }), /Unknown test name|Duplicate/);
  }
  await assert.rejects(f.project.runTests({ all: 'true' }), /boolean/);
  await assert.rejects(f.project.runTests({ all: true, tests: [TESTS[0]] }), /either/);
  assert.deepEqual(f.calls, []);
});

test('all tests use the fixed Tests action and ordinary selection failures stop later tests', async t => {
  const f = await fixture(t);
  const all = await f.project.runTests({ all: true });
  assert.deepEqual(all.tests, TESTS);
  assert.deepEqual(f.actions(), ['Tests']);
  assert.equal(f.calls[0].options.timeoutMs, 300_000);
  f.calls.length = 0;
  f.setHook(call => call.action === 'Lua' ? { ...success(), exitCode: 2, stderr: 'fixture failure' } : undefined);
  await assert.rejects(f.project.runTests({ tests: TESTS.slice(0, 2) }), /Test shop-empty-button failed/);
  assert.deepEqual(f.actions(), ['Lua']);
});

test('missing derived Lua executable rejects a single test without executing anything', async t => {
  const f = await fixture(t);
  await fs.unlink(f.lua);
  await assert.rejects(f.project.runTests({ tests: [TESTS[0]] }), /Lua executable does not exist/);
  assert.deepEqual(f.calls, []);
});

test('document reads are limited to fixed identifiers, including prototype-like keys', async t => {
  const f = await fixture(t);
  assert.match((await f.project.readDoc({ document: 'index' })).text, /Fixture index/);
  for (const document of ['../tools/local-tools.json', '..\\secret', path.join(f.temporary, 'unlisted.ini'), '__proto__', 'constructor', 'toString']) {
    await assert.rejects(f.project.readDoc({ document }), /Unknown project document/);
  }
  assert.deepEqual(f.calls, []);
});

test('local stdio prefers an explicit project over workspace config and never changes the HTTP default', async t => {
  const f = await fixture(t);
  const workspaceRoot = f.temporary;
  assert.equal((await createStdioProject({ workspaceRoot, projectRoot: '' })).root, f.root);
  assert.equal((await createStdioProject({ workspaceRoot, projectRoot: f.gameRoot })).root, f.gameRoot);
  await fs.writeFile(path.join(workspaceRoot, 'scripts/local-tools.json'), '{}');
  await assert.rejects(createStdioProject({ workspaceRoot, projectRoot: '' }), /local-tools.json/);
  assert.equal((await createStdioProject({ workspaceRoot, projectRoot: f.root })).root, f.root);
  assert.equal(createProject({ workspaceRoot }).root, createProject().root);
});

test('only the local stdio project can return fixed, size-limited handbook pages', async t => {
  const f = await fixture(t);
  const local = await createStdioProject({ workspaceRoot: f.temporary, projectRoot: '' });
  const library = path.join(f.temporary, 'war3lua知识库');
  await fs.mkdir(library);
  const file = path.join(library, 'README.md');
  await fs.writeFile(file, '# Local handbook');
  assert.equal((await local.readDoc({ document: 'handbook' })).text, '# Local handbook');
  await assert.rejects(f.project.readDoc({ document: 'handbook' }), /Unknown project document/);
  for (const document of ['__proto__', 'handbook-15', 'handbook-1', 'handbook/../scripts/local-tools.json']) {
    await assert.rejects(local.readDoc({ document }), /Unknown project document/);
  }
  await fs.writeFile(file, 'x'.repeat(65537));
  await assert.rejects(local.readDoc({ document: 'handbook' }), /exceeds 65536/);
});

test('log limits and filter types are validated before scanning', async t => {
  const f = await fixture(t);
  for (const lines of [0, -1, 501, 1.5, NaN, Infinity, '10']) {
    await assert.rejects(f.project.readLog({ lines }), /lines must be an integer/);
  }
  await assert.rejects(f.project.readLog({ onlyErrors: 'false' }), /Invalid log filter/);
  await assert.rejects(f.project.readLog({ contains: 'x'.repeat(101) }), /Invalid log filter/);
  await assert.rejects(f.project.readLog({ contains: /error/ }), /Invalid log filter/);
  assert.deepEqual(f.calls, []);
});

test('NewGame logs take precedence over newer early-startup logs', async t => {
  const f = await fixture(t);
  const primary = path.join(f.primaryLogs, 'runtime.log');
  const early = path.join(f.earlyLogs, 'early.log');
  await fs.writeFile(primary, 'primary runtime marker\n');
  await fs.writeFile(early, 'newer early startup marker\n');
  await fs.utimes(primary, new Date('2020-01-01'), new Date('2020-01-01'));
  await fs.utimes(early, new Date('2025-01-01'), new Date('2025-01-01'));
  const result = await f.project.readLog();
  assert.equal(result.path, await fs.realpath(primary));
  assert.ok(result.lines.includes('primary runtime marker'));
  assert.ok(!result.lines.includes('newer early startup marker'));
});

test('runtime logs fall back to early startup only when no primary log exists', async t => {
  const f = await fixture(t);
  assert.equal((await f.project.readLog()).found, false);
  const early = path.join(f.earlyLogs, 'early.log');
  await fs.writeFile(early, 'early startup marker\n');
  assert.equal((await f.project.readLog()).path, await fs.realpath(early));
});

test('error filtering retains preceding lines and multiline stack context', async t => {
  const f = await fixture(t);
  const rows = ['unrelated prefix', 'context before 1', 'context before 2', '2026 [error]: fixture native failure', 'Call jass function crash.<CreateUnit>', 'stack traceback:', '  frame A', '  frame B'];
  await fs.writeFile(path.join(f.primaryLogs, 'runtime.log'), `${rows.join('\n')}\n`);
  const result = await f.project.readLog({ onlyErrors: true, lines: 100 });
  assert.ok(result.lines.includes('context before 1'));
  assert.ok(result.lines.includes('context before 2'));
  assert.ok(result.lines.includes('stack traceback:'));
  assert.ok(result.lines.includes('  frame B'));
  assert.ok(!result.lines.includes('unrelated prefix'));
  assert.equal(result.errorCountInScannedTail, 2);
});

test('log contains filter is literal text and large logs report bounded tail scanning', async t => {
  const f = await fixture(t);
  await fs.writeFile(path.join(f.primaryLogs, 'runtime.log'), `old head marker\n${'ordinary line\n'.repeat(20_000)}literal [.*] marker\n[Error 12] tail failure\nstack context\n`);
  const result = await f.project.readLog({ lines: 500 });
  assert.equal(result.scannedTailTruncated, true);
  assert.ok(result.scannedBytes <= 128 * 1024);
  assert.ok(result.fileBytes > result.scannedBytes);
  assert.ok(result.lines.length <= 500);
  assert.ok(!result.lines.includes('old head marker'));
  const literal = await f.project.readLog({ contains: '[.*]' });
  assert.deepEqual(literal.lines, ['literal [.*] marker']);
});

test('an existing game prevents both Build and Launch, including with skipBuild=false', async t => {
  const f = await fixture(t);
  f.setHook(call => call.action === 'Processes' ? success('[{"ProcessId":42,"ExecutablePath":null}]') : undefined);
  await assert.rejects(f.project.launch({ skipBuild: false }), /already running/);
  assert.deepEqual(f.actions(), ['Processes']);
});

test('launch with a build uses Processes then Build then Launch, with separate cleanup policies', async t => {
  const f = await fixture(t);
  const result = await f.project.launch({ skipBuild: false });
  assert.deepEqual(f.actions(), ['Processes', 'Build', 'Launch']);
  assert.equal(result.status, 'launch_requested');
  assert.equal(result.build.build.map, f.map);
  assert.equal(result.launch.map, f.map);
  assert.equal(f.calls[1].options.killTree, true);
  assert.equal(f.calls[2].options.killTree, false);
  assert.equal(f.calls[1].options.timeoutMs, 300_000);
  assert.equal(f.calls[2].options.timeoutMs, 30_000);
});

test('default launch reuses the map, invalid skipBuild is rejected, and a process-query failure blocks launch', async t => {
  const f = await fixture(t);
  await assert.rejects(f.project.launch({ skipBuild: 'false' }), /boolean/);
  assert.deepEqual(f.calls, []);
  await f.project.launch();
  assert.deepEqual(f.actions(), ['Processes', 'Launch']);
  f.calls.length = 0;
  f.setHook(call => call.action === 'Processes' ? { ...success(), exitCode: 1, stderr: 'access denied' } : undefined);
  await assert.rejects(f.project.launch({ skipBuild: false }), /Processes failed/);
  assert.deepEqual(f.actions(), ['Processes']);
});

test('concurrent mutations in one instance reject without starting a second worker', async t => {
  const f = await fixture(t);
  const entered = deferred(), release = deferred();
  f.setHook(async call => { if (call.action === 'Build') { entered.resolve(); await release.promise; } });
  const first = f.project.build();
  try {
    await entered.promise;
    await assert.rejects(f.project.build(), /busy/);
    await assert.rejects(f.project.runTests({ all: true }), /busy/);
    assert.deepEqual(f.actions(), ['Build']);
  } finally { release.resolve(); await first; }
  f.setHook(undefined);
  await f.project.build();
  assert.deepEqual(f.actions(), ['Build', 'Build']);
});

test('a second project instance observes the atomic cross-instance lock', async t => {
  const f = await fixture(t);
  const other = createProject({ projectRoot: f.root, runner: f.runner });
  const entered = deferred(), release = deferred();
  f.setHook(async call => { if (call.action === 'Build') { entered.resolve(); await release.promise; } });
  const first = f.project.build();
  try {
    await entered.promise;
    const owner = JSON.parse(await fs.readFile(path.join(f.root, '.vscode/mcp-operation.lock'), 'utf8'));
    assert.equal(owner.pid, process.pid);
    assert.equal(owner.operation, 'build');
    await assert.rejects(other.launch(), /locked by another/);
    assert.deepEqual(f.actions(), ['Build']);
  } finally { release.resolve(); await first; }
  f.setHook(undefined);
  await other.build();
});

test('a failed build never launches or returns an existing success record, and releases its lock', async t => {
  const f = await fixture(t);
  await f.writeRecord('build');
  await f.writeRecord('launch');
  f.setHook(call => call.action === 'Build' ? { ...success(), exitCode: 3, stderr: 'fixture build failed' } : undefined);
  await assert.rejects(f.project.launch({ skipBuild: false }), /Build failed/);
  assert.deepEqual(f.actions(), ['Processes', 'Build']);
  await assert.rejects(fs.stat(path.join(f.root, '.vscode/mcp-operation.lock')), { code: 'ENOENT' });
  f.setHook(undefined);
  await f.project.build();
});

test('a worker timeout is a failure even with exitCode=0 and an existing record', async t => {
  const f = await fixture(t);
  await f.writeRecord('build');
  f.setHook(call => call.action === 'Build' ? { ...success(), timedOut: true } : undefined);
  await assert.rejects(f.project.build(), /Build timed out/);
});

test('successful worker exit with an old build or launch record is rejected', async t => {
  const f = await fixture(t);
  const old = new Date(Date.now() - 60_000).toISOString();
  await f.writeRecord('build', { builtAt: old });
  await f.writeRecord('launch', { launchedAt: old });
  f.setHook(call => ['Build', 'Launch'].includes(call.action) ? success() : undefined);
  await assert.rejects(f.project.build(), /fresh result record/);
  await assert.rejects(f.project.launch(), /fresh result record/);
});

test('even a one-second-old record cannot report success without a new worker result', async t => {
  const f = await fixture(t);
  const recentButOld = new Date(Date.now() - 1_000).toISOString();
  await f.writeRecord('build', { builtAt: recentButOld });
  await f.writeRecord('launch', { launchedAt: recentButOld });
  f.setHook(call => ['Build', 'Launch'].includes(call.action) ? success() : undefined);
  await assert.rejects(f.project.build(), /fresh result record/);
  await assert.rejects(f.project.launch(), /fresh result record/);
});

test('an invalid result timestamp cannot masquerade as a fresh successful build', async t => {
  const f = await fixture(t);
  await f.writeRecord('build', { builtAt: 'not-a-date' });
  f.setHook(call => call.action === 'Build' ? success() : undefined);
  await assert.rejects(f.project.build(), /fresh|timestamp|invalid/i);
});

test('a future-dated result cannot masquerade as a fresh successful build', async t => {
  const f = await fixture(t);
  await f.writeRecord('build', { builtAt: new Date(Date.now() + 60_000).toISOString() });
  f.setHook(call => call.action === 'Build' ? success() : undefined);
  await assert.rejects(f.project.build(), /fresh|timestamp|invalid/i);
});

test('a fresh record pointing at a different map cannot report build or launch success', async t => {
  const f = await fixture(t);
  const otherMap = path.join(f.temporary, 'unrelated.w3x');
  await fs.writeFile(otherMap, 'unrelated fixture map');
  await f.writeRecord('build', { map: otherMap });
  await f.writeRecord('launch', { map: otherMap });
  f.setHook(call => ['Build', 'Launch'].includes(call.action) ? success() : undefined);
  await assert.rejects(f.project.build(), /map|result/i);
  await assert.rejects(f.project.launch(), /map|result/i);
});

test('a fresh record is insufficient when the expected map file is missing', async t => {
  const f = await fixture(t);
  await fs.unlink(f.map);
  await assert.rejects(f.project.build(), /map|result|exist/i);
});

test('document symlinks cannot expose a file outside the configured project', async t => {
  const f = await fixture(t);
  const outside = path.join(f.temporary, 'outside-document.txt');
  const link = path.join(f.root, DOCS.index);
  await fs.writeFile(outside, 'outside document must never be returned');
  await fs.unlink(link);
  try { await fs.symlink(outside, link, 'file'); } catch (error) {
    if (['EPERM', 'EACCES', 'ENOTSUP'].includes(error.code)) { t.skip(`File symlink unavailable: ${error.code}`); return; }
    throw error;
  }
  await assert.rejects(f.project.readDoc({ document: 'index' }), /outside/);
});

test('a log directory junction cannot redirect reads outside the configured game directory', async t => {
  const f = await fixture(t);
  const outside = path.join(f.temporary, 'outside-logs');
  await fs.mkdir(outside);
  await fs.writeFile(path.join(outside, 'secret.log'), 'outside log must never be returned');
  await fs.rmdir(f.primaryLogs);
  try { await fs.symlink(outside, f.primaryLogs, process.platform === 'win32' ? 'junction' : 'dir'); } catch (error) {
    if (['EPERM', 'EACCES', 'ENOTSUP'].includes(error.code)) { t.skip(`Directory link unavailable: ${error.code}`); return; }
    throw error;
  }
  let result;
  try { result = await f.project.readLog(); } catch (error) {
    assert.match(error.message, /outside|escape|allowed|directory/i);
    return;
  }
  assert.equal(result.found, false, 'unsafe directory must be rejected or skipped, never read');
});
