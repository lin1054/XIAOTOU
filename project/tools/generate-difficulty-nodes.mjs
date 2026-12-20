// Geometric medallions; labels remain live UI text. node tools/generate-difficulty-nodes.mjs [--check]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const output=path.join(root,'resource/UI/thief');
const check=process.argv.includes('--check');
const size=96;
const mix=(a,b,t)=>a.map((v,i)=>Math.round(v+(b[i]-v)*Math.max(0,Math.min(1,t))));
const variants=[['difficulty-node.tga',0],['difficulty-node-hover.tga',1],['difficulty-node-selected.tga',2]];
function pixel(x,y,state){
 const dx=x-47.5,dy=y-47.5,r=Math.hypot(dx,dy),light=(-dx-dy)/95;
 if(r>47)return [0,0,0,0];
 if(r>38){
  const strength=state===2?125:state===1?55:0;
  return [232,166,49,Math.round(strength*Math.pow((47-r)/9,1.7))];
 }
 const edge=Math.max(0,Math.min(1,38.5-r));
 if(r>35.2){
  const base=state===2?[225,181,72]:state===1?[196,164,94]:[139,113,64];
  return [...mix(base,[255,237,169],light*.55+(38-r)*.07),Math.round(edge*255)];
 }
 if(r>33.6)return [34,28,17,255];
 if(r>32.5){
  const base=state===2?[247,217,130]:state===1?[180,155,99]:[116,97,61];
  return [...mix(base,[255,238,191],Math.max(0,light)*.5),255];
 }
 const face=state===2?[25,23,15]:state===1?[21,24,21]:[12,16,15];
 const shade=Math.max(0,1-r/34)*.4+Math.max(0,-dy/48)*.1;
 return [...mix(face,state===2?[71,55,24]:[36,43,34],shade),255];
}
fs.mkdirSync(output,{recursive:true});
for(const [name,state] of variants){
 const bytes=Buffer.alloc(18+size*size*4);bytes[2]=2;bytes.writeUInt16LE(size,12);bytes.writeUInt16LE(size,14);bytes[16]=32;bytes[17]=0x28;
 for(let y=0;y<size;y++)for(let x=0;x<size;x++){
  const [r,g,b,a]=pixel(x,y,state),i=18+(y*size+x)*4;
  bytes[i]=b;bytes[i+1]=g;bytes[i+2]=r;bytes[i+3]=a;
 }
 const target=path.join(output,name);
 if(check){if(!fs.existsSync(target)||!fs.readFileSync(target).equals(bytes))throw new Error(`Texture drift: ${target}`);}
 else fs.writeFileSync(target,bytes);
 console.log(`${check?'Checked':'Generated'} ${name} (${size}x${size}, BGRA32, alpha)`);
}
