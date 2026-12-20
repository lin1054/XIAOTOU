import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { randomUUID } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { changes, chooseScope, fileHash, packageKey, regions, scopes, snapshot, xlsx } from './production-plan.mjs';

const workspace = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = file => fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '');
const json = file => JSON.parse(read(file));
const root = path.resolve(workspace, json(path.join(workspace, 'scripts/local-tools.json')).project);
const at = rel => path.join(root, rel);
const logs = at('.vscode/logs');
const statePath = path.join(logs, 'production-state.json');
const map = at('.vscode/build/new_SLK.w3x');
const lock = at('.vscode/mcp-operation.lock');
const now = () => new Date().toISOString();
const id = now().replace(/[:.]/g, '-') + '-' + process.pid;
const start = Date.now();
const [mode = 'Quick', group = 'auto', ...options] = process.argv.slice(2);
const action = ['Quick','Verify','Build','Play','Release','Plan'].find(key => key.toLowerCase() === mode.toLowerCase());
const scope = group.toLowerCase();
const force = options[0] === '--export';
if (force) options.shift();
const token = options[0] === '--lock' && options[1];
const info = { startedAt: now(), action, scope, ok: false, testCount: 0, exported: false, reusedMap: false,
  steps: [], log: path.join(logs, 'production', id + '.log') };

function writeJSON(file, data) {
  const temp = file + '.' + id + '.tmp';
  fs.writeFileSync(temp, JSON.stringify(data, null, 2) + '\n', {flag: 'wx'});
  fs.renameSync(temp, file);
}
function append(text) {
  if (action !== 'Plan') fs.appendFileSync(info.log, text + '\n');
}
function say(text) { console.log(text); append(text); }
function step(name, task) {
  const entry = { name, ok: false };
  const begin = Date.now();
  info.steps.push(entry);
  say('[' + info.steps.length + '] ' + name);
  try {
    const result = task();
    entry.ok = true;
    return result;
  } finally {
    entry.durationMs = Date.now() - begin;
    append(name + ' ' + (entry.ok ? 'OK' : 'FAILED') + ' ' + entry.durationMs + ' ms');
  }
}
function run(exe, args, extra = {}) {
  const result = spawnSync(exe, args, { cwd: root, windowsHide: true, encoding: 'utf8', maxBuffer: 8 * 1024 * 1024, ...extra });
  if (result.error) throw result.error;
  const out = (result.stdout || '').trim();
  const err = (result.stderr || '').trim();
  if (out) append(out);
  if (err) append(err);
  if (result.status !== 0) throw Error((err || out || '进程异常退出 ' + result.status).slice(-1100));
  return out;
}
function ps(code) {
  const env = { ...process.env, XIAOTOU_SCOPE: info.scope };
  // Windows PowerShell must load its own built-ins even when Node was started by pwsh 7.
  for (const key of Object.keys(env)) if (key.toLowerCase() === 'psmodulepath') delete env[key];
  const shell = path.join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe');
  return run(shell, ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command',
    "$ErrorActionPreference='Stop'; [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false); " + code], {env});
}

