-- Run with the W2l bundled Lua interpreter from the project root.
-- The map enables mdx_squf; validate both source geometry and the optimized asset.
local file=assert(io.open('resource/UI/thief/tower-range.mdx','rb'))
local source=file:read('a');file:close()
local expected_texture=[[ReplaceableTextures\TeamColor\TeamColor00.blp]]
local function verify(model,optimized)
 assert(model:sub(1,4)=='MDLX','Range indicator is not an MDX')
 local function u(p)return (string.unpack('<I4',model,p))end
 local function f(p)return (string.unpack('<f',model,p))end
 local p,geosets,materials,bones,sequences,textures=5,0,0,0,0,0
 local radius,minx,maxx,miny,maxy=0,math.huge,-math.huge,math.huge,-math.huge
 while p<=#model do
  local tag=model:sub(p,p+3);local size=u(p+4);local start,finish=p+8,p+8+size
  assert(finish-1<=#model,'Invalid MDX chunk size')
  assert(tag~='GLBS' and tag~='GEOA' and tag~='TXAN','The range boundary cannot pulse or animate its texture')
  if tag=='VERS' then assert(u(start)==800)
  elseif tag=='SEQS' then
   assert(size==132 and model:sub(start,start+79):match('^[^%z]*')=='Stand')
   assert(u(start+80)==0 and u(start+84)==1000 and u(start+92)==0,'Stand must be a fixed looping sequence')
   sequences=sequences+1
  elseif tag=='TEXS' then
   assert(size==268 and u(start)==0)
   assert(model:sub(start+4,start+263):match('^[^%z]*')==expected_texture,'Range material must use the solid native red texture')
   textures=textures+1
  elseif tag=='MTLS' then
   assert(size==48 and u(start)==48 and model:sub(start+12,start+15)=='LAYS' and u(start+16)==1)
   local layer=start+20
   assert(u(layer)==28 and u(layer+4)==2 and u(layer+8)==0x31 and u(layer+12)==0)
   assert(math.abs(f(layer+24)-.88)<1e-6,'Range boundary alpha must be constant')
   materials=materials+1
  elseif tag=='BONE' then
   assert(size==104 and u(start)==96,'Range bone must not contain scale, translation or rotation tracks')
   assert(u(start+84)==0 and u(start+88)==0xffffffff)
   bones=bones+1
  elseif tag=='PIVT' then assert(size==12 and f(start)==0 and f(start+4)==0 and f(start+8)==0)
  elseif tag=='GEOS' then
   local q=start
   while q<finish do
    local length=u(q);assert(length>0 and q+length<=finish)
    assert(model:sub(q+4,q+7)=='VRTX');local count=u(q+8);assert(count==256)
    for i=0,count-1 do
     local v=q+12+i*12;local x,y,z=f(v),f(v+4),f(v+8);local r=math.sqrt(x*x+y*y)
     assert(z==0,'The mesh stays at zero height; runtime supplies a fixed terrain offset')
     assert(r<=100.00001 and r>=97,'Geometry must stay within the true attack boundary')
     if not optimized then assert(math.abs(r-(i%2==0 and 100 or 98.5))<.00001)end
     if optimized and i%2==0 then assert(r>=99.5,'Packed rim quantization cannot visibly shrink the range boundary')end
     radius=math.max(radius,r);minx=math.min(minx,x);maxx=math.max(maxx,x);miny=math.min(miny,y);maxy=math.max(maxy,y)
    end
    geosets=geosets+1;q=q+length
   end
  end
  p=finish
 end
 assert(p==#model+1 and geosets==1 and materials==1 and bones==1 and sequences==1 and textures==1)
 assert(math.abs(radius-100)<1e-6 and minx==-100 and maxx==100 and miny==-100 and maxy==100,
  'Source and packed optimization must preserve a 100-unit outer boundary')
 return radius
end
local source_radius=verify(source,false)
local optimized=require('w3xparser').mdxopt(source)
local optimized_radius=verify(optimized,true)
print(('PASS: static 128-segment tower boundary, radii %.6f/%.6f before/after MDX optimization, solid native texture, fixed alpha and no animation tracks'):format(source_radius,optimized_radius))
