-- Actual reference formulas, native attack phase, spatial warnings and owned cleanup.
local H=dofile('.vscode/tests/inmatch-fixture.lua')
dofile('map/script/系统/伤害/base.lua')
local K=require 'game.map.thief.monster_skills'
local Ref=require 'game.map.thief.monster_reference'
local h=H.create_hero(H.p)
local s={id=1,player=H.p,hero=h,enemies={},wave=1,status='playing',seed=1}
local p2,p3=H.add_player(2),H.add_player(3)
H.create_hero(p2);H.create_hero(p3)
local s2,s3={id=2,player=p2,status='playing'},{id=3,player=p3,status='playing'}
local base=H.unit(H.p,'base',H.point(20000,20000))
game.thief={states={s,s2,s3},base=base}
local function healthy(u,x,y)
 u.alive=true;u.removed=nil;u.attr={};u.restrictions={};u.damage_events={};u.last_damage=nil
 u:set('单位生命',1e9);u:set('生命',1e9);u:set_point_mover2(H.point(x or 0,y or 0))
 return u
end
local bosses={}
local create
create=function(state,raw,p)
 local u=H.unit(H.enemy,raw['名字'],p);u:set('单位生命',raw['最大生命值']);u:set('生命',raw['最大生命值'])
 u:set('单位攻击',raw['攻击力']);u:set('单位护甲',raw['护甲']);u.raw=raw;u.model=raw['模型']
 K.bind(u,state,raw,create);return u
end
local function reset()
 K.clear_state(s)
 for _,u in ipairs(bosses)do u:remove()end;bosses={}
 for _,u in ipairs(H.units)do if not u.removed then u:set_point_mover2(H.point(50000,50000))end end
 healthy(h,500);healthy(p2.hero,10000,10000);healthy(p3.hero,15000,15000);healthy(base,20000,20000)
 s.status='playing';s.seed=1;s.enemies={};game.thief.ended=nil
