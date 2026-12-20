// Run with node --test scripts/production.test.mjs on a configured Windows machine.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { chooseScope, fileHash, regions, scopes, xlsx } from './production-plan.mjs';

test('auto selects affected groups and escalates unknown or release changes', () => {
  const select = (...files) => chooseScope('Quick', 'auto', files, false);
  assert.equal(select(), 'core');
  assert.equal(select('map/script/界面/合作成长.lua', 'map/loot_field.lua'), 'gear,ui');
  assert.equal(select('tools/data/game-flow.lua', xlsx), 'flow');
  assert.equal(select('map/cut.lua', 'map/learning.lua'), 'skill,combat');
  assert.equal(select('map/archive.lua'), 'profile');
  assert.equal(select('map/unknown.lua'), scopes.join(','));
  for (const action of ['Verify', 'Release']) assert.equal(chooseScope(action, 'gear', [], false), 'all');
});

const json = file => JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
const scripts = path.dirname(fileURLToPath(import.meta.url));
const source = path.resolve(scripts, '..', json(path.join(scripts, 'local-tools.json')).project);

// Only the real Lua configuration importer runs. PowerShell stubs record actions in the fixture.
function fixture(t) {
  const parent = fs.realpathSync(os.tmpdir());
  const dir = fs.mkdtempSync(path.join(parent, 'xiaotou-test-'));
  t.after(() => {
    assert.equal(fs.realpathSync(dir), dir);
    assert.equal(path.dirname(dir), parent);
    assert.match(path.basename(dir), /^xiaotou-test-\w{6}$/);
    fs.rmSync(dir, { recursive: true, maxRetries: 3 });
  });
  const at = file => path.join(dir, 'game', file);
  for (const sub of ['../scripts', 'excelData', 'tools/data', 'map/script/data', 'map/script/game/map/thief',
    'resource', 'table', 'w3x2lni', 'trigger', '.vscode/tests', '.vscode/build']) {
    fs.mkdirSync(at(sub), { recursive: true });
  }
  for (const file of ['production.mjs', 'production-plan.mjs']) {
    fs.copyFileSync(path.join(scripts, file), at('../scripts/' + file));
  }
  fs.writeFileSync(at('../scripts/local-tools.json'), JSON.stringify({ project: 'game' }));
  fs.writeFileSync(at('tools/local-tools.json'), JSON.stringify({ w2l: json(path.join(source, 'tools/local-tools.json')).w2l }));
  for (const file of [xlsx, 'map/script/game/map/thief/flow.lua', 'tools/import-tab-data.lua', 'tools/import-tab-data.mjs',
    ...['game-flow', 'wave-monsters', 'final-hero-text', 'final-skills'].map(name => 'tools/data/' + name + '.lua')]) {
    fs.copyFileSync(path.join(source, file), at(file));
  }
  for (const file of ['.w3x', ...regions]) fs.writeFileSync(at(file), '');
  fs.writeFileSync(at('.vscode/tests/path-audit.mjs'), 'console.log(JSON.stringify({deferred: []}))');
  fs.writeFileSync(at('tools/test-thief.ps1'), `param([string]$Scope)
if (Test-Path './fail') { throw 'fixture test failure' }
Write-Output 'TESTS_OK count=3'`);
  fs.writeFileSync(at('tools/game.ps1'), `param([string]$Action,[switch]$VerifyPackage,[switch]$SkipBuild)
Add-Content -Encoding Ascii -Path ./actions.txt -Value $Action
if ($Action -eq 'Launch' -and !$SkipBuild) { throw 'duplicate build' }
if ($Action -eq 'Build') {
    if (!$VerifyPackage) { throw 'missing package checks' }
    $build = (Resolve-Path ./.vscode/build).Path
    $map = Join-Path $build new_SLK.w3x
    Set-Content -Path $map -Value 'fixture map'
    Set-Content -Path (Join-Path $build report.log) -Value 'fixture report'
    @{ map=$map; build=$build; builtAt=[datetime]::UtcNow.ToString('o'); sha256=(Get-FileHash $map).Hash } |
        ConvertTo-Json | Set-Content -Encoding UTF8 ./.vscode/logs/last-build.json
    Write-Output 'PACKAGE_OK count=2'
}`);
  function run(action, status = 0) {
    const child = spawnSync(process.execPath, ['scripts/production.mjs', action], { cwd: dir, encoding: 'utf8', windowsHide: true });
    if (child.error) throw child.error;
    assert.equal(child.status, status, child.stdout + child.stderr);
    return child.stdout + child.stderr;
  }
  return { at, run, report: () => json(at('.vscode/logs/last-production.json')) };
}

test('Plan is read-only, Quick backs up and exports changed flow, lock and test failures block Build', t => {
  const { at, run, report } = fixture(t);
  const flow = at('tools/data/game-flow.lua');
  fs.writeFileSync(flow, fs.readFileSync(flow, 'utf8').replace(/return\s*\{/, 'return { production_test_marker=9371,'));
  const tree = () => fs.readdirSync(at('..'), { recursive: true }).sort().map(name => {
    const file = at('../' + name);
    const stat = fs.statSync(file);
    return [name, stat.mtimeMs, stat.isFile() && fileHash(file)];
  });
  const before = tree();
  const original = fileHash(at(xlsx));
  run('Plan');
  assert.deepEqual(tree(), before);
  run('Quick');
  assert.equal(report().exported, true);
  assert.equal(fileHash(path.join(report().backup, 'xlsx.lua')), original);
  assert.match(fs.readFileSync(at(xlsx), 'utf8'), /production_test_marker/);
  run('Quick');
  assert.equal(report().exported, false);
  assert.equal(report().scope, 'core');

  const state = at('.vscode/logs/production-state.json');
  const checked = fileHash(state);
  fs.writeFileSync(at('map/loot_field.lua'), 'return {}');
  fs.writeFileSync(at('fail'), '');
  run('Build', 1);
  assert.equal(report().scope, 'gear');
  assert.match(report().error, /fixture test failure/);
  assert.equal(fileHash(state), checked);
  assert.equal(fs.existsSync(at('actions.txt')), false);
  const lock = at('.vscode/mcp-operation.lock');
  fs.writeFileSync(lock, '{"token":"someone-else"}', { flag: 'wx' });
  assert.match(run('Build', 1), /mcp-operation\.lock/);
  assert.equal(json(lock).token, 'someone-else');
});

test('Play reuses only an intact verified map and rebuilds after source changes', t => {
  // The production runner rejects Play while the user has Warcraft open, before launching any stub.
  const guard = spawnSync('powershell.exe', ['-NoProfile', '-Command',
    'if (Get-Process -Name war3 -ErrorAction SilentlyContinue) { exit 55 }; exit 0'], { windowsHide: true });
  if (guard.status === 55) return t.skip('Warcraft is already running');
  const { at, run, report } = fixture(t);
  const play = reuse => {
    run('Play');
    assert.equal(report().reusedMap, reuse);
  };
  play(false);
  play(true);
  fs.appendFileSync(at('.vscode/build/new_SLK.w3x'), 'corrupt');
  play(false);
  fs.writeFileSync(at('map/interaction.lua'), 'return {}');
  play(false);
  assert.deepEqual(fs.readFileSync(at('actions.txt'), 'ascii').trim().split(/\r?\n/),
    ['Check', 'Build', 'Launch', 'Check', 'Launch', 'Check', 'Build', 'Launch', 'Check', 'Build', 'Launch']);
});
