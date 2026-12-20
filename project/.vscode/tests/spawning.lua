package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
for id=2,4 do H.add_player(id) end
local M=require('game.map.thief');H.begin(M,9)
local P=require('game.map.thief.spawning');local C=M.config
local regions=require('data.region_config')
local names={'gg_rct_Arena_East','gg_rct_Arena_South','gg_rct_Arena_West','gg_rct_Arena_North'}
for _,s in ipairs(M.states) do s.opening_talent.options={'thief','bag'};M.action(s.player,'choose_talent',s.opening_talent.token,1) end
local s=M.states[1]
assert(P.near(s,0,0)[1]==0 and P.near(s,0,0)[2]==0,'Explicit zero coordinates survive')
assert(P.near(s,123,456)[1]==123 and P.near(s,123,456)[2]==456)
for _,state in ipairs(M.states) do
 local r=regions[names[state.id]]
 for i=1,100 do for _,p in ipairs({P.fixed(state),P.fixed(state,true),P.near(state),P.near(state,0,nil)}) do
  assert(p[1]>=r[1]+32 and p[1]<=r[3]-32 and p[2]>=r[2]+32 and p[2]<=r[4]-32,'All four lanes remain inside current arena')
 end end
end
-- Use real unit instances at known positions to verify closest/live/excluded selection.
local original=s.buildings
local mine=H.unit(H.enemy,'mine',game.point(3100,352));mine.thief_building_unit='gb00'
local front=H.unit(H.enemy,'front',game.point(4000,352));front.thief_building_unit='gbb1'
local back=H.unit(H.enemy,'back',game.point(5500,352));back.thief_building_unit='gbb5'
s.buildings={mine,front,back}
for i=1,50 do local p=P.near(s,nil,nil,true);assert(p:distance(front:get_point())>=149.99 and p:distance(front:get_point())<=750.01 and p[1]<=4000,'Nearest building and inward semicircle') end
front:remove();for i=1,20 do local p=P.near(s,nil,nil,true);assert(p:distance(back:get_point())<=750.01 and p[1]<=5500,'Removed front building no longer anchors') end
s.buildings={mine};local p=P.near(s);assert(p[1]>=5280,'Only excluded mine falls back to outer strip')
s.buildings=nil;assert(P.near(s)[1]>=5280,'Missing building list falls back safely')
s.buildings=original
-- Building destruction spawns the configured boss and elites once, at the death point.
local tower=s.buildings[2];local before=#s.enemies;tower:kill()
assert(#s.enemies==before,'Death callback must not create native units inline')
tower:emit('单位-死亡')
local death_point=tower:get_point();tower.pos=game.point(0,0)
H.advance(1,1)
assert(#s.enemies==before+5,'Tower releases one boss and four elites')
for i=before+1,#s.enemies do assert(s.enemies[i]:get_point():distance(death_point)==0,'Deferred spawn preserves death coordinates') end
tower:emit('单位-死亡');assert(#s.enemies==before+5,'Repeated death cannot summon twice')
local grave=s.buildings[4];grave.thief_skip_rewards=true;before=#s.enemies;grave:kill();assert(#s.enemies==before,'Cleanup death cannot summon')
local cancelled=s.buildings[3];cancelled:kill();s.support_mode=true
H.advance(1,1);assert(#s.enemies==before,'Support transition cancels queued death summons');s.support_mode=false
-- Chest pays once; cleanup pays nothing.
M.wave=2;s.wave=2
local chest=M.small_chest(s,game.point(4000,352));local seed=s.seed;chest:kill();assert(s.seed~=seed and chest.thief_chest_paid)
local gold,lumber,kills,xp=s.gold,s.lumber,s.kills,s.hero.xp
chest:emit('单位-死亡');assert(s.gold==gold and s.lumber==lumber and s.kills==kills and s.hero.xp==xp)
chest=M.small_chest(s,game.point(4000,352));chest.thief_skip_rewards=true;chest:kill();assert(not chest.thief_chest_paid)
-- Exercise delayed callbacks against departures, support changes and settlement.
M.phase='waves';M.remaining=100000;s.elapsed=1000
local function request(id)
 s.resource_cooldowns=s.resource_cooldowns or {};s.resource_cooldowns[id]=0
 assert(M.resource(s,id))
end
request('gold');assert(#s.resource_units==0);s.player.leaved=true;H.advance(1000);assert(#s.resource_units==0,'Departure cancels landing')
-- Player two remains active; test support cancellation there.
s=M.states[2];s.elapsed=1000;request('gold');s.support_mode=true;H.advance(1000);assert(#s.resource_units==0,'Support cancels landing')
s.support_mode=false;s.elapsed=1000;request('gold');H.advance(1000);assert(#s.resource_units==5,'Valid landing creates configured count')
local resource=s.resource_units[1];local pos=resource:get_point();local r=regions[names[s.id]]
assert(pos[1]>=r[1] and pos[1]<=r[3] and pos[2]>=r[2] and pos[2]<=r[4])
for _,u in ipairs(s.enemies) do u:remove() end
H.advance(60000);assert(resource.removed and resource.thief_skip_rewards,'Resource timeout removes without reward')
s.elapsed=1000;request('lumber');M.finish(true,'test');H.advance(1000);assert(#s.resource_units==0,'Settlement cancels pending spawn')
assert(not M.resource(s,'gold'),'Settled player cannot start resource challenge')
print('PASS: four-lane geometry, zero/partial coordinates, nearest/live/excluded buildings, death summons and duplicate/cleanup guards, chest payouts, delayed resource lifecycle and timeout')