function pipeline() {
  const configPath = at('tools/local-tools.json');
  if (!fs.existsSync(configPath) || !json(configPath).w2l) throw Error('先运行仓库根目录的「首次配置.cmd」，选择测试和打包或全部配置。');
  const toolDir = path.dirname(json(configPath).w2l);
  const lua = path.join(toolDir, 'bin/w3x2lni-lua.exe');
  const state = fs.existsSync(statePath) ? json(statePath) : {};
  const first = !state.checked;
  const previous = state.checked || {};
  const build = ['Build','Play','Release'].includes(action);
  const flowStatus = () => {
    const status = run(lua, ['tools/import-tab-data.lua', root, root, '-', 'flow', '--check']);
    if (!['FLOW_CURRENT','FLOW_OUTDATED'].includes(status)) throw Error('配置检查未返回有效结果。');
    return status;
  };
  if (action === 'Play') step('检查启动环境', () => ps(
    "if (Get-Process -Name war3 -ErrorAction SilentlyContinue) { throw 'Warcraft III is already running.' }; & ./tools/game.ps1 -Action Check"));
  let files = snapshot(root);
  const changed = changes(previous, files);
  info.scope = chooseScope(action, scope, changed, first);
  info.changed = first ? null : changed;
  const chapters = { flow: '08', gear: '10', skill: '09', combat: '09', profile: '10', ui: '11', all: '14', core: '12' };
  info.handbook = [...new Set(info.scope.split(',').map(name => 'handbook-' + chapters[name]))];
  const needFlow = step('核对配置和运行表', flowStatus) === 'FLOW_OUTDATED' || force;
  const needRegions = regions.some(name => changed.includes(name));
  const labels = { flow: '流程', gear: '装备与商店', skill: '技能', combat: '战斗', profile: '存档与养成', ui: '界面', all: '全部', core: '基础' };
  say((first ? '首次检查' : '检测到 ' + changed.length + ' 项变化') + '，检查' + info.scope.split(',').map(k => labels[k]).join('、'));
  if (!first && changed.length) say(changed.slice(0, 8).join('\n') + (changed.length > 8 ? '\n…' : ''));
  if (action === 'Plan') {
    say('参考章节 ' + info.handbook.join(' / '));
    say('流程表' + (needFlow ? '需要导出' : '已同步') + '，区域' + (needRegions ? '需要刷新' : '无变化') + '。未写入文件。');
    return;
  }

  function backup(rel) {
    if (!fs.existsSync(at(rel))) return;
    info.backup = at('.vscode/backups/production/' + id);
    fs.mkdirSync(info.backup, { recursive: true });
    fs.copyFileSync(at(rel), path.join(info.backup, path.basename(rel)), fs.constants.COPYFILE_EXCL);
  }
  if (needFlow) step('备份并导出流程数据', () => {
    if (files[xlsx] !== fileHash(at(xlsx))) throw Error('运行表在检查期间发生了变化，请重新执行。');
    backup(xlsx);
    try {
      run(process.execPath, ['tools/import-tab-data.mjs', '--flow-only']);
      if (flowStatus() !== 'FLOW_CURRENT') throw Error('导出结果与编辑源不一致。');
    } catch (error) {
      fs.copyFileSync(path.join(info.backup, 'xlsx.lua'), at(xlsx));
      throw error;
    }
    files[xlsx] = fileHash(at(xlsx));
    info.exported = true;
  });
  if (needRegions) step('刷新区域坐标', () => {
    const outputs = regions.slice(2);
    outputs.forEach(backup);
    ps('& ./tools/export-regions.ps1');
    for (const name of outputs) files[name] = fileHash(at(name));
  });
  step('检查 Lua 语法与模块引用', () => {
    const sources = Object.keys(files).filter(name => name.startsWith('map/') && name.endsWith('.lua'));
    const count = run(lua, ['-e', 'local n=0; for p in io.lines() do assert(loadfile(p)); n=n+1 end print(n)'],
      {input: sources.join('\n') + '\n'});
    if (Number(count) !== sources.length || !sources.length) throw Error('Lua 检查数目不一致。');
    const audit = JSON.parse(run(process.execPath, ['.vscode/tests/path-audit.mjs']));
    info.luaCount = sources.length;
    info.deferred = audit.deferred;
  });
  step(info.scope === 'all' ? '完整测试' : '快速测试', () => {
    const output = ps('& ./tools/test-thief.ps1 -Scope $env:XIAOTOU_SCOPE');
    info.testCount = Number(output.match(/TESTS_OK count=(\d+)/)?.[1]);
    if (!info.testCount) throw Error('未收到测试完成标记。');
    say(info.testCount + ' 组测试通过');
  });
  function stable(allowGeneratedPath = false) {
    const current = snapshot(root);
    const diff = changes(files, current).filter(key => !allowGeneratedPath || key !== 'map/path.lua');
    if (diff.length) throw Error('运行期间文件发生变化，请重新执行。' + diff.slice(0, 3).join('、'));
    files = current;
  }
  stable();
  if (build) {
    const lastBuild = at('.vscode/logs/last-build.json');
    const cached = state.package;
    const reuse = action === 'Play' && cached?.key === packageKey(files, root) &&
      fs.existsSync(map) && fs.existsSync(lastBuild) && json(lastBuild).sha256?.toLowerCase() === cached.sha256 &&
      fileHash(map) === cached.sha256;
    if (reuse) {
      say('地图输入和上次验包结果相同，复用已检验的地图。');
      info.reusedMap = true;
    } else step('打包并核对包内脚本和资源', () => {
      const output = ps('& ./tools/game.ps1 -Action Build -VerifyPackage');
      if (!output.includes('PACKAGE_OK count=2')) throw Error('未收到包内检查完成标记。');
      const record = json(lastBuild);
      if (path.resolve(record.map) !== map || !(Date.parse(record.builtAt) >= start) ||
          fileHash(map) !== record.sha256.toLowerCase()) throw Error('构建记录与新地图不匹配。');
      const report = read(path.join(record.build, 'report.log'));
      info.buildResult = report.match(/结果[：:].*/)?.[0];
      info.formulaIssues = Number(report.match(/公式计算失败\s*\((\d+)\)/)?.[1] || 0);
      say((info.buildResult || '打包成功') + '，两组包内检查通过。');
      if (info.formulaIssues) say('另有 ' + info.formulaIssues + ' 条提示公式解析失败，详见 ' + path.join(record.build, 'report.log'));
      stable(true);
      state.package = { key: packageKey(files, root), sha256: record.sha256.toLowerCase() };
    });
    info.map = map;
    info.sha256 = state.package.sha256;
  }
  // A manually selected subset cannot clear unrelated pending changes.
  if (scope === 'auto' || info.scope === 'all') state.checked = files;
  writeJSON(statePath, state);
  if (action === 'Play') step('启动地图', () => {
    ps('& ./tools/game.ps1 -Action Launch -SkipBuild');
    say('已提交启动请求。');
  });
}

