import { spawn } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { createReadStream } from 'node:fs';
import * as fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as z from 'zod/v4';

const serviceDir = path.dirname(fileURLToPath(import.meta.url));
const workspaceDir = path.resolve(serviceDir, '..');
export const DEFAULT_PROJECT = path.join(workspaceDir, 'project');
export const DOCS = Object.freeze({
  index: '项目模块内容索引.md',
  operations: '项目打包与启动说明.md',
  gameplay: '合作防守RPG接入说明.md',
});
export const HANDBOOK = Object.freeze({
  handbook: 'README.md',
  'handbook-01': '01-工程结构与修改导航.md',
  'handbook-02': '02-环境检查与启动地图.md',
  'handbook-03': '03-地图制作与地形区域.md',
  'handbook-04': '04-数据编辑与导出.md',
  'handbook-05': '05-打包发布与回退.md',
  'handbook-06': '06-从JASS到Lua.md',
  'handbook-07': '07-框架与事件.md',
  'handbook-08': '08-开局波次与结算.md',
  'handbook-09': '09-战斗技能与怪物.md',
  'handbook-10': '10-成长经济与存档.md',
  'handbook-11': '11-界面制作与同步.md',
  'handbook-12': '12-测试日志与排错.md',
  'handbook-13': '13-工具协作与历史资料.md',
  'handbook-14': '14-实战改图手册.md',
});
export const productionInput = z.object({
  action: z.enum(['Plan', 'Quick', 'Verify', 'Build', 'Play', 'Release']).default('Quick'),
  scope: z.enum(['auto', 'core', 'flow', 'gear', 'skill', 'ui', 'combat', 'profile', 'all']).optional(),
  exportFlow: z.boolean().default(false),
}).strict();
const OUTPUT_LIMIT = 64 * 1024;
const LOG_LIMIT = 128 * 1024;
const SMOKE_TESTS = ['shop-empty-button', 'hero-portrait', 'custom-shop-input', 'selection-queue', 'inventory-ui'];

function inside(root, target) {
  const rel = path.relative(root, target);
  return rel === '' || (!rel.startsWith(`..${path.sep}`) && rel !== '..' && !path.isAbsolute(rel));
}

async function existing(file) {
  try { return (await fs.stat(file)).isFile(); } catch (error) {
    if (error.code === 'ENOENT') return false;
    throw error;
  }
}

async function readBounded(file, maxBytes = LOG_LIMIT, tail = false) {
  const handle = await fs.open(file, 'r');
  try {
    const { size } = await handle.stat();
    if (!tail && size > maxBytes) throw new Error(`File exceeds ${maxBytes} bytes: ${file}`);
    const start = tail ? Math.max(0, size - maxBytes) : 0;
    const buffer = Buffer.alloc(Math.min(size, maxBytes));
    const { bytesRead } = await handle.read(buffer, 0, buffer.length, start);
    let text = buffer.subarray(0, bytesRead).toString('utf8').replace(/^\uFEFF/, '');
    if (start > 0) text = text.slice(text.indexOf('\n') + 1);
    return { text, fileBytes: size, scannedBytes: bytesRead, truncated: start > 0 };
  } finally { await handle.close(); }
}

async function readJson(file, maxBytes = 32 * 1024) {
  try { return JSON.parse((await readBounded(file, maxBytes)).text); } catch (error) {
    if (error.code === 'ENOENT') return null;
    throw error;
  }
}