end
local function boss(names)
 reset();local u=H.unit(H.enemy,'boss',H.point(0,0));bosses[#bosses+1]=u
 u:set('单位生命',1000);u:set('生命',1000);u:set('单位攻击',100);u:set('单位护甲',50);u.model='original.mdx'
 return u,K.bind(u,s,{['技能']=names,thief_skill_level=1},create)
end
local function attack(u,target,n)for _=1,n or 1 do u:emit('单位-攻击抬手',{source=u,target=target or h})end end
local function hits(u,name)
 local n=0;for _,d in ipairs(u.damage_events or {})do if d.thief_tag=='monster:'..name then
  assert(d.skill==false and d.thief_secondary and not d.common_attack,'Monster skill damage must avoid common-attack recursion')
  n=n+1
 end end;return n
end
local function warnings(c,name)
 local list={};for e in pairs(c.effects)do if e.thief_warning and e.thief_warning.skill==name then list[#list+1]=e end end
 return list
end
local function warning_total(name,start)
 local n=0;for i=start or 1,#H.effects do local w=H.effects[i].thief_warning;if w and w.skill==name then n=n+1 end end;return n
end
local function near(a,b)return math.abs(a-b)<1e-6 end
local function no_owned(c)
 assert(c.closed and next(c.tasks)==nil,'All owned timers must be canceled')
 for e in pairs(c.effects)do assert(e.removed,'All owned visual effects must be removed')end
end

local u,c=boss('没有技能')
assert(c==nil and u.thief_monster_skills==nil,'Ordinary monsters do not allocate a polling loop')

u,c=boss('能量法术');local start=#H.effects+1;attack(u)
assert(c.cast_counts['能量法术']==1 and #warnings(c,'能量法术')==50,'Ten rays each contain five expanding circles')
local first
for _,e in ipairs(warnings(c,'能量法术'))do if e.thief_warning.radius==135 then first=e;break end end
h:set_point_mover2(first.point);H.advance(1490,10);assert(hits(h,'能量法术')==0,'Energy waits for its ground warning')
H.advance(20,10);assert(hits(h,'能量法术')>=1 and h.last_damage.damage==1000,'Energy reads attack*10 from reference')
H.advance(1000,10);s.seed=1;attack(u);assert(c.cast_counts['能量法术']==1,'Independent 25s skill cooldown survives the cast lock')
assert(warning_total('能量法术',start)==50)
K.clear(u);no_owned(c)

u,c=boss('气功');healthy(p2.hero,2500,600);healthy(p3.hero,10000,0)
local restriction_counts={['定身']=1,['缴械']=1}
u.add_restriction=function(_,k)restriction_counts[k]=(restriction_counts[k]or 0)+1;return restriction_counts[k]end
u.remove_restriction=function(_,k)restriction_counts[k]=restriction_counts[k]-1 end
local outside=healthy(H.unit(H.p,'outside beam',H.point(1000,701)),1000,701)
attack(u);H.advance(690,10);assert(hits(h,'气功')==0 and hits(p2.hero,'气功')==0)
H.advance(20,10)
assert(hits(h,'气功')==1 and hits(p2.hero,'气功')==1,'Nearby cooperating players inside the exact rectangle are hit')
assert(hits(p3.hero,'气功')==0 and hits(outside,'气功')==0,'Far players and outside-edge units are safe')
assert(h.last_damage.damage==2500 and h.last_damage.damage_type=='法术')
H.advance(220,10);assert(near(h:get_point()[1],1000)and near(p2.hero:get_point()[1],3000),'Beam pushes non-buildings exactly 500 along the cast direction')
K.clear(u);no_owned(c)
assert(restriction_counts['定身']==1 and restriction_counts['缴械']==1,'Cast cleanup removes only its own reference-counted restrictions')

u,c=boss('无尽空洞');h:set_point_mover2(H.point(1000,0));attack(u)
H.advance(450,10);assert(h:get_point()[1]==1000 and hits(h,'无尽空洞')==0)
H.advance(100,10);assert(h:get_point()[1]<1000 and h:get_point()[1]>400,'Black hole pulls gradually after 0.5s')
H.advance(9440,10);assert(hits(h,'无尽空洞')==0)
H.advance(20,10);assert(hits(h,'无尽空洞')==1 and h.last_damage.damage==900)
K.clear(u);no_owned(c)

u,c=boss('致命穿刺');start=#H.effects+1;attack(u)
H.advance(1240,10);assert(#warnings(c,'致命穿刺')==0)
H.advance(10,10);first=warnings(c,'致命穿刺')[1];assert(first and first.thief_warning.radius==200)
h:set_point_mover2(first.point);H.advance(990,10);assert(hits(h,'致命穿刺')==0)
H.advance(20,10);assert(hits(h,'致命穿刺')>=1,'Each spike has its own 1s ground warning')
H.advance(4400,10);assert(warning_total('致命穿刺',start)==30,'The whole 30-spike sequence runs at 0.15s intervals')
K.clear(u);no_owned(c)

u,c=boss('流星雨');start=#H.effects+1;attack(u)
H.advance(990,10);assert(#warnings(c,'流星雨')==0)
H.advance(10,10);first=warnings(c,'流星雨')[1];h:set_point_mover2(first.point)
assert(first.thief_warning.radius==250);H.advance(1490,10);assert(hits(h,'流星雨')==0)
H.advance(20,10);assert(hits(h,'流星雨')>=1,'Meteor lands 1.5s after its own warning')
H.advance(5000,10);assert(warning_total('流星雨',start)==15)
K.clear(u);no_owned(c)

u,c=boss('猛撞');attack(u);H.advance(10,10);first=warnings(c,'猛撞')[1]
assert(first and first.thief_warning.width==700 and first.thief_warning.length==2500)
local p=first.thief_warning.start;h:set_point_mover2(H.point(p[1]+100,p[2]))
H.advance(990,10);assert(hits(h,'猛撞')==0,'Cars wait one second before moving')
H.advance(100,10);assert(hits(h,'猛撞')==1,'Car sweep hits units along its actual moving path')
H.advance(200,10);assert(hits(h,'猛撞')==1,'A car damages a target once rather than every movement tick')
K.clear(u);no_owned(c);local old=hits(h,'猛撞');H.advance(6000,10);assert(hits(h,'猛撞')==old,'Canceled cars cannot damage later')

u,c=boss('冥火');h:set_point_mover2(H.point(1000,0));outside=healthy(H.unit(H.p,'outside cone',H.point(1000,800)),1000,800)
attack(u,h,9);assert(c.cast_counts['冥火']==nil,'Breath counts native attack windups')
attack(u);H.advance(1490,10);assert(hits(h,'冥火')==0)
H.advance(20,10);assert(hits(h,'冥火')==1 and hits(outside,'冥火')==0,'Breath uses a 48-degree cone')
H.advance(2000,10);attack(u,h,10);assert(c.cast_counts['冥火']==2)
H.advance(1500,10);assert(c.poisons[h]and c.poisons[h].stacks==2,'Poison refreshes duration and stacks on another breath')
local poison_fx
for e in pairs(c.effects)do if e.data.model==K.models.poison and not e.removed then poison_fx=e end end
assert(poison_fx);H.advance(1700,10);assert(not poison_fx.removed,'Poison visual survives the first stack expiration')
assert(h.last_damage.damage==2000,'Stacked poison deals two reference damage ticks')
K.clear(u);no_owned(c);old=hits(h,'冥火');H.advance(6000,10);assert(hits(h,'冥火')==old and poison_fx.removed)
u,c=boss('致命穿刺\\冥火');attack(u);assert(c.cast_counts['致命穿刺']==1 and c.attacks==1)
H.advance(6700,10);attack(u,h,9);assert(c.cast_counts['冥火']==1,'Breath counts an attack that already cast spikes')
K.clear(u)

u,c=boss('召唤蜘蛛');attack(u);H.advance(990,10);assert(#s.enemies==0,'Egg flight and hatch are delayed')
H.advance(700,10);assert(#s.enemies==13,'Level one produces 10+lv*3 spiders')
for _,child in ipairs(s.enemies)do
 assert(near(child:get('生命上限'),120)and near(child:get('攻击'),30)and near(child:get('护甲'),6),'Spider inherits final parent stats exactly once')
 assert(child.raw.thief_inherited and child.thief_skip_rewards and child.thief_summoned_by==u)
end
K.clear(u);no_owned(c);for _,child in ipairs(s.enemies)do assert(child.removed,'Parent cleanup removes surviving summons')end

u,c=boss('熔岩术');u:set('生命',500);u:emit('受到伤害结束-统计',{final_damage=1});H.advance(680,10)
assert(not c.transformed);H.advance(20,10);assert(c.transformed and u.model==K.models.lava_spider,'Half health activates the same lava transformation')
attack(u);h:set_point_mover2(H.point(900,0));H.advance(290,10);assert(hits(h,'熔岩术')==0);H.advance(20,10);assert(hits(h,'熔岩术')==1 and h.last_damage.damage==300,'Lava explosion follows its attack target at the delayed release')
K.clear(u);assert(u.model=='original.mdx');no_owned(c)
u,c=boss('熔岩术');K.clear(u);u.thief_model_resolved='resolved.mdx';c=K.bind(u,s,{['技能']='熔岩术'},create)
u:set('生命',500);u:emit('受到伤害结束-统计',{final_damage=1});H.advance(700,10);K.clear(u)
assert(u.model=='resolved.mdx','Transformation restores the actual model selected by Models.apply')
u,c=boss('熔岩术');H.advance(29990,10);assert(not c.transform_pending);H.advance(710,10);assert(c.transformed,'Living for 30s also transforms')
K.clear(u)

u,c=boss('自爆蜘蛛');h:set_point_mover2(H.point(150,0));outside=healthy(H.unit(H.p,'outside explosion',H.point(201,0)),201,0)
attack(u);assert(not u:is_alive()and hits(h,'自爆蜘蛛')==1 and h.last_damage.damage==2000 and hits(outside,'自爆蜘蛛')==0,'Self explosion resolves on death once in radius200')
u:emit('单位-死亡',u);assert(hits(h,'自爆蜘蛛')==1);no_owned(c)

u,c=boss('齿轮运转');u:emit('受到伤害结束-统计',{final_damage=60});assert(c.gear_stacks==0)
u:emit('受到伤害结束-统计',{final_damage=50});assert(c.gear_stacks==1 and u:get('攻击速度')==100 and u:get('暴击伤害')==300)
assert(u:get('暴击几率')==0,'Gear adds no permanent crit chance')
local crit=false
for _=1,100 do h:damage{source=u,damage=10,damage_type='物理',skill=false,common_attack=true};if h.last_damage.crit_flag then crit=true;assert(h.last_damage.damage==40);break end end
assert(crit,'Gear five-percent proc forces a real crit through the damage pipeline')
u:emit('受到伤害结束-统计',{final_damage=150});assert(c.gear_stacks==2 and u:get('攻击速度')==200)
H.advance(15010,10);assert(c.gear_stacks==0 and u:get('攻击速度')==0 and u:get('暴击伤害')==0,'Gear stacks fully revert after15s')
u:emit('受到伤害结束-统计',{final_damage=101});assert(c.gear_stacks==1);u:kill();assert(u:get('攻击速度')==0 and u:get('暴击伤害')==0);no_owned(c)

u,c=boss('致命穿刺');attack(u);H.advance(1300,10);u:emit('单位-移除',u);no_owned(c);old=hits(h,'致命穿刺');H.advance(7000,10);assert(hits(h,'致命穿刺')==old)
u,c=boss('流星雨');attack(u);H.advance(1200,10);s.status='won';K.clear_state(s);no_owned(c);H.advance(8000,10);assert(hits(h,'流星雨')==0,'Match cleanup cancels future warnings and impacts')
assert(Ref.skills['能量法术']['冷却时间']==25)
print('monster-skills: ok (10 boss skills, explosive summons, reference formulas, spatial cooperative targeting, cleanup)')
