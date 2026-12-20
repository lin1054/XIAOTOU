local H=dofile('.vscode/tests/inmatch-fixture.lua')
H.add_player(2)
local M=require 'game.map.thief'
local s=H.play(M,9);local b=M.states[2];local R=M.rules
s.diamonds=1e6;s.gold=1e8
M.action(s.player,'core',1);assert(s.core==1)
M.action(s.player,'core',2);assert(s.core==1)
s.skills={moon=true,fire=true};s.skill_levels={moon=3,fire=1}
M.action(s.player,'mutate','moon',1);assert(s.mutations.moon==1)
M.action(s.player,'mutate','moon',2);assert(s.mutations.moon==1)
assert(M.interaction.buy(s,'gem'));assert(not M.interaction.buy(s,'gem'))
for i=2,10 do assert(M.interaction.use_item(s,s.inventory[1].uid)) end
local income=R.steal(s);M.action(s.player,'swallow');s.boss:kill()
assert(#s.inventory==0 and R.steal(s)>=income and not M.interaction.buy(s,'gem'))
assert(M.interaction.buy(s,'gloves'));local item=s.inventory[1]
for i=1,4 do M.action(s.player,'shape',item.uid,i);assert(item.shape==i) end
for i=1,4 do
 M.action(s.player,'hex')
 assert(s.special.trial==i)
 local enemies={table.unpack(s.challenge_units)}
 for _,u in ipairs(enemies) do u:kill() end
 local q=assert(R.kind_offer(s,'hex'));assert(#q.options==3)
 assert(R.choose_hex(s,q.id,1))
end
M.action(s.player,'expedition');assert(not s.special)
M.wave=10;M.phase='waves';M.remaining=1
for i=1,6 do M.tick() end
for _,u in ipairs(M.stage_bosses) do u:kill() end
assert(s.phase_two and b.phase_two)
for i=1,15 do
 M.action(s.player,'expedition');assert(s.special.kind=='expedition')
 local u=s.boss;u:kill();u:emit('单位-死亡')
 assert(s.expedition==i and b.expedition==0)
end
M.action(s.player,'forge');assert(s.forged)
local remaining=s.shards;M.action(s.player,'forge');assert(s.shards==remaining)
M.wave=20;M.phase='waves';M.remaining=1
for i=1,6 do M.tick() end
for _,u in ipairs(M.stage_bosses) do u:kill() end
assert((s.trophies or 0)==2 and (b.trophies or 0)==2,'Each participating lane receives both boss trophies before the last settlement')
assert(s.stars==3 and M.treasure_left==900)
M.action(s.player,'treasure','public');M.action(b.player,'treasure','public')
local boss=assert(M.public_boss);assert(s.treasure.enemy==boss and b.treasure.enemy==boss and not boss.thief_owner)
M.action(b.player,'treasure','tower');assert(b.treasure.enemy==boss)
boss:kill();boss:emit('单位-死亡')
assert(s.treasure.public==1 and b.treasure.public==1 and not M.public_boss)
M.action(b.player,'treasure','tower');assert(not b.treasure.enemy)
M.action(s.player,'treasure','public');M.action(b.player,'treasure','public')
local nextBoss=M.public_boss
M.action(b.player,'home');M.action(b.player,'battle')
assert(b.hero:get_point():distance(nextBoss:get_point())<400)
s.player.leaved=true
H.advance(1600)
assert(nextBoss.target==b.hero and not s.treasure,'The remaining player keeps fighting the public boss')
nextBoss:kill();assert(b.treasure.public==2)
print('PASS: core, mutation, ten ranks, shape, trials, expedition, fusion, stars and one shared boss')
