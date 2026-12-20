local H=dofile('.vscode/tests/inmatch-fixture.lua')
for i=2,4 do H.add_player(i) end
local M=require('game.map.thief');local C=M.config
local initial_units=#H.units
M.start();assert(M.phase=='mode' and #M.states==4 and not M.base)
for _,s in ipairs(M.states)do assert(not s.hero and not s.player.hero and not s.products and not s.player.lumber_hauling)end
assert(#H.units==initial_units,'Opening data setup cannot create gameplay units')
local first=M.states[1];local seed=first.opening_talent.token;local gold=first.gold
M.action(first.player,'choose_talent',seed,1)
assert(not first.talent and not first.hero,'Talent cannot be chosen before difficulty')
M.action(first.player,'buy_skill');assert(first.gold==gold and not first.hero)
H.advance(2000);assert(M.phase=='mode' and M.mode_left==C.flow.match.mode_seconds-2 and M.elapsed==0)
M.action(M.states[2].player,'mode',6,'normal');assert(M.phase=='mode','Only the current host may select difficulty')
M.action(first.player,'mode',6,'normal');assert(M.phase=='talent' and M.difficulty==6)
local talents={'thief','bag','academy','worker'}
local remaining=M.remaining
for i,s in ipairs(M.states) do
 s.opening_talent.options={talents[i],'burst'}
 M.action(s.player,'choose_talent',s.opening_talent.token,1)
 if i<4 then
  assert(M.phase=='talent' and not M.base)
  for _,state in ipairs(M.states)do assert(not state.hero and not state.player.hero)end
 end
end
assert(M.phase=='preparation' and M.remaining==remaining and M.elapsed==0 and M.base)
for _,s in ipairs(M.states)do
 assert(s.hero_ready and s.hero==s.player.hero and s.products and s.player.lumber_hauling)
 assert(s.difficulty==6 and s.talents[talents[s.id]])
 for i,u in ipairs(s.buildings)do
  assert((not not u:has_restriction('无敌'))==(i==4 or i==7),'Two evolution gates stay locked until the previous unlock building falls')
  local hp=M.building_values(s,C.plan.units['怪物'][C.buildings[i].unit])
  assert(u:get('生命上限')==hp,'Buildings must use the already selected difficulty at creation')
 end
end
assert(M.states[2].slots==C.flow.initial.slots+1)
assert(M.states[3].auxiliary_limit==C.flow.initial.auxiliary_limit and #M.states[3].choices>0,'Academy queue survives hero binding')
assert(M.states[4].workers==C.flow.initial.workers+1 and #M.states[4].workers_list==M.states[4].workers,'Worker talent is applied before worker creation')
local units,timers=#H.units,#H.timers;local hero=first.hero
M.action(first.player,'choose_talent',seed,1);M.start();M.complete_startup();M.action(first.player,'mode',12,'normal')
assert(#H.units==units and #H.timers==timers and first.hero==hero and M.difficulty==6,'Replay cannot recreate heroes or alter a live difficulty')
H.advance(1000);assert(M.elapsed==1 and M.remaining==remaining-1)
print('PASS: difficulty -> all talents -> hero/world creation; early input rejection, talent persistence, selected scaling and idempotence')
