package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
assert(math.abs(math.sin(90)-1)<1e-6 and math.abs(math.cos(180)+1)<1e-6,'Use production degree-based math')
local M=require 'game.map.thief';local Cut=require 'game.map.thief.cut'
H.begin(M);local s=H.p.thief
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
local origin=s.hero:get_point()
local function created()
 local count=0;for _,e in ipairs(H.effects)do if e.data.model=='947.mdx' then count=count+1 end end;return count
end
local function angle(effect)
 local p=effect.point;local c=s.hero:get_point();return math.atan(p[2]-c[2],p[1]-c[1])%360
end
local function check_orbits()
 local p=Cut.profile(s)
 for i,effect in ipairs(s.cut_effects)do
  assert(not effect.removed and effect.data.model=='947.mdx' and math.abs(effect.size-p.size)<1e-6 and effect.high==80)
  assert(effect.data.time==nil and effect.animation=='Stand','Blades persist and loop Stand')
  local track=math.floor((i-1)/p.blades)+1
  assert(math.abs(effect.point:distance(s.hero:get_point())-p.radii[track])<1e-6)
  assert(math.abs((effect.facing-angle(effect)-90+180)%360-180)<1e-6,'Tangent facing follows the reference')
 end
end
s.skills.cut=true;H.advance(100,10)
assert(#s.cut_effects==2 and created()==2,'Learning cut creates persistent blades without enemies')
assert(math.abs(s.cut_effects[1].point:distance(s.cut_effects[2].point)-600)<1e-6,'Base blades are opposite on the level-one radius')
local first=s.cut_effects[1];local timer=s.cut_timer;local previous=first.point
assert(timer.interval==30)
local quadrants={}
for _=1,28 do
 H.advance(100,10);check_orbits()
 assert(first==s.cut_effects[1] and previous:distance(first.point)>1)
 local p=first.point;quadrants[(p[1]>origin[1] and 1 or 0)+(p[2]>origin[2] and 2 or 0)]=true;previous=p
end
assert(quadrants[0] and quadrants[1] and quadrants[2] and quadrants[3])
assert(created()==2 and s.cut_timer==timer)
s.vars['守护剑刃刀片数量']=2;s.vars['守护剑刃轨道数量']=1;H.advance(30,10)
assert(#s.cut_effects==8 and created()==8 and first==s.cut_effects[1]);check_orbits()
local outer,inner=angle(s.cut_effects[1]),angle(s.cut_effects[5])
H.advance(30,10)
assert(math.abs((angle(s.cut_effects[1])-outer)%360-4)<1e-6)
assert(math.abs((inner-angle(s.cut_effects[5]))%360-4)<1e-6,'Inner orbit rotates in reverse')
local phase=s.cut_orbit.phase;s.skill_levels.cut=5;H.advance(30,10)
assert(math.abs((s.cut_orbit.phase-phase)%360-5.2)<1e-6,'Levels increase speed without resetting phase')
assert(math.abs(first.speed-1.04)<1e-6)
assert(#s.cut_effects==24 and s.cut_effects[1]==first,'Higher level adds blades and keeps existing effects')
s.stats.area=50;s.vars['守护剑刃技能范围']=20;s.vars['守护剑刃血色回血']=1;H.advance(30,10);check_orbits()
assert(math.abs(Cut.profile(s).range-1190)<1e-6 and first.color[2]==80,'Area changes track geometry and blood upgrade tints the existing model')
s.hero:set_point_mover2(H.point(origin[1]+700,origin[2]-400));H.advance(30,10);check_orbits()
assert(first.point:distance(previous)>500,'Orbit follows hero movement')
local old={table.unpack(s.cut_effects)}
s.skill_levels.cut=1
s.vars['守护剑刃刀片数量']=0;s.vars['守护剑刃轨道数量']=0;s.stats.area=0;s.vars['守护剑刃技能范围']=0;s.vars['守护剑刃血色回血']=0
H.advance(30,10);assert(#s.cut_effects==2 and s.cut_effects[1]==first);check_orbits()
for i=3,#old do assert(old[i].removed)end
local enhancements=M.config.enhancements
M.rules.apply(s,enhancements['守护剑刃_强化效果6'].effect)
H.advance(30,10)
assert(Cut.profile(s).tracks==2 and #s.cut_effects==4,'Inner-band enhancement displays two blade rings')
check_orbits()
local inner_blade=s.cut_effects[3]
M.rules.apply(s,enhancements['守护剑刃_强化效果8'].effect)
H.advance(30,10)
local enhanced=Cut.profile(s)
assert(enhanced.tracks==3 and #s.cut_effects==6,'Outer-band enhancement displays three blade rings')
assert(enhanced.radii[2]<enhanced.radii[1] and enhanced.radii[1]<enhanced.radii[3],'Enhanced rings have distinct radii')
assert(s.cut_effects[1]==first and s.cut_effects[3]==inner_blade and s.cut_timer==timer,'Upgrading keeps the existing rings and timer')
assert(enhanced.pulse_interval==.5,'Extra visual rings preserve the base pulse interval')
check_orbits()
local function cleared(effects,old_timer)
 assert(not s.cut_effects and not s.cut_timer and not s.cut_orbit and old_timer.removed)
 for _,e in ipairs(effects)do assert(e.removed)end
end
old=s.cut_effects;timer=s.cut_timer;s.hero:kill();cleared(old,timer)
s.hero:revive(origin);H.advance(100,10);assert(#s.cut_effects==6,'Revive restores all three learned rings');check_orbits()
old=s.cut_effects;timer=s.cut_timer;s.skills.cut=nil;H.advance(100,10);cleared(old,timer)
s.skills.cut=true;H.advance(100,10)
old=s.cut_effects;timer=s.cut_timer;s.support_mode=true;H.advance(100,10);cleared(old,timer)
s.support_mode=false;H.advance(100,10)
old=s.cut_effects;timer=s.cut_timer;M.finish(true,'cut orbit test');cleared(old,timer)
H.advance(500,10);assert(not s.cut_effects and not s.cut_timer)

-- Validate the actual model geometry rather than the stale MODL extents.
local function read(path)local f=assert(io.open('resource/'..path:gsub('\\','/'),'rb'));local b=f:read('a');f:close();return b end
local ring=read('189.mdx');assert(ring:sub(1,4)=='MDLX')
ring=require('w3xparser').mdxopt(ring)
local radius,geosets=0,0
local offset=5
while offset<=#ring do
 local tag=ring:sub(offset,offset+3);local size=string.unpack('<I4',ring,offset+4)
 local start,finish=offset+8,offset+8+size
 assert(finish-1<=#ring,'Invalid model chunk')
 if tag=='GEOS' then
  local p=start
  while p<finish do
   local length=string.unpack('<I4',ring,p)
   assert(length>0 and p+length<=finish)
   assert(ring:sub(p+4,p+7)=='VRTX')
   local count=string.unpack('<I4',ring,p+8)
   for i=0,count-1 do local x,y=string.unpack('<ff',ring,p+12+i*12);radius=math.max(radius,math.sqrt(x*x+y*y))end
   geosets=geosets+1;p=p+length
  end
 elseif tag=='TEXS' then
  for p=start,finish-268,268 do
   local path=ring:sub(p+4,p+263):match('^[^%z]*')
   if path~='' then assert(#read(path)>0,'Missing warning circle texture')end
  end
 end
 offset=finish
end
assert(geosets==2 and math.abs(radius-538.4161958931028)<1e-6,'Keep the original 189 effect geometry intact; tower rims have an independent static model')
local blade=read('947.mdx');assert(blade:sub(1,4)=='MDLX')
for _,path in ipairs({'textures/Gondar_T2.blp','aztextures/AZ_Shockwave1U.blp','aztextures/AZ_Crack7Z.blp','aztextures/AZ_Crack7E.blp',
 'textures/flare2.blp','textures/Dust3.blp','textures/Flame4.blp','textures/RockParticle.blp','textures/LavaLump2.blp'})do assert(#read(path)>0)end
print('PASS: one, two and three learned rings, reference radii and counter-rotation, stable pulse interval, blood tint, movement and lifecycle; 189 geometry/textures match')
