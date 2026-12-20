import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const args=process.argv.slice(2);
const flowOnly=args.includes('--flow-only');
const source=args.find(a=>!a.startsWith('--')) ?? (flowOnly ? root : undefined);
if(!source) {
 console.error('Usage: node tools/import-tab-data.mjs "<tab source directory>" [--analyze|--capture-base], or --flow-only');
 process.exit(1);
}
if(flowOnly && args.some(a=>a==='--analyze'||a==='--capture-base')) throw new Error('--flow-only cannot be combined with --analyze or --capture-base');
const mode=flowOnly?'flow':args.includes('--analyze')?'analyze':args.includes('--capture-base')?'capture':'import';
if(!fs.existsSync(source)) throw new Error(`Tab source directory does not exist: ${source}`);
const files=[];
function walk(dir){for(const e of fs.readdirSync(dir,{withFileTypes:true})){
 const p=path.join(dir,e.name);if(e.isDirectory())walk(p);else if(/\.(lua|ini)$/.test(p)&&!/(?:xlsx|plan_data)\.lua$/.test(p))files.push(p);
}}
walk(path.join(root,'map/script'));
const literals=new Set();
const roots={units:new Set(['英雄模板','野狼']),skills:new Set(['怀特的腿']),models:new Set(['绵羊','女英雄'])};
// Tokenize strings and comments together: '--' inside a Lua string is not a comment.
const tokens=/--\[(=*)\[[\s\S]*?\]\1\]|--[^\r\n]*|"(?:\\[\s\S]|[^"\\])*"|'(?:\\[\s\S]|[^'\\])*'|\[(=*)\[[\s\S]*?\]\2\]/g;
for(const file of files){
 const text=fs.readFileSync(file,'utf8');
 for(const m of text.matchAll(tokens)){
  const t=m[0];if(t.startsWith('--'))continue;
  let value;
  if(t[0]==='['){const open=t.match(/^\[(=*)\[/)[0];value=t.slice(open.length,-open.length);}
  else value=t.slice(1,-1).replace(/\\([\\'"nrt])/g,(_,c)=>({n:'\n',r:'\r',t:'\t'}[c]??c));
  if(value.length>0&&value.length<=200)literals.add(value);
 }
 const code=text.replace(tokens,t=>t.startsWith('--')?t.replace(/[^\r\n]/g,' '):t);
 const patterns={
  units:/\b(?:create_unit_fromxls|createHero|create_unit)\s*\(\s*(['"])([^'"\r\n]+)\1/g,
  skills:/\b(?:add_skill|find_skill|remove_skill|async_create_skill|create_skill)\s*\(\s*(['"])([^'"\r\n]+)\1|\bgame\.(?:skill\s*\[\s*|item\.(?:create|new)\s*\(\s*)(['"])([^'"\r\n]+)\3/g,
  models:/\badd_model\s*\(\s*(['"])([^'"\r\n]+)\1|\bchange_target_model\s*=\s*(['"])([^'"\r\n]+)\3/g,
 };
 for(const [kind,pattern] of Object.entries(patterns))for(const m of code.matchAll(pattern))roots[kind].add(m[2]??m[4]);
}
const logDir=path.join(root,'.vscode/logs');fs.mkdirSync(logDir,{recursive:true});
if(mode==='capture')fs.mkdirSync(path.join(root,'tools/data'),{recursive:true});
const usage=path.join(logDir,'xlsx-usage-literals.lua');
const quote=s=>JSON.stringify(s).replace(/\\u([0-9a-f]{4})/gi,(_,h)=>String.fromCharCode(parseInt(h,16)));
const set=t=>'{\n'+[...t].sort().map(s=>`[${quote(s)}]=true,`).join('\n')+'\n}';
fs.writeFileSync(usage,'return {literals='+set(literals)+',units='+set(roots.units)+',skills='+set(roots.skills)+',models='+set(roots.models)+'}\n','utf8');
const config=JSON.parse(fs.readFileSync(path.join(root,'tools/local-tools.json'),'utf8').replace(/^\uFEFF/,''));
const lua=path.join(path.dirname(config.w2l),'bin/w3x2lni-lua.exe');
const result=spawnSync(lua,[path.join(root,'tools/import-tab-data.lua'),root,path.resolve(source),usage,mode],{cwd:root,encoding:'utf8'});
if(result.error)throw result.error;
process.stdout.write(result.stdout??'');process.stderr.write(result.stderr??'');process.exitCode=result.status??1;
