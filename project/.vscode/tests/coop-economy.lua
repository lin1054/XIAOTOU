local H=dofile('.vscode/tests/inmatch-fixture.lua')
dofile('map/script/系统/伤害/base.lua')
local M=require 'game.map.thief'
local C,R=M.config,M.rules
local s=H.play(M,1)
local t=R.new(2)
t.gold=C.flow.initial.resource_cap-1
assert(R.transact(t,{gold=102},'overflow'))
assert(t.gold==101 and t.diamonds==100,'Large income must convert before any cap truncation')
assert(R.pay(t,{gold=-501},'change') and t.gold==999600 and t.diamonds==99)
t.gold=2*C.exchange_gold;t.diamonds=0
assert(R.pay(t,{diamonds=-2},'high') and t.gold==0 and t.diamonds==0)
s.stats.strength=s.stats.strength+10;s.stats.agility=s.stats.agility+11;s.stats.intelligence=s.stats.intelligence+12
M.refresh(s)
for i,key in ipairs({'力量','敏捷','智力'}) do
 assert(s.hero:get('单位'..key)==100 and s.hero:get('额外'..key)==9+i and s.hero:get(key)==109+i)
end
s.hero:set_level(2);assert(s.hero:get('单位力量')==200 and s.hero:get('额外力量')==10)
s.kills=5000;assert(R.refresh_kill(s));assert(R.buy_kill(s,s.kill_token,1));assert(s.stats.lumber_income==.5)
s.elapsed=C.flow.coop.kill_buff_seconds-1;R.expire_buffs(s);assert(s.stats.lumber_income==.5)
s.elapsed=s.elapsed+1;R.expire_buffs(s);R.expire_buffs(s);assert(s.stats.lumber_income==0)
s.skills={moon=true,fire=true};s.skill_levels={moon=3,fire=3}
R.resonate(s);R.resonate(s);assert(s.resonance[1] and s.stats.multishot_damage==25)
M.action(s.player,'mutate','moon',1)
local target=M.create(s,{['名字']='统计靶',['最大生命值']=1e8},s.battle)
M.combat.hit(s,target,100,'物理','moon')
assert(s.damage_total==150 and s.damage_by_type['物理']==150)
M.action(s.player,'mutate','fire',2)
s.hero:set('生命',1);M.combat.hit(s,target,100,'物理','fire')
local life=s.hero:get('生命');assert(life>1)
M.combat.hit(s,target,100,'物理','fire');assert(s.hero:get('生命')==life)
local seed=s.seed
M.action(s.player,'expedition');assert(not s.special and s.seed==seed)
M.action(s.player,'core',1);assert(s.core==1)
local bonus=R.steal(s,1)
s.attacks=4;local gold=s.gold;M.combat.attack(s,target,false)
assert(s.gold==gold+2*bonus,'Core has an on-hit mechanic')
print('PASS: round trip, non-lossy cap, base vs bonus, buff expiration, resonance, mutation and core effects')