export function runProcess(executable, args, { cwd, timeoutMs = 30_000, killTree = true } = {}) {
  return new Promise((resolve, reject) => {
    const workerEnv = { ...process.env };
    for (const key of Object.keys(workerEnv)) {
      if (key.toUpperCase() === 'XIAOTOU_MCP_TOKEN') delete workerEnv[key];
    }
    const child = spawn(executable, args, { cwd, env: workerEnv, shell: false, windowsHide: true, stdio: ['ignore', 'pipe', 'pipe'] });
    const output = { stdout: '', stderr: '', truncated: false, timedOut: false };
    for (const stream of ['stdout', 'stderr']) {
      child[stream].setEncoding('utf8');
      child[stream].on('data', chunk => {
        const combined = output[stream] + chunk;
        output.truncated ||= combined.length > OUTPUT_LIMIT;
        output[stream] = combined.slice(-OUTPUT_LIMIT);
      });
    }
    const timer = setTimeout(() => {
      output.timedOut = true;
      if (killTree && process.platform === 'win32' && child.pid && child.exitCode === null) {
        const killer = spawn('taskkill.exe', ['/PID', String(child.pid), '/T', '/F'], { windowsHide: true, shell: false, stdio: 'ignore' });
        killer.on('error', () => child.kill());
      } else { child.kill(); }
    }, timeoutMs);
    child.once('error', error => { clearTimeout(timer); reject(error); });
    child.once('close', (exitCode, signal) => {
      clearTimeout(timer);
      resolve({ ...output, exitCode, signal });
    });
  });
}

async function workspaceFile(workspaceRoot, relative) {
  const root = await fs.realpath(workspaceRoot);
  const file = await fs.realpath(path.join(root, relative));
  if (path.relative(root, file) !== path.normalize(relative) || !(await fs.stat(file)).isFile()) {
    throw new Error('Expected a fixed workspace file without redirects');
  }
  return file;
}

async function configuredProject(workspaceRoot) {
  const config = await readJson(await workspaceFile(workspaceRoot, 'scripts/local-tools.json'));
  if (typeof config?.project !== 'string' || !config.project.trim()) {
    throw new Error('Missing project in scripts/local-tools.json');
  }
  return path.resolve(workspaceRoot, config.project);
}

export async function createStdioProject({
  workspaceRoot = workspaceDir, projectRoot = process.env.XIAOTOU_PROJECT_ROOT,
} = {}) {
  return createProject({ workspaceRoot, projectRoot: projectRoot || await configuredProject(workspaceRoot), localStdio: true });
}