function main() {
  if (!action || !['auto','all','core',...scopes].includes(scope) || (options.length && !(token && options.length === 2))) {
    throw Error('无效的动作或测试范围。');
  }
  if (!fs.existsSync(at('.w3x'))) throw Error('请检查 scripts/local-tools.json 中的地图目录。');
  if (action === 'Plan') return pipeline();
  fs.mkdirSync(path.dirname(info.log), {recursive: true});
  const owner = token || randomUUID();
  if (token) {
    const held = json(lock);
    if (held.token !== token || held.operation !== 'production') throw Error('MCP 任务锁不匹配。');
  } else {
    try {
      fs.writeFileSync(lock, JSON.stringify({pid: process.pid, token: owner, operation: 'production', startedAt: now()}), {flag: 'wx'});
    } catch (error) {
      if (error.code === 'EEXIST') throw Error('工程正在执行其他任务。请稍后重试或核对 ' + lock);
      throw error;
    }
  }
  try {
    try {
      pipeline();
      info.ok = true;
    } catch (error) {
      info.error = error.message;
      say('失败 · ' + info.error);
      process.exitCode = 1;
    }
    info.finishedAt = now();
    info.durationMs = Date.now() - start;
    say((info.ok ? '完成' : '已停止') + ' · ' + (info.durationMs / 1000).toFixed(2) + ' 秒');
    say('日志 ' + info.log);
    writeJSON(path.join(logs, 'last-production.json'), info);
  } finally {
    if (!token && fs.existsSync(lock) && json(lock).token === owner) fs.unlinkSync(lock);
  }
}
try { main(); } catch (error) { console.error(error.message); process.exitCode = 1; }
