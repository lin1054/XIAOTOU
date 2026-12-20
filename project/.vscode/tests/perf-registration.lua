local R=dofile('map/script/game/map/damage/registry.lua')
local native,created,destroyed,queue=0,0,0,{}
local function create()created=created+1;return {units={}}end
local function register(t,u)assert(not t.dead and not t.units[u]);t.units[u]=true;native=native+1 end
local function destroy(t)assert(not t.dead);t.dead=true;destroyed=destroyed+1;for _ in pairs(t.units)do native=native-1 end end
local registry=R.new(create(),create,destroy,register,function(fn)queue[#queue+1]=fn end)
local keep={}
for i=1,46 do keep[i]={};registry:add(keep[i]);registry:add(keep[i])end
local peak=0
for i=1,10000 do
 local u={};registry:add(u);registry:remove(u);registry:remove(u)
 peak=math.max(peak,native)
 local batch=queue;queue={};for _,fn in ipairs(batch)do fn()end
 assert(native<=46+127,'Stale native events must remain bounded after deferred cleanup')
end
local active,stale,rebuilds=registry:stats()
assert(active==46 and stale==10000%128 and created-destroyed==1 and rebuilds==78)
for _,u in ipairs(keep)do registry:add(u)end;assert(native==active+stale)
-- No rebuild storm when there are >1000 live units.
local before=created
for i=1,1500 do registry:add({})end
assert(created==before)
print(('PASS: 10000 spawn/remove cycles, live=46, native registrations=%d (old design 10046), peak before cleanup=%d, 78 deferred rebuilds, duplicate and >1000-live guards'):format(46+stale,peak))
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local handlers,triggers,tasks={},{},{}
local noop=function()end
game={unit={__index={}},damage={},player={},instance={}}
for i=1,16 do game.player[i]={handle=i} end
function game.instance:event_path()return function(name)return function(fn)handlers[name]=fn end end end
game.wait=function(_,fn)tasks[#tasks+1]=fn end
war3={CreateTrigger=function(action,condition)local t={events={},action=action,condition=condition};triggers[#triggers+1]=t;return t end,
 DestroyTrigger=function(t)assert(not t.dead);t.dead=true;t.events={} end}
jass={TriggerRegisterPlayerUnitEvent=noop,EVENT_UNIT_DAMAGED=1,EVENT_UNIT_ACQUIRED_TARGET=2,
 TriggerRegisterUnitEvent=function(t,h,kind)assert(not t.events[h]);t.events[h]=kind end}
log=noop
dofile('map/script/game/map/damage/unit.lua')()
local survivor={handle=1};handlers['单位-创建'](nil,survivor)
for i=2,129 do local u={handle=i};handlers['单位-创建'](nil,u);handlers['单位-移除'](nil,u)end
assert(#tasks==1,'One deferred cleanup is scheduled')
tasks[1]()
local live,obsolete=game.damage_registration_stats();assert(live==1 and obsolete==0)
local damage_events=0
for _,t in ipairs(triggers)do for h,kind in pairs(t.events)do if kind==1 then assert(h==1);damage_events=damage_events+1 end end end
assert(damage_events==1,'Actual damage initializer wires the bounded registry and retains survivor exactly once')
game.register_damage_event(survivor);assert(select(1,game.damage_registration_stats())==1)
print('PASS: actual damage module creation/removal hooks, deferred rebuild and survivor registration')