export function createProject({
  projectRoot = process.env.XIAOTOU_PROJECT_ROOT || DEFAULT_PROJECT,
  workspaceRoot = workspaceDir, runner = runProcess, localStdio = false,
} = {}) {
  const root = path.resolve(projectRoot);
  const powershell = process.platform === 'win32' && process.env.SystemRoot
    ? path.join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe')
    : 'powershell.exe';
  let inUse = false;

  async function safeFile(relative) {
    const canonicalRoot = await fs.realpath(root);
    const file = await fs.realpath(path.join(root, relative));
    if (!inside(canonicalRoot, file)) throw new Error('File resolves outside the configured project');
    return file;
  }
  async function config() {
    try { return await readJson(await safeFile('tools/local-tools.json')) ?? {}; } catch (error) {
      if (error.code === 'ENOENT') return {};
      throw error;
    }
  }
  async function invoke(action, timeoutMs = 30_000, args = [path.join(serviceDir, 'bridge.ps1'), '-ProjectRoot', root, '-Action', action]) {
    const result = await runner(powershell,
      ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', ...args],
      { cwd: root, timeoutMs, killTree: !['Launch', 'Play'].includes(action) });
    if (result.exitCode !== 0 || result.timedOut) {
      const error = new Error(`${action} ${result.timedOut ? 'timed out' : 'failed'}: ${result.stderr || result.stdout || result.exitCode}`);
      error.result = result;
      throw error;
    }
    return result;
  }
  async function processes() {
    const result = await invoke('Processes');
    return JSON.parse(result.stdout.replace(/^\uFEFF/, '').trim() || '[]');
  }
  async function lock(operation, task) {
    if (inUse) throw new Error('Project is busy with another build, launch or test');
    inUse = true;
    let handle;
    const lockPath = path.join(root, '.vscode/mcp-operation.lock');
    const token = randomUUID();
    try {
      await fs.mkdir(path.dirname(lockPath), { recursive: true });
      try { handle = await fs.open(lockPath, 'wx'); } catch (error) {
        if (error.code === 'EEXIST') throw new Error(`Project is locked by another MCP operation. Inspect ${lockPath}; do not remove an active lock.`);
        throw error;
      }
      await handle.writeFile(JSON.stringify({ pid: process.pid, token, operation, startedAt: new Date().toISOString() }));
      return await task(token);
    } finally {
      try {
        if (handle) {
          await handle.close();
          const current = await readJson(lockPath);
          if (current?.token === token) await fs.unlink(lockPath);
        }
      } finally { inUse = false; }
    }
  }
  async function lastRecord(name, maxBytes) {
    try { return await readJson(await safeFile(`.vscode/logs/last-${name}.json`), maxBytes); } catch (error) {
      if (error.code === 'ENOENT') return null;
      throw error;
    }
  }
  async function operationRecord(name, startedAt) {
    const record = await lastRecord(name);
    const stamp = record?.[name === 'build' ? 'builtAt' : 'launchedAt'];
    const timestamp = Date.parse(stamp);
    const expectedMap = path.join(root, '.vscode/build/new_SLK.w3x');
    if (!Number.isFinite(timestamp) || timestamp < startedAt || timestamp > Date.now() + 2000
      || typeof record?.map !== 'string' || path.relative(record.map, expectedMap) !== ''
      || !await existing(expectedMap)) {
      throw new Error(`${name} exited successfully but did not write a fresh result record for this map`);
    }
    return record;
  }
  async function buildUnlocked() {
    const started = Date.now();
    const output = await invoke('Build', 300_000);
    return { ...output, build: await operationRecord('build', started) };
  }

  async function listTests() {
    const source = (await readBounded(await safeFile('tools/test-thief.ps1'))).text;
    const body = source.match(/foreach\s*\(\$test\s+in\s+@\(([\s\S]*?)\)\)\s*\{/);
    if (!body) throw new Error('Cannot identify the test allowlist in tools/test-thief.ps1');
    const tests = [...body[1].matchAll(/'([a-z0-9-]+)'/g)].map(match => match[1]);
    if (!tests.length) throw new Error('Test allowlist is empty');
    return { tests, count: tests.length, smokeTests: SMOKE_TESTS.filter(name => tests.includes(name)) };
  }

  return {
    root,
    async status() {
      const cfg = await config();
      const tools = {};
      for (const name of ['w2l', 'warcraft', 'launcher']) {
        const file = cfg[name];
        tools[name] = { path: file || null, exists: !!file && await existing(file) };
      }
      const map = path.join(root, '.vscode/build/new_SLK.w3x');
      const mapStat = await fs.stat(map).catch(error => { if (error.code === 'ENOENT') return null; throw error; });
      let gameProcesses = [], processQueryError;
      try { gameProcesses = await processes(); } catch (error) { processQueryError = error.message; }
      return { projectRoot: root, tools, map: { path: map, exists: !!mapStat, bytes: mapStat?.size, modifiedAt: mapStat?.mtime.toISOString() },
        lastBuild: await lastRecord('build'),
        lastLaunch: await lastRecord('launch'),
        gameProcesses, processQueryError, busy: inUse || await existing(path.join(root, '.vscode/mcp-operation.lock')) };
    },
    check() { return invoke('Check'); },
    build() { return lock('build', buildUnlocked); },
    async production(options = {}) {
      const { action, scope, exportFlow } = productionInput.parse(options);
      if (scope !== undefined && ['Verify', 'Release'].includes(action)) {
        throw new Error('scope may only be used with Plan, Quick, Build or Play');
      }
      if (action === 'Plan' && exportFlow) throw new Error('Plan cannot export data');
      const workspaceProject = await configuredProject(workspaceRoot);
      if (path.relative(await fs.realpath(root), await fs.realpath(workspaceProject))) {
        throw new Error('MCP project does not match scripts/local-tools.json');
      }
      const script = await workspaceFile(workspaceRoot, 'scripts/production.ps1');
      const args = [script, '-Action', action];
      if (scope !== undefined) args.push('-Scope', scope);
      if (exportFlow) args.push('-ExportFlow');
      if (action === 'Plan') return invoke(action, 60_000, args);
      return lock('production', async token => {
        if (action === 'Play' && (await processes()).length) {
          throw new Error('Warcraft III is already running. No build or launch was performed.');
        }
        const started = Date.now();
        const output = await invoke(action, 300_000, [...args, '-LockToken', token]);
        const summary = await lastRecord('production', 1024 * 1024);
        const finished = Date.parse(summary?.finishedAt);
        if (!Number.isFinite(finished) || finished < started || finished > Date.now() + 2000
          || summary.action !== action || summary.ok !== true) {
          throw new Error('Worker exited without a fresh production summary for this action');
        }
        if (Array.isArray(summary.changed) && summary.changed.length > 30) {
          summary.changedCount = summary.changed.length;
          summary.changed = summary.changed.slice(0, 30);
        }
        const result = { ...output, summary };
        if (['Build', 'Play', 'Release'].includes(action)) {
          const reused = action === 'Play' && summary.reusedMap === true;
          result.build = await operationRecord('build', reused ? 0 : started);
          if (typeof summary.map !== 'string' || path.relative(result.build.map, summary.map) !== '') {
            throw new Error('Production summary does not match the built map');
          }
          if (reused) {
            const hash = createHash('sha256');
            const file = await safeFile('.vscode/build/new_SLK.w3x');
            for await (const chunk of createReadStream(file)) hash.update(chunk);
            if (hash.digest('hex') !== result.build.sha256?.toLowerCase()) {
              throw new Error('Reused map does not match the last build SHA-256');
            }
          }
        }
        if (action === 'Play') result.launch = await operationRecord('launch', started);
        return result;
      });
    },
    async launch({ skipBuild = true } = {}) {
      if (typeof skipBuild !== 'boolean') throw new Error('skipBuild must be boolean');
      return lock('launch', async () => {
        const running = await processes();
        if (running.length) throw new Error('Warcraft III is already running. No build or launch was performed.');
        const build = skipBuild ? undefined : await buildUnlocked();
        const started = Date.now();
        const output = await invoke('Launch');
        return { ...output, status: 'launch_requested', launch: await operationRecord('launch', started), build };
      });
    },
    listTests,
    async runTests({ tests, all = false } = {}) {
      if (typeof all !== 'boolean') throw new Error('all must be boolean');
      const allowlist = await listTests();
      if (all && tests !== undefined) throw new Error('Choose either all=true or a tests list');
      const names = all ? allowlist.tests : (tests ?? allowlist.smokeTests);
      if (!Array.isArray(names) || names.length < 1 || names.length > allowlist.tests.length || names.some(name => !allowlist.tests.includes(name))) {
        throw new Error('Unknown test name; use list_tests for the exact allowlist');
      }
      if (new Set(names).size !== names.length) throw new Error('Duplicate test names are not allowed');
      return lock('tests', async () => {
        if (all) return { tests: names, ...await invoke('Tests', 300_000) };
        const cfg = await config();
        if (!cfg.w2l) throw new Error('请先运行仓库根目录的首次配置.cmd，选择测试和打包以配置 W2L。');
        const lua = path.join(path.dirname(cfg.w2l), 'bin/w3x2lni-lua.exe');
        if (!await existing(lua)) throw new Error(`Lua executable does not exist: ${lua}`);
        const results = [];
        const deadline = Date.now() + 300_000;
        for (const name of names) {
          const remaining = deadline - Date.now();
          if (remaining <= 0) throw new Error('Selected test batch exceeded its 300-second deadline');
          const file = await safeFile(`.vscode/tests/${name}.lua`);
          const result = await runner(lua, [file], { cwd: root, timeoutMs: Math.min(60_000, remaining), killTree: true });
          results.push({ test: name, ...result });
          if (result.exitCode !== 0 || result.timedOut) {
            const error = new Error(`Test ${name} failed: ${result.stderr || result.stdout}`);
            error.result = { results };
            throw error;
          }
        }
        return { tests: names, results };
      });
    },
    async readDoc({ document = 'index' } = {}) {
      if (localStdio && Object.hasOwn(HANDBOOK, document)) {
        const file = await workspaceFile(workspaceRoot, path.join('war3lua知识库', HANDBOOK[document]));
        return { document, path: file, ...(await readBounded(file, 64 * 1024)) };
      }
      if (!Object.hasOwn(DOCS, document)) throw new Error('Unknown project document');
      const file = await safeFile(DOCS[document]);
      return { document, path: file, ...(await readBounded(file, 256 * 1024)) };
    },
    async readLog({ lines = 120, onlyErrors = false, contains } = {}) {
      if (!Number.isInteger(lines) || lines < 1 || lines > 500) throw new Error('lines must be an integer from 1 to 500');
      if (typeof onlyErrors !== 'boolean' || (contains !== undefined && (typeof contains !== 'string' || contains.length > 100))) throw new Error('Invalid log filter');
      const cfg = await config();
      if (!cfg.warcraft) return { found: false, message: '尚未配置 War3.exe，未读取游戏日志。' };
      const gameRoot = path.dirname(cfg.warcraft);
      const canonicalGameRoot = await fs.realpath(gameRoot);
      let candidates = [];
      for (const relative of ['NewGame/日志', '日志']) {
        const directory = path.join(gameRoot, relative);
        let canonical;
        try { canonical = await fs.realpath(directory); } catch (error) { if (error.code === 'ENOENT') continue; throw error; }
        if (!inside(canonicalGameRoot, canonical)) throw new Error('Runtime log directory resolves outside the configured game directory');
        const entries = await fs.readdir(canonical, { withFileTypes: true });
        for (const entry of entries) {
          if (!entry.isFile() || !entry.name.toLowerCase().endsWith('.log')) continue;
          const file = await fs.realpath(path.join(canonical, entry.name));
          if (!inside(canonical, file)) continue;
          const stat = await fs.stat(file);
          candidates.push({ file, modified: stat.mtimeMs });
        }
        if (candidates.length) break;
      }
      if (!candidates.length) return { found: false, message: 'No runtime .log file found' };
      candidates.sort((a, b) => b.modified - a.modified);
      const file = candidates[0].file;
      const tail = await readBounded(file, LOG_LIMIT, true);
      const rows = tail.text.split(/\r?\n/);
      const errors = /\[(?:error|fatal)(?:\s|\])|Call jass function crash|create\/native-failed/i;
      const errorCountInScannedTail = rows.filter(row => errors.test(row)).length;
      let chosen = rows;
      if (onlyErrors) {
        const include = new Set();
        rows.forEach((row, index) => { if (errors.test(row)) for (let i = Math.max(0, index - 2); i < Math.min(rows.length, index + 21); i++) include.add(i); });
        chosen = rows.filter((_, index) => include.has(index));
      }
      if (contains) chosen = chosen.filter(row => row.toLowerCase().includes(contains.toLowerCase()));
      return { found: true, path: file, fileBytes: tail.fileBytes, scannedBytes: tail.scannedBytes,
        scannedTailTruncated: tail.truncated, outputTruncated: chosen.length > lines,
        errorCountInScannedTail, lines: chosen.slice(-lines), modifiedAt: new Date(candidates[0].modified).toISOString() };
    },
  };
}
