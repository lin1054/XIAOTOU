-- Real selector + real point/trig modules; only Warcraft native enumeration is stubbed.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local current='map/script/game/map/selector.lua'
local original='.vscode/backups/performance-20261101/map/script/game/map/selector.lua'
local baseline_path=arg[1]=='--baseline'and original or current
local native_math={Sin=math.sin,Cos=math.cos,Tan=math.tan,Asin=math.asin,Acos=math.acos,Atan2=math.atan}
local counters={}
local world,now
local function reset_counters()counters={enumerations=0,points=0,positions=0}end
reset_counters()
local function drain_add(group,filter)
 group.list={};group.cursor=1
 for _,u in ipairs(world)do if not u.removed and filter(u)then group.list[#group.list+1]=u.handle end end
end
local native={
 CreateGroup=function()return {list={},cursor=1}end,
 GroupEnumUnitsInRange=function(group,x,y,r)
  counters.enumerations=counters.enumerations+1
  drain_add(group,function(u)return (u.x-x)^2+(u.y-y)^2<=r*r end)
 end,
 FirstOfGroup=function(group)return group.list[group.cursor]or 0 end,
 GroupRemoveUnit=function(group,handle)
  assert(group.list[group.cursor]==handle);group.cursor=group.cursor+1
 end,
 GroupEnumUnitsInRect=function(group,rect)
  counters.enumerations=counters.enumerations+1
  drain_add(group,function(u)return u.x>=rect[1]and u.x<=rect[3]and u.y>=rect[2]and u.y<=rect[4]end)
 end,
 GetUnitX=function(handle)counters.positions=counters.positions+1;return handle.unit.x end,
 GetUnitY=function(handle)counters.positions=counters.positions+1;return handle.unit.y end,
 Location=function(x,y)return {x,y}end,
 ConvertUnitState=function(i)return i end,
}
for key,value in pairs(native_math)do native[key]=value end
package.preload['jass.common']=function()return native end
package.preload['jass.message']=function()return {}end
GetUnitX,GetUnitY=native.GetUnitX,native.GetUnitY
GroupEnumUnitsInRect=native.GroupEnumUnitsInRect
log={warn=function()end,error=function(message)error(message)end}
game={}
require 'game.util.math'
require 'game.core.point'
local make_point=game.point
local function unit(id,x,y)
 local u={id=id,x=x,y=y,alive=true,owner=id%3,hero=id%7==0,full_pickup=id%11==0,col=0,types={}}
 u.types['首领']=id%13==0;u.types['精英']=id%5==0
 u.handle={unit=u}
 function u:get_point()
  counters.points=counters.points+1
  return game.point(math.floor(.5+GetUnitX(self.handle)),math.floor(.5+GetUnitY(self.handle)))
 end
 function u:get_collision()return self.col end
 function u:is_alive()return self.alive and not self.removed end
 function u:has_restriction(name)return name=='无敌'and self.god or false end
 function u:is_hero()return self.hero end
 function u:is_type(name)return self.types[name]or false end
 function u:is_enemy(other)return self.owner~=other.owner end
 function u:is_ally(other)return self.owner==other.owner end
 function u:is_visible()return not self.hidden end
 function u:get_owner()return self.owner end
 return u
end
local function install(path,n)
 world={};now=0
 local registry={}
 for i=1,n or 80 do
  local u=unit(i,(i%9-4)*50,(math.floor(i/9)-4)*50)
  world[#world+1]=u;registry[u.handle]=u
 end
 game={point=make_point,clock=function()return now end,rnd={selector=function(_,n)return n end},
  unit={all_units_list=world,all_units=registry},rect={j_temp=function(rect)return rect end,map={-500,-500,500,500}},
  group={new=function()return {add_members=function(_,units)return units end}end}}
 game.unit.each=function()local i=0;return function()i=i+1;return world[i]end end
 game.unit.each_hero=function()
  local i=0;return function()repeat i=i+1 until not world[i]or world[i].hero;return world[i]end
 end
 assert(loadfile(path))()
 reset_counters()
 return game
end
local function ids(list)local values={};for _,u in ipairs(list)do values[#values+1]=u.id end;return table.concat(values,',')end
local function same(a,b,label)assert(ids(a)==ids(b),(label or '')..': '..ids(a)..' ~= '..ids(b))end
local function rect(x1,y1,x2,y2)return {x1,y1,x2,y2,get=function(r)return table.unpack(r)end}end
local function native_expected(x,y,r,reverse,predicate)
 local out={};for _,u in ipairs(world)do
  if not u.removed and (u.x-x)^2+(u.y-y)^2<=(r+32)^2 and(not predicate or predicate(u))then out[#out+1]=u end
 end
 if reverse then local n=#out;for i=1,n//2 do out[i],out[n-i+1]=out[n-i+1],out[i]end end
 return out
end
-- Optional one-time reproduction against the unchanged backup. The normal suite
-- is self-contained and never needs historical files to verify correctness.
if arg[1]=='--baseline'then
 install(original)
 local previous=game.selector():in_range(game.point(0,0),300):get()
 assert(#previous>50)
 assert(#game.selector():in_range(game.point(0,0),300):get()==0,'Baseline must reproduce the consumed-cache defect')
end

install(current)
local center=game.point(0,0)
local expected=native_expected(0,0,300,true)
same(game.selector():in_range(center,300):get(),expected,'Synchronous native order')
same(game.selector():in_range(center,300):get(),expected,'Repeated query must retain membership')
same(game.async_selector():in_range(center,300):get(),native_expected(0,0,300,false),'Asynchronous native order')
-- Equal sums are distinct circles, and filters never contaminate another query.
same(game.selector():in_range(game.point(200,0),100):get(),native_expected(200,0,100,true),'x+y+r key collision')
same(game.selector():in_range(center,300):add_filter(function(u)return u.id%2==0 end):get(),native_expected(0,0,300,true,function(u)return u.id%2==0 end))
same(game.selector():in_range(center,300):get(),expected,'Filter isolation')
local removed=world[1];removed.x=10000;removed.alive=false
local outsider=unit(1001,0,0);world[#world+1]=outsider;game.unit.all_units[outsider.handle]=outsider
local fresh=native_expected(0,0,300,true,function(u)return u:is_alive()end)
same(game.selector():in_range(center,300):get(),fresh,'Same-clock movement/death/spawn refresh')
now=30
same(game.selector():in_range(center,300):get(),fresh,'Next-frame refresh')
local god=world[2];god.god=true
local ordinary=game.selector():in_range(center,300):get()
local allow=game.selector():in_range(center,300):allow_god():allow_dead():get()
assert(#allow==#ordinary+1,'God/dead flags remain query-local')
god.god=nil

local function shape_query(kind,async)
 local q=async and game.async_selector()or game.selector()
 if kind=='range'then return q:in_range(center,300)
 elseif kind=='sector'then return q:in_sector(center,300,20,100)
 elseif kind=='line'then return q:in_line(game.point(-200,0),0,400,100)
 else return q:in_rect(rect(-210,-210,210,210))end
end
-- Nested filters and select callbacks can execute every native shape safely.
for _,kind in ipairs({'range','sector','line','rect'})do for _,async in ipairs({false,true})do
 local expected_shape=shape_query(kind,async):get()
 local called=false
 local actual=shape_query(kind,async):add_filter(function()
  if not called then
   called=true
   for _,other in ipairs({'rect','line','sector','range'})do assert(#shape_query(other,not async):get()>0)end
  end
  return true
 end):get()
 assert(called);same(actual,expected_shape,'Nested filter '..kind)
 local selected={};called=false
 shape_query(kind,async):select(function(u)
  selected[#selected+1]=u
  if not called then called=true;shape_query('rect',not async):get()end
 end)
 same(selected,expected_shape,'Nested callback '..kind)
end end
-- Both native branches retain their established circle/line/sector/rect edges.
install(current,4)
world[1].x,world[1].y=100,0;world[2].x,world[2].y=100.1,0
world[3].x,world[3].y=0,100;world[4].x,world[4].y=0,101
assert(ids(game.selector():in_range(center,100):get())=='1,3','Small-world exact range edge')
assert(ids(game.selector():in_sector(center,100,45,90):get())=='1,3','Inclusive sector angles')
assert(ids(game.selector():in_line(game.point(0,0),0,200,100):get())=='1,2','Small-world line edge')
assert(ids(game.selector():in_rect(rect(0,0,100,100)):get())=='1,3','Inclusive rectangle edge')
-- Extras, first/count/group, custom comparators and iterable contracts remain intact.
local extra=world[1]
assert(game.selector():is(extra):first()==extra and game.selector():is(extra):count()==1)
assert(game.selector():in_range(center,100):count()==2)
same(game.selector():in_range(center,100):get_group(),{world[1],world[3]})
local chosen=game.selector():in_range(center,100):sort_nearest(center):set_sorter(function(a,b)return a.id>b.id end):get()
assert(ids(chosen)=='3,1','Custom sorter replaces built-in metadata')

install(current,80)
for _,u in ipairs(world)do u.x,u.y=10000,10000 end
world[1].x,world[1].y=100,0;world[2].x,world[2].y=132.1,0
world[3].x,world[3].y=0,100;world[4].x,world[4].y=0,132.1
assert(ids(game.selector():in_range(center,100):get())=='3,1','Native broad-phase padding unchanged')
assert(ids(game.selector():in_sector(center,100,45,90):get())=='3,1','Native inclusive sector angles')
assert(ids(game.selector():in_line(game.point(0,0),0,200,100):get())=='2,1','Native line edge')
assert(ids(game.selector():in_rect(rect(0,0,100,100)):get())=='1,3','Native inclusive rectangle edge')

-- Keep table.sort and its tie semantics; compare every builtin against a fresh
-- legacy query including equal distances and priority combinations.
local methods={'sort_nearest','sort_nearest_hero','sort_nearest_rune','sort_nearest_boss','sort_nearest_type_hero'}
-- This is the original public comparator contract: priority checks followed by
-- live point multiplication. It gives an independent sorting/call-count oracle
-- even when the pre-change backup is not installed.
local function legacy_sorter(method,p)
 return function(a,b)
  if method=='sort_nearest_hero'or method=='sort_nearest_type_hero'then
   if a:is_hero()and not b:is_hero()then return true end
   if not a:is_hero()and b:is_hero()then return false end
  elseif method=='sort_nearest_rune'then
   if a.full_pickup and not b.full_pickup then return true end
   if not a.full_pickup and b.full_pickup then return false end
  elseif method=='sort_nearest_boss'then
   if a:is_type('首领')and not b:is_type('首领')then return true end
   if not a:is_type('首领')and b:is_type('首领')then return false end
   if a:is_type('精英')and not b:is_type('精英')then return true end
   if not a:is_type('精英')and b:is_type('精英')then return false end
  end
  return a:get_point()*p<b:get_point()*p
 end
end
local counts={}
for _,method in ipairs(methods)do
 install(baseline_path,200);local p=game.point(0,0)
 local q=game.selector():in_range(p,1000)
 if baseline_path==original then q[method](q,p)else q:set_sorter(legacy_sorter(method,p))end
 local old=q:get();local old_ids=ids(old);local old_points=counters.points
 install(current,200);p=game.point(0,0);q=game.selector():in_range(p,1000);q[method](q,p)
 local updated=q:get()
 assert(ids(updated)==old_ids,'Priority/tie order changed: '..method)
 assert(counters.points==200 and old_points>200,'Distance keys must require one position per unit')
 counts[method]={before=old_points,after=counters.points}
end
-- A reused sorter observes positions afresh; standalone sorter calls still work.
local q=game.selector():in_range(game.point(0,0),1000):sort_nearest(game.point(0,0))
q:get();world[1].x,world[1].y=0,0
assert(q:first()==world[1]and q.sorter(world[1],world[2]))
local before=counts.sort_nearest.before
print(('PASS: real selector isolation, repeated/equal-sum/moving/dead/spawned queries, native reentrancy for four shapes, order/ties and contracts; nearest sorting position reads %d -> %d for 200 units'):format(before,counts.sort_nearest.after))
-- Repeat a representative sorted query for a reproducible Lua-only CPU baseline.
-- Native enumeration here is a stub; these timings are not in-game FPS evidence.
local times={}
for index,path in ipairs({baseline_path,current})do
 install(path,200);local p=game.point(0,0)
 collectgarbage('collect');local started=os.clock()
 for i=1,1000 do
  now=i*101
  local query=game.selector():in_range(p,1000)
  if index==1 and baseline_path==current then query:set_sorter(legacy_sorter('sort_nearest',p))else query:sort_nearest(p)end
  query:get()
 end
 times[#times+1]=os.clock()-started
end
print(('BENCH: 1000 fresh 200-unit sorted queries, Lua/native-stub CPU %.4fs -> %.4fs; enumeration counts remain one per query'):format(times[1],times[2]))
