import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';

export const xlsx = 'map/script/xlsx.lua';
export const regions = ['excelData/区域数据.xlsx', 'tools/export-regions.ps1',
  'map/script/data/region_config.lua', 'map/script/data/region_rows.lua'];
export const scopes = ['flow', 'gear', 'skill', 'ui', 'combat', 'profile'];
export const sha = data => createHash('sha256').update(data).digest('hex');
export const fileHash = file => sha(fs.readFileSync(file));

// Track the actual build inputs, not archives, logs, or timestamps rewritten by W2L.
export function snapshot(root) {
  const files = {};
  function walk(rel) {
    const name = path.join(root, rel);
    for (const entry of fs.readdirSync(name, { withFileTypes: true })) {
      const sub = rel + '/' + entry.name;
      if (entry.isDirectory()) walk(sub);
      else if (entry.isFile()) files[sub] = fileHash(path.join(root, sub));
      else throw Error('请检查非普通文件 ' + sub);
    }
  }
  for (const dir of ['map', 'resource', 'table', 'w3x2lni', 'trigger', 'tools/data', '.vscode/tests']) walk(dir);
  for (const rel of ['.w3x', ...regions.slice(0, 2), 'tools/game.ps1', 'tools/local-tools.json',
    'tools/test-thief.ps1', 'tools/import-tab-data.lua', 'tools/import-tab-data.mjs']) {
    files[rel] = fileHash(path.join(root, rel));
  }
  return files;
}

export function changes(before, after) {
  const names = new Set([...Object.keys(before), ...Object.keys(after)]);
  return [...names].filter(name => before[name] !== after[name]).sort();
}

export function packageKey(files, root) {
  const inputs = Object.keys(files).sort().filter(key => !key.startsWith('.vscode/tests/') && key !== 'tools/test-thief.ps1');
  return sha(JSON.stringify([root, ...inputs.map(key => [key, files[key]])]));
}

export function chooseScope(action, requested, changed, firstRun) {
  if (['Verify', 'Release'].includes(action)) return 'all';
  if (requested !== 'auto') return requested;
  if (firstRun) return scopes.join(',');
  const selected = new Set();
  for (const file of changed) {
    const name = path.posix.basename(file);
    if (/^(map\/script\/(界面|ui)\/|resource\/ui\/)/i.test(file)) selected.add('ui');
    else if (/^(game-flow|flow|wave-monsters|spawning|monster_models|monster_reference|monsters)\.lua$/.test(name) || regions.includes(file)) selected.add('flow');
    else if (/^(interaction|inventory_slots|loot_field|technology|artifact_fusion|smart_cast)\.lua$/.test(name) || /\/item\/|UnitData\.ini|\/Unit\w+\.slk/.test(file)) selected.add('gear');
    else if (/^(final-skills|final-hero-text|learning(_v2)?|evolution|description|skill_test|talents|auxiliary)\.lua$/.test(name)) selected.add('skill');
    else if (/^(combat|projectiles|fixed_damage|formula|monster_skills|effects)\.lua$/.test(name) || file.includes('/damage/')) selected.add('combat');
    else if (name === 'cut.lua') { selected.add('skill'); selected.add('combat'); }
    else if (/^(archive|progression|treasure)\.lua$/.test(name)) selected.add('profile');
    else if (name === 'campaign.lua') { selected.add('gear'); selected.add('flow'); selected.add('profile'); }
    else if (file === xlsx && changed.some(k => k.startsWith('tools/data/'))) continue;
    else return scopes.join(','); // Shared rules and unknown files get every quick group.
  }
  return scopes.filter(name => selected.has(name)).join(',') || 'core';
}
