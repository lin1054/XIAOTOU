package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
for id=2,4 do H.add_player(id) end
local M=require('game.map.thief');M.start();assert(#M.states==4)
M.action(game.player[2],'mode',3,'normal');assert(M.phase=='mode','Only host may select mode')
M.action(H.p,'mode',3,'normal');assert(M.difficulty==3)
for _,s in ipairs(M.states) do s.opening_talent.options={'thief','bag'};M.action(s.player,'choose_talent',s.opening_talent.token,1) end
local s1,s2,s3,s4=table.unpack(M.states)
M.action(s4.player,'support',1);assert(s4.support_target==s1 and s1.spawn_bonus==5)
M.action(s4.player,'support',1);assert(s1.spawn_bonus==5,'Support cannot stack itself')
local own=M.create(s1,{['名字']='own',['最大生命值']=100},s1.hero:get_point())
local foreign=M.create(s2,{['名字']='foreign',['最大生命值']=100},s1.hero:get_point())
local targets=M.combat.targets(s1,s1.hero:get_point(),1000,50);local found=false
for _,u in ipairs(targets) do assert(u~=foreign,'Selectors must respect player regions');if u==own then found=true end end
assert(found)
local before_transfer=s1.gold;M.combat.steal(s4,own,10);assert(s1.gold>before_transfer,'Support gold reaches principal player')
s1.player.leaved=true;H.advance(1000);assert(s1.status=='defeat' and not s4.support_target and (s1.spawn_bonus or 0)==0,'Departure rolls back support once')
H.advance(1000);assert((s1.spawn_bonus or 0)==0)
-- Force the deterministic scheduler to its next configured BOSS stage.
M.wave=10;M.phase='waves';M.remaining=1;H.advance(6000);assert(M.phase=='boss' and #M.stage_bosses==2)
local first=M.stage_bosses[1];first:kill();first:emit('单位-死亡');assert(M.phase=='boss' and M.boss_left,'Partial team kill must not cancel BOSS timer')
s3.player.leaved=true;H.advance(1000);assert(M.phase=='wave_gap' and not M.boss_left,'Departed owner cannot leave an untargetable BOSS blocking the team')
M.wave=20;M.phase='waves';M.remaining=1;H.advance(6000);assert(M.phase=='boss' and #M.stage_bosses==1)
M.boss_left=1;H.advance(1000);assert(M.ended and s2.status=='defeat' and s3.status=='defeat')
local before=s2.gold;H.advance(1000);assert(s2.gold==before)
print('PASS: four active regions, host authority, selector ownership, support transfer/duplicate rejection/departure rollback, partial team BOSS completion and shared timeout')
