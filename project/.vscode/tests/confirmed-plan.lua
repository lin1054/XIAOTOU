-- The expected recurrence is independent of the generated XLS and the importer.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
H.add_player(2);H.add_player(3)
dofile('map/script/系统/伤害/base.lua')
local M=require 'game.map.thief'
local s=H.play(M,1,'normal','bag')
local F,C,R=M.config.flow,M.config,M.rules
local function near(actual,expected)
 assert(math.abs(actual-expected)<=1e-10*math.max(1,math.abs(expected)),actual..' ~= '..expected)
end
assert(#C.waves==20 and F.match.wave_seconds==100 and F.match.wave_gap==3 and F.match.treasure_seconds==900)
assert(F.spawn.interval==.4 and F.spawn.first_cap==8 and F.spawn.max_cap==45)
local hp,attack
for i,row in ipairs(C.waves) do
 if i<=2 then hp=({100,500})[i]
 elseif i<=7 or i==11 or i==12 then hp=hp*2
 elseif i<=17 then hp=hp*1.5 else hp=hp*1.2 end
 attack=i<=4 and ({10,40,80,120})[i] or attack*1.5
 near(row['最大生命值'],hp);near(row['攻击力'],attack)
 assert(row['黄金奖励']==10 and row['杀敌奖励']==1 and row['名字']:find('第'..i..'波',1,true))
 assert(row['最大生命值1']==nil and row['攻击力1']==nil)
 assert((C.boss_waves[i]~=nil)==(i%10==0))
 if i%10==0 then
  local b=C.boss_waves[i];assert(b.warning==5 and b.seconds==150 and (not not b.final)==(i==20))
  if i<20 then assert(b.reward_count==15 and b.reward_lifetime==30) end
 end
end
local h=s.hero;assert(s.gold==1000 and h:get('魔法')==0 and F.hero.mana==100 and h:get('移动速度')==522)
for _,k in ipairs({'力量','敏捷','智力'}) do near(h:get(k),100) end
near(h:get('攻击'),200);near(h:get('生命上限'),20000)
near(h:get('生命回复增量')+h:get('智力')*.02,300)
M.recover(s);near(h:get('魔法'),20);for i=1,10 do M.recover(s) end;near(h:get('魔法'),100)
h:set_level(2);for _,k in ipairs({'力量','敏捷','智力'}) do near(h:get(k),200) end
for _,v in ipairs({{0,0,0},{500,0,1/3},{1000,0,.5},{3000,0,.75},{9000,0,.9},{1500,500,.5},{100,500,0}}) do near(R.armor_reduction(v[1],v[2]),v[3]) end
local target=M.create(s,{['名字']='减免验证',['最大生命值']=100000,['物理伤害减免ex']=50,['法术伤害减免ex']=100,['最终伤害减免ex']=50,['固定减伤']=10,['附加伤害减免ex']=25},s.battle)
local function hit(kind,common,secondary)
 return CalcDamage({source=h,target=target,damage=100,damage_type=kind,thief_secondary=secondary,is_common_attack=function() return common end})
end
s.stats.physical=100;s.stats.spell=100;s.stats.final=100
near(hit('物理',false),215);near(hit('法术',false),147.5);near(hit('法术',false,true),147.5*.75)
target:set('闪避几率',100);game.rnd.damage=function() return 0 end
local crit=0;h:set('暴击几率',100);h:event_path('plan-crit')('单位-触发暴击')(function()crit=crit+1 end)
assert(hit('法术',true)==0 and crit==0,'Converted ordinary attack dodges before critical hooks run')
assert(hit('真实',true)>0 and crit==1 and hit('物理',false)>0 and crit==2,'True hits and skills ignore ordinary-attack evasion')
local account=R.new(1);account.vars['黄金暴击概率']=100
R.transact(account,{gold=3.7},'每秒黄金');near(account.gold,1007)
R.transact(account,{gold=8},'退款',{gold_resolved=true});near(account.gold,1015)
account.gold=99999999;account.lumber=99999999
R.transact(account,{gold=22,lumber=5},'上限');assert(account.gold==43 and account.diamonds==100 and account.lumber==1e8)
account.diamonds=0;account.gold=950000;assert(not R.exchange(account));account.vars['先天多悟']=1
assert(R.exchange(account) and account.gold==0 and account.diamonds==1)
local id
for _,k in ipairs(C.sorted(C.tech)) do
 local d=C.tech[k]
 if d.raw['模拟黄金'] and d.raw['模拟钻石'] and not R.tech_requires[k] then id=k;break end
end
assert(id,'Expected mixed-price technology')
account.diamonds=0;account.gold=0;account.lumber=1e8;account.kills=1e8
for k,d in pairs(C.tech) do if k~=id then account.tech[k]=d.cap end end
local cost=R.tech_status(account,id);assert(cost.exchange_diamonds and cost.exchange_diamonds>0)
assert(not R.research(account,id) and account.gold==0 and account.diamonds==0 and not account.tech[id])
account.diamonds=-(cost.payment.diamonds or 0);assert(R.research(account,id));near(account.gold,cost.payment.gold)
M.session_elapsed=299;M.action(M.states[2].player,'support',1);assert(s.spawn_bonus==5)
M.session_elapsed=300;M.action(M.states[3].player,'support',1);assert(not M.states[3].support_mode)
assert(F.support.resource_bonus==2 and F.support.seconds==300)
s.resource_cooldowns=s.resource_cooldowns or {}
for i,row in ipairs(F.resources) do
 s.resource_cooldowns[row.id]=0
 assert(M.resource(s,row.id));H.advance(1000)
 local count=0;for _,u in ipairs(s.resource_units) do if not u.removed and u.show_name==C.plan.units['怪物'][row.unit]['名字'] then count=count+1 end end
 assert(count==row.count+(i<=3 and 2 or 0),'Support resource count '..row.id..': '..count)
end
print('PASS: 20 defense waves, boss schedule, hero conversions, actual damage, gold rounding/caps, reversible payments and timed support')

