package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local R=require('game.map.thief.rules')
local C=require('game.map.thief.config')
local T,A=R.talents,R.auxiliary
local function chosen(id,seed)
 local s=R.new(1,seed or 12345);s.opening_talent.options={id,'thief'}
 assert(R.choose_talent(s,s.opening_talent.token,1));return s
end
local seen={}
for seed=1,500 do
 local s=R.new(1,seed)
 local q=s.opening_talent
 assert(#q.options==2 and q.options[1]~=q.options[2])
 assert(#s.choices==0 and s.skill_free==1,'Opening talent and initial free skill count must not pre-create growth choices')
 for _,id in ipairs(q.options) do seen[id]=true end
 assert(not R.choose_talent(s,q.token+1,1))
end
for _,id in ipairs(C.talent_order) do assert(seen[id],'Talent never sampled: '..id) end
local s=chosen('thief')
assert(s.stats.income==10 and s.stats.steal==1 and s.stats.speed==30 and s.stats.efficiency==10)
assert(not R.choose_talent(s,s.opening_talent.token,2) and s.stats.income==10)
s=chosen('worker');assert(s.cargo==1.5 and s.workers==2 and s.worker_speed_bonus==50 and s.quests.worker.progress==0)
s=chosen('academy');assert(s.auxiliary_limit==2 and s.skill_free==2 and s.choices[1].kind=='auxiliary')
local new_auxiliary_names={'鹰爪功','左右互搏','狙击术','冥想','七进七出','散射箭','基础心法','点金术','血鬼术','金钟罩'}
local old_auxiliary_names={'邪恶狂热','狂暴愤怒','范围打击','控时法术','闪避','幻箭术','属性附加','点金术','恢复之源','神圣护甲'}
assert(#C.auxiliary_order==10)
for i,id in ipairs(C.auxiliary_order) do
 local state=chosen('thief')
 assert(C.auxiliary[id].name==new_auxiliary_names[i],'Auxiliary skill display name')
 assert(A.learn(state,id) and R.has(state,new_auxiliary_names[i]) and R.has(state,old_auxiliary_names[i]),
  'New display name and original Hex prerequisite both resolve to the learned skill')
 assert(not A.learn(state,id),'Learning an owned auxiliary skill cannot duplicate its stats')
end
s=chosen('bag');assert(s.slots==7 and s.stats.income==10)
s=chosen('burst');assert(s.stats.crit==5 and T.critical(s,'物理',2,1)==3 and T.critical(s,'法术',2,1)==3 and T.critical(s,'破灭',2,1)==2)
s=chosen('accumulate');assert(s.kill_gold_bonus==10 and s.kill_xp_bonus==1)
T.level_up(s,2,R.enqueue);assert(#s.choices==1,'Every hero level grants one ordinary upgrade')
T.level_up(s,9,R.enqueue);assert(#s.choices==11,'Levels 2–9 grant eight upgrades plus accumulate levels 3/6/9')
T.level_up(s,9,R.enqueue);assert(#s.choices==11,'Repeated level events cannot replay rewards')
T.level_up(s,3,R.enqueue);assert(#s.choices==11,'Lower-level notifications cannot replay rewards')
s=chosen('gear');assert(s.income_period==350 and s.investment_unlocked and s.stats.income==25)
s.stats.lumber_income=1
local gold=s.gold
assert(not T.income(s,349,R.transact));assert(T.income(s,1,R.transact) and s.gold==gold+25 and s.lumber==1)
T.income(s,700,R.transact);assert(s.gold==gold+75 and s.lumber==3,'0.35s must apply to passive gold and wood')
R.transact(s,{gold=1000000},'funding')
local income=25
for level=1,6 do
 local before=s.gold
 assert(R.research(s,'investment'))
 assert(s.gold==before-T.investment_cost(level))
 income=income+20*level*level;assert(s.stats.income==income)
end
assert(not R.research(s,'investment'))
assert(not R.research(chosen('thief'),'investment'))
local counts={0,0}
for seed=1,1000 do
 local r=chosen('rebirth',seed)
 assert(#r.talent_results==1 or #r.talent_results==2)
 counts[#r.talent_results]=counts[#r.talent_results]+1
 assert(r.talent_results[1]~='rebirth' and not r.talents.rebirth)
 if #r.talent_results==2 then assert(r.talent_results[1]~=r.talent_results[2]) end
end
assert(counts[2]>250 and counts[2]<450,'Rebirth 35% branch should be exercised')
print('PASS: eight reference talents, random distinct pair, independent one-time choice, exact economy/worker/crit/XP/bag effects, skipped-level rewards, 350ms gold+wood, six-level investment and nonrecursive 35% rebirth')

-- 使用真实伤害计算函数验证参考的暴击加成及免暴，不只验证面板数值。
local function actor()
 local h={attr={['生命']=1000,['生命上限']=1000,['暴击伤害']=100,['暴击几率']=100},events={}}
 function h:get(k) return self.attr[k] or 0 end
 function h:set(k,v) self.attr[k]=v end
 function h:add(k,v) self.attr[k]=self:get(k)+v end
 function h:is_alive() return true end
 function h:get_point() return {get=function()return 0,0,0 end} end
 function h:event_path() return function(name) return function(fn) self.events[name]=fn end end end
 function h:event_notify(name,...)
  if self.events[name] then self.events[name](nil,...) end
  game.instance:event_notify(name,...)
 end
 function h:event_dispatch() return false end
 return h
end
game={rnd={damage=function() return 0 end},instance={events={}}}
function game.instance:event_path() return function(name) return function(fn) self.events[name]=fn end end end
function game.instance:event_notify(name,...) if self.events[name] then self.events[name](nil,...) end end
dofile('map/script/系统/伤害/base.lua')
local attacker,defender=actor(),actor()
defender.attr['暴击几率']=0
local bs=chosen('burst');bs.hero=attacker
attacker:event_path()('单位-触发暴击')(function(_,event,data)
 data['最终暴击伤害']=T.critical(bs,data['类型'],data['最终暴击伤害'],attacker:get('暴击伤害')/100)
end)
local function damage(kind)
 return CalcDamage({source=attacker,target=defender,damage=100,damage_type=kind,attack_type=kind,skill=false,is_common_attack=function() return false end})
end
assert(damage('物理')==300 and damage('法术')==300)
local ds=chosen('thief');ds.hero=defender;assert(A.learn(ds,'holy_armor'))
local refreshes=0;A.bind(ds,function() refreshes=refreshes+1 end)
assert(damage('物理')==100 and ds.stats.armor==205 and refreshes==1,'Golden Bell suppresses incoming crits and permanently adds 5 armor')
R.apply_hex(ds,'质变[神圣护甲]')
assert(ds.auxiliary.holy_armor==2 and damage('法术')==100 and ds.stats.armor==215,'The existing Hex grants ten armor for an immune crit')
local recover=chosen('thief');recover.hero=defender;assert(A.learn(recover,'recovery'))
defender:set('生命',399);A.heal(recover,100);assert(defender:get('生命')==519)
defender:set('生命',400);A.heal(recover,100);assert(defender:get('生命')==500,'Healing bonus requires less than 40% life')
A.bind(recover,function()end)
local outgoing={['类型']='物理',['最终增伤']=0,['物理增幅']=0}
defender:set('生命',800);defender:event_notify('单位-即将造成伤害',{},outgoing)
assert(outgoing['物理增幅']==0)
defender:set('生命',801);defender:event_notify('单位-即将造成伤害',{},outgoing)
assert(outgoing['物理增幅']==.5,'Blood Art adds physical damage above 80% life')

local evasion=chosen('thief');evasion.hero=defender;assert(A.learn(evasion,'evasion'))
A.bind(evasion,function()end)
defender:set('生命',750);defender:event_notify('单位-触发闪避')
assert(evasion.stats.evasion==25 and defender:get('生命')==760,'Evasion chance and on-dodge healing')
R.apply_hex(evasion,'质变[闪避]');defender:event_notify('单位-触发闪避')
assert(defender:get('生命')==780,'The existing Evasion Hex doubles the new heal')

local timing=chosen('thief');assert(A.learn(timing,'time'))
assert(math.abs(A.interval(timing,9)-8/(1+25/200))<1e-9 and A.interval(timing,1)==.01/(1+25/200))
R.apply_hex(timing,'质变[控时法术]')
assert(math.abs(A.interval(timing,9)-7/(1+25/200))<1e-9)
local range=chosen('thief');assert(A.learn(range,'reach'))
assert(A.area(range,500)==750 and range.stats.range==400)
local distance=99
function attacker:get_point() return {distance=function()return distance end} end
range.hero=attacker;A.bind(range,function()end)
local ranged_damage={['类型']='法术',['最终增伤']=0}
attacker:event_notify('单位-即将造成伤害',{target=defender},ranged_damage)
assert(ranged_damage['最终增伤']==0)
distance=200;attacker:event_notify('单位-即将造成伤害',{target=defender},ranged_damage)
assert(ranged_damage['最终增伤']==.1,'Sniper adds 5% damage for every 100 map units')

local arrows=chosen('thief');arrows.stats.multishot_bonus=1;assert(A.learn(arrows,'arrows'))
assert(A.multishot(arrows)==5 and arrows.stats.multishot_damage==25)
assert(R.effects.eval(arrows,'多重数量')==5)
R.apply_hex(arrows,'质变[幻箭术]')
assert(A.multishot(arrows)==8 and arrows.stats.multishot_damage==50)
local rage=chosen('thief');rage.hero=attacker;assert(A.learn(rage,'rage') and rage.stats.interval==-.2)
for _,entry in ipairs({{299,0},{300,50},{499,50},{500,100},{799,100},{800,150},{800,150}}) do
 attacker:set('攻击速度',entry[1]);A.tick(rage);assert(rage.stats.final==entry[2],'Dual Wield grants each threshold once')
end
R.apply_hex(rage,'质变[狂暴愤怒]');assert(rage.stats.final==300)
local early=chosen('thief');early.hero=attacker;assert(A.learn(early,'rage'))
R.apply_hex(early,'质变[狂暴愤怒]')
attacker:set('攻击速度',699);A.tick(early);assert(early.stats.final==200)
attacker:set('攻击速度',700);A.tick(early);assert(early.stats.final==300,'Level two thresholds shift by 100')

local attr=chosen('thief');assert(A.learn(attr,'attributes'))
T.level_up(attr,4,R.enqueue);assert(attr.stats.attributes==1075)
A.tick(attr);assert(attr.stats.attributes==1077)
R.apply_hex(attr,'质变[属性附加]');A.tick(attr)
assert(attr.stats.attributes==2082,'The current breakthrough grants five attributes per second')
T.level_up(attr,5,R.enqueue);assert(attr.stats.attributes==2132,'Attribute gains account for the auxiliary skill rank')

local alchemy=chosen('thief');assert(A.learn(alchemy,'alchemy'))
assert(alchemy.stats.income==210 and alchemy.stats.income_percent==50 and alchemy.stats.efficiency==60)
local rng=T.random
T.random=function()return 2 end
assert(A.steal(alchemy,10,{thief_wave=1})==10,'Alchemy does not proc at a roll of two')
T.random=function()return 1 end
local gold,execute=A.steal(alchemy,10,{thief_wave=1})
assert(gold==50 and execute)
gold,execute=A.steal(alchemy,10,{thief_wave=1,thief_elite=true})
assert(gold==50 and not execute,'Elite enemies survive the execute portion')

local frenzy=chosen('thief');assert(A.learn(frenzy,'frenzy'))
assert(frenzy.stats.combo_count==2 and frenzy.stats.combo==10)
local rolls={20,10}
T.random=function()return table.remove(rolls,1) end
assert(A.combo(frenzy,true),'A multi-shot roll of twenty allows the combo check')
T.random=function()return 21 end
assert(not A.combo(frenzy,true))
T.random=rng
R.apply_hex(frenzy,'质变[邪恶狂热]')
assert(frenzy.stats.combo_count==4 and frenzy.stats.combo==10,'Eagle Claw gains two hits per rank')
print('PASS: ten auxiliary skills, prerequisites, actual damage and healing, cooldown, range, arrows, haste thresholds, attributes and economy')
