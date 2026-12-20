-- Source assets by default. Optional: <project root> <W2l root> --packed.
-- These are deterministic UI textures, not edited screenshots or model assets.
local root=arg[1]or '.'
local manifest={
 {path='UI/thief/tooltip-gold-header.tga',width=256,height=128,
  top_left={191,178,45,255},top_right={253,235,54,255},bottom_left={32,31,23,255},bottom_right={32,31,23,255}},
 {path='UI/thief/tooltip-gold-section.tga',width=256,height=16,
  top_left={209,186,46,255},top_right={32,31,23,255},bottom_left={205,183,46,255},bottom_right={32,31,23,255}},
 {path='UI/thief/tooltip-gold-body.tga',width=8,height=8,
  top_left={32,31,23,255},top_right={32,31,23,255},bottom_left={32,31,23,255},bottom_right={32,31,23,255}},
}
local function read(path)
 local f=assert(io.open(path,'rb'),'Missing tooltip texture: '..path)
 local bytes=f:read('a');f:close();return bytes
end
local function pixel(bytes,width,x,y)
 local at=19+(y*width+x)*4
 local b,g,r,a=bytes:byte(at,at+3)
 return {r,g,b,a}
end
local function color(actual,expected,label)
 for channel=1,4 do assert(actual[channel]==expected[channel],'Tooltip texture color differs: '..label..' / channel '..channel)end
end
local function brightness(bytes,width,x,y)
 local rgba=pixel(bytes,width,x,y);return rgba[1]+rgba[2]+rgba[3]
end
local total=0
for _,entry in ipairs(manifest)do
 local bytes=read(root..'/resource/'..entry.path);entry.bytes=bytes
 assert(#bytes==18+entry.width*entry.height*4,'Unexpected texture size/payload: '..entry.path)
 assert(bytes:byte(1)==0 and bytes:byte(2)==0 and bytes:byte(3)==2,'TGA must be raw true-color with no ID/palette: '..entry.path)
 for i=4,12 do assert(bytes:byte(i)==0,'TGA palette/origin fields must be zero: '..entry.path)end
 assert(string.unpack('<I2',bytes,13)==entry.width and string.unpack('<I2',bytes,15)==entry.height,'Unexpected texture dimensions: '..entry.path)
 assert(bytes:byte(17)==32 and bytes:byte(18)==0x28,'TGA must be top-left BGRA32 with 8-bit alpha: '..entry.path)
 color(pixel(bytes,entry.width,0,0),entry.top_left,entry.path..' top-left')
 color(pixel(bytes,entry.width,entry.width-1,0),entry.top_right,entry.path..' top-right')
 color(pixel(bytes,entry.width,0,entry.height-1),entry.bottom_left,entry.path..' bottom-left')
 color(pixel(bytes,entry.width,entry.width-1,entry.height-1),entry.bottom_right,entry.path..' bottom-right')
 for at=22,#bytes,4 do assert(bytes:byte(at)==255,'Tooltip colors must be opaque for consistent native blending: '..entry.path)end
 if entry.path:find('header',1,true)then
  local x=math.floor(entry.width/2)
  assert(brightness(bytes,entry.width,x,0)>brightness(bytes,entry.width,x,entry.height-1)+300,'Header needs its gold-to-dark vertical gradient')
  assert(brightness(bytes,entry.width,0,0)<brightness(bytes,entry.width,entry.width-1,0),'Header right corner remains brighter than the icon side')
 elseif entry.path:find('section',1,true)then
  local y=math.floor(entry.height/2)
  assert(brightness(bytes,entry.width,0,y)>brightness(bytes,entry.width,entry.width-1,y)+200,'Section heading needs its left-to-right gold fade')
 else
  for y=0,entry.height-1 do for x=0,entry.width-1 do color(pixel(bytes,entry.width,x,y),entry.top_left,'uniform body')end end
 end
 total=total+#bytes
end
print(('PASS: 3 deterministic gold tooltip TGAs, exact dimensions/colors, opaque BGRA32/top-left, visible gradients and %d source bytes'):format(total))
if arg[3]=='--packed'then
 local tool=assert(arg[2],'Pass the W2l root for packed texture verification')
 package.path=tool..'/script/?.lua;'..tool..'/script/?/init.lua;'..package.path
 package.cpath=tool..'/bin/?.dll;'..package.cpath
 local ok,fs=pcall(require,'bee.filesystem')
 if not ok then require('filesystem');fs=_G.fs end
 local storm=require 'ffi.stormlib'
 local archive=assert(storm.open(fs.path(root..'/.vscode/build/new_SLK.w3x'),true),'Cannot open built map')
 for _,entry in ipairs(manifest)do
  assert(archive:load_file(entry.path:gsub('/','\\'))==entry.bytes,'Packaged tooltip texture differs from source: '..entry.path)
 end
 archive:close()
 print('PASS: all 3 gold tooltip textures are byte-identical in the built map')
end
