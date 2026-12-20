local H=dofile('.vscode/tests/inmatch-fixture.lua')
H.add_player(2)
local M=require 'game.map.thief'
local s=H.play(M,9)
local other=M.states[2]
s.hero:add_restriction('定身')
M.action(s.player,'battle')
assert(s.hero:has_restriction('定身'),'Initial move must not remove a root that stand mode did not apply')
s.hero:remove_restriction('定身')
local C,R,I=M.config,M.rules,M.interaction
assert(C.wave_count==20 and C.main_count==60 and C.main_stages==15 and C.difficulty_count==12)
assert(#C.tech_order==26 and #C.sorted(C.kill_shop)==16 and #C.sorted(C.hexes)==24 and #C.artifact_order==12)
assert(s.buildings[4]:has_restriction('无敌') and not R.building(s,'castle'))
s.mine:kill();assert(not s.buildings[4]:has_restriction('无敌') and s.buildings[7]:has_restriction('无敌'))
s.buildings[4]:kill();assert(not s.buildings[7]:has_restriction('无敌'))
s.kills=5000;assert(R.refresh_kill(s));local token=s.kill_token
assert(R.buy_kill(s,token,1));assert(not R.buy_kill(s,token,2))
s.gold=0;local seed=s.seed
M.action(s.player,'summon');assert(not s.gear_chest and s.seed==seed)
s.gold=50000
M.action(s.player,'summon');local chest=assert(s.gear_chest);local gold=s.gold
assert(gold==50000-C.flow.coop.chest.cost and chest.gear_tier>=1 and chest.gear_tier<=5)
M.action(s.player,'summon');assert(s.gold==gold and s.gear_chest==chest)
chest:kill();chest:emit('单位-死亡');H.advance(1)
assert(#s.inventory==1 and #other.inventory==0 and not s.gear_chest)
local a=s.inventory[1];assert(a.level==chest.gear_tier and a.field_slot and not I.owns(s,a))
M.action(s.player,'take_loot',a.uid);assert(I.owns(s,a) and not a.field_slot)
local level=a.level
assert(I.give_loot(s,a.id,level))
local uid=a.uid
M.action(other.player,'merge',uid);assert(#s.inventory==2)
M.action(s.player,'merge',uid);assert(#s.inventory==1 and s.inventory[1].level==level+1)
M.action(s.player,'merge',uid);assert(#s.inventory==1)
for i=2,6 do assert(I.give_loot(s,'loot1',1)) end
M.action(s.player,'summon');assert(s.gear_chest);s.gear_chest:kill();assert(s.pending_loot)
local old=s.gold;M.action(s.player,'summon');assert(s.gold==old and not s.gear_chest)
H.advance(1);assert(s.inventory[7].field_slot and R.inventory_count(s)==6)
M.action(s.player,'merge',s.inventory[2].uid);assert(#s.inventory==6 and not s.pending_loot)
assert(s.quests.merge.progress==2 and R.inventory_count(s)==5 and s.inventory[6].field_slot)
local x=R.new(1);x.diamonds=1;x.gold=0
assert(R.pay(x,{gold=-300},'test') and x.diamonds==0 and x.gold==C.exchange_gold-300)
assert(not R.pay(x,{gold=-C.exchange_gold},'test') and x.gold==C.exchange_gold-300)
print('PASS: 20/60, three gates, limited stock, paid chests, ownership, stale merge, full bag and change')
