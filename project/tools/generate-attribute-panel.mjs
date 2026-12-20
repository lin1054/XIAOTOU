import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const dir=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../resource/UI/thief');
fs.mkdirSync(dir,{recursive:true});
// Small opaque UI gradients, stretched by native backdrop controls.
for(const [name,top,bottom,border] of [
 ['attributes-body',[27,30,34],[15,18,22],null],
 ['attributes-card',[33,37,42],[23,27,32],[61,65,68]],
 ['attributes-header',[48,47,42],[28,31,35],null],
 ['attributes-rule',[100,87,62],[100,87,62],null],
 ['attributes-row',[38,43,48],[38,43,48],null],
]) {
 const w=128,h=128,b=Buffer.alloc(18+w*h*4);b[2]=2;b.writeUInt16LE(w,12);b.writeUInt16LE(h,14);b[16]=32;b[17]=0x28;
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  const rgb=border&&(x===0||x===w-1||y===0||y===h-1)?border:top.map((v,i)=>Math.round(v+(bottom[i]-v)*y/(h-1)));
  const p=18+(y*w+x)*4;b[p]=rgb[2];b[p+1]=rgb[1];b[p+2]=rgb[0];b[p+3]=255;
 }
 const file=path.join(dir,name+'.tga');
 if(process.argv.includes('--check')){if(!fs.existsSync(file)||!fs.readFileSync(file).equals(b))throw Error('Asset differs: '+file);}
 else fs.writeFileSync(file,b);
}
console.log('PASS: five deterministic attribute panel textures');
