import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const walk = dir => fs.readdirSync(dir, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(path.join(dir, e.name)) : [path.join(dir, e.name)]);
const files = walk(path.join(root, 'map')).filter(p => p.endsWith('.lua'));
const unresolved = [];
let references = 0;
for (const file of files) {
  const source = fs.readFileSync(file, 'utf8').replace(/--\[(=*)\[[\s\S]*?\]\1\]|--[^\r\n]*/g, s => s.replace(/[^\r\n]/g, ' '));
  const regex = /\brequire\s*(?:\(\s*(['"])([^'"\r\n]+)\1\s*\)|(['"])([^'"\r\n]+)\3)/g;
  for (const match of source.matchAll(regex)) {
    const name = match[2] || match[4];
    if (name.startsWith('jass.') || name === 'ffi') continue;
    references++;
    const sub = name.replaceAll('.', '/');
    const candidates = [`map/${sub}.lua`, `map/${sub}/init.lua`, `map/script/${sub}.lua`, `map/script/${sub}/init.lua`, `map/script/core/${sub}.lua`, `map/script/core/${sub}/init.lua`];
    if (!candidates.some(p => fs.existsSync(path.join(root, p)))) unresolved.push({ file: path.relative(root, file), line: source.slice(0, match.index).split('\n').length, module: name });
  }
}
// The user explicitly deferred the independent contract XP configuration.
const deferred = unresolved.filter(r => r.module === 'data.契约升级经验表');
const errors = unresolved.filter(r => r.module !== 'data.契约升级经验表');
console.log(JSON.stringify({ luaFiles: files.length, literalProjectReferences: references, errors, deferred }, null, 2));
process.exitCode = errors.length ? 1 : 0;

