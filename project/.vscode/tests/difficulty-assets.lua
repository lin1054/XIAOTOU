-- Optional: <project root> <W2l root> --packed
local root=arg[1] or '.'
local manifest={
 {name='difficulty-node.tga',width=96,height=96,node=true},
 {name='difficulty-node-hover.tga',width=96,height=96,node=true},
 {name='difficulty-node-selected.tga',width=96,height=96,node=true},
 {name='difficulty-village.tga',width=1024,height=1024},
 {name='attributes-body.tga',width=128,height=128},
 {name='attributes-row.tga',width=128,height=128},
 {name='attributes-rule.tga',width=128,height=128},
 {name='attributes-header.tga',width=128,height=128},
}
local function read(path)local f=assert(io.open(path,'rb'),'Missing difficulty asset: '..path);local b=f:read('a');f:close();return b end
local function rgba(b,w,x,y)local i=19+(y*w+x)*4;local blue,green,red,alpha=b:byte(i,i+3);return red,green,blue,alpha end
for _,a in ipairs(manifest)do
 a.path='UI/thief/'..a.name;a.bytes=read(root..'/resource/'..a.path)
 local b=a.bytes
 assert(#b==18+a.width*a.height*4,'Unexpected difficulty payload: '..a.path)
 assert(b:byte(1)==0 and b:byte(2)==0 and b:byte(3)==2,'Expected raw true-color TGA')
 assert(string.unpack('<I2',b,13)==a.width and string.unpack('<I2',b,15)==a.height,'Unexpected difficulty dimensions')
 assert(b:byte(17)==32 and b:byte(18)==0x28,'Expected top-left BGRA32 with alpha')
 if a.node then
  local _,_,_,edge=rgba(b,a.width,0,0);local r,g,bl,center=rgba(b,a.width,48,48)
  assert(edge==0 and center==255 and r+g+bl<150,'Medallion needs transparent edge and opaque dark face')
  local _,_,_,outer=rgba(b,a.width,48,4)
  if a.name=='difficulty-node-selected.tga' then assert(outer>0 and outer<255,'Selected node must have a soft alpha glow') end
 end
end
assert(manifest[1].bytes~=manifest[2].bytes and manifest[2].bytes~=manifest[3].bytes,'Node states must be distinct')
print('PASS: difficulty map, medallions and four detail textures, BGRA32/top-left, alpha edges and distinct states')
if arg[3]=='--packed' then
 local tool=assert(arg[2]);package.path=tool..'/script/?.lua;'..tool..'/script/?/init.lua;'..package.path
 package.cpath=tool..'/bin/?.dll;'..package.cpath
 local ok,fs=pcall(require,'bee.filesystem');if not ok then require('filesystem');fs=_G.fs end
 local storm=require('ffi.stormlib');local archive=assert(storm.open(fs.path(root..'/.vscode/build/new_SLK.w3x'),true))
 for _,a in ipairs(manifest)do
  local packed=assert(archive:load_file(a.path:gsub('/','\\')),'Missing packed difficulty asset: '..a.path)
  assert(packed==a.bytes,'Packed difficulty asset differs: '..a.path)
 end
 assert(archive:load_file('resource\\fonts.ttf')==read(root..'/resource/fonts.ttf'),'Packaged difficulty TTF is missing or changed')
 archive:close();print('PASS: all eight difficulty textures and resource/fonts.ttf in built map match source bytes')
end
