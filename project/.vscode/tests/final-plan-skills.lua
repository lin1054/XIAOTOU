local H=dofile('.vscode/tests/inmatch-fixture.lua')
dofile('map/script/系统/伤害/base.lua')
local M=require 'game.map.thief';H.play(M)
local S,R,C=M.combat,M.rules,M.config;local E=require 'game.map.thief.effects';local A=require 'game.map.thief.auxiliary'
local T=require 'game.map.thief.talents'
local s=M.states[1];local h=s.hero;local V=S.evolution;local L=S.learning
for _,t in ipairs({M.timer,M.spawn_timer,s.skill_timer,s.income_timer})do t:remove()end
local enemies={};local original_roll=S.roll
local function near(a,b,label)assert(math.abs(a-b)<1e-6*(1+math.abs(b)),(label or '')..': '..a..' ~= '..b)end
local function reset(skills,heroes)
 S.clear_cut(s);S.clear_learning(s);S.clear_evolution(s)
 for _,u in ipairs(enemies)do u:remove()end;enemies={}
 s.learning=nil;s.evolution=nil;s.skills={};s.skill_levels={};s.heroes={};s.evolutions={};s.vars={};s.stats=R.new(1).stats
 s.auxiliary={};s.hexes={};s.artifact_names={};s.artifacts={};s.inventory={};s.cooldowns={};s.status='playing';s.support_mode=false;s.cleared=false;s.stand=false
 s.conversion=nil;s.main_stage=0;s.main_completed=0;s.fan_count=0;s.rocket_count=0;s.magic_count=0;s.bonus_hits={};s.holy_healed=0
 s.hand_at=nil;s.dragon_at=nil;s.fireball_at=nil;s.rain_at=nil;s.tranquil_at=nil;s.attacks=0;s.paladin_armor=0
 h:revive(H.point(10000,10000));h:set('护盾',0);h.level=1
 for _,id in ipairs(skills or {})do s.skills[id]=true;s.skill_levels[id]=1 end
 for _,id in ipairs(heroes or {})do s.heroes[id]=true;s.evolutions[#s.evolutions+1]=id end
 M.refresh(s);h:set('单位攻击',100);h:set('单位生命',10000);h:set('生命',10000);h:set('单位护甲',100);h:set('单位力量',100);h:set('单位敏捷',100);h:set('单位智力',100);h:set('生命回复增量',100);h:set('魔法',100);h:set('暴击几率',0)
 s.stats.combo=0;S.roll=original_roll
end
local function enemy(x,y)
 local u=H.unit(H.enemy,'target',H.point(10000+(x or 200),10000+(y or 0)));u.thief_owner=1
 u:set('单位生命',1e15);u:set('生命',1e15);u:set('单位护甲',0);u:set('移动速度',300);enemies[#enemies+1]=u;return u
end
local function hits(u,tag)local n,total=0,0;for _,d in ipairs(u.damage_events or {})do if d.thief_tag==tag then n=n+1;total=total+d.final_damage end end;return n,total end
local function strike(u,kind,n,tag)
 u:damage{source=h,damage=n or 100,damage_type=kind or '物理',skill=false,common_attack=false,thief_tag=tag or 'test'}
end
assert(#C.skill_order==9 and #C.hero_order==20 and R.count(C.enhancements)==94)
local counts={};local qualities={0,0,0}
for key,d in pairs(C.enhancements)do counts[d.owner]=(counts[d.owner]or 0)+1;qualities[d.quality]=qualities[d.quality]+1
 if d.requires_enhancement then assert(C.enhancements[d.requires_enhancement],key)end
end
assert(qualities[1]==54 and qualities[2]==31 and qualities[3]==9 and counts['通用']==4)
for _,id in ipairs(C.skill_order)do assert(counts[C.skills[id].name]==10)end
assert(table.concat(C.flow.growth.enhancement_weights,',')=='60,30,10')
local coefficients={8,4,7,.5,2,.1,8,2,2}
for i,id in ipairs(C.skill_order)do
 reset({id})
 for lv=1,3 do s.skill_levels[id]=lv;near(L.number(s,id,'Hurt'),100*coefficients[i]*lv,id..' level '..lv)end
 local name=C.skills[id].name;s.enhancement_counts={};local pool=R.pool(s,'enhancement')
 for _,key in ipairs(pool)do assert(not C.enhancements[key].requires_enhancement,'Locked upgrade offered')end
 s.enhancement_counts[name..'_强化效果6']=1;local allowed={};for _,key in ipairs(R.pool(s,'enhancement'))do allowed[key]=true end
 assert(allowed[name..'_强化效果8'] and allowed[name..'_强化效果9'])
end
reset();s.heroes.AB06=true;s.evolutions={'AB06'};for _,id in ipairs(R.pool(s,'evolution'))do assert(id~='AB06'and id~='AB07')end
s.heroes={AB07=true};s.evolutions={'AB07'};for _,id in ipairs(R.pool(s,'evolution'))do assert(id~='AB06'and id~='AB07')end
s.vars['英雄进化选项']=3;s.choices={};R.enqueue(s,'evolution');assert(#s.choices[1].options==5)
reset({'fire'});local u=enemy()
local attack_upgrade=assert(C.enhancements['急速射击_强化效果3'])
assert(attack_upgrade.cap==2 and attack_upgrade.text:find('最低1次',1,true))
local combo=A.combo
A.combo=function()return false end
local function normal_attack()
 u:damage{source=h,damage=100,damage_type='物理',skill=false,common_attack=true,attack=true}
end
for tier,threshold in ipairs({5,3,1}) do
 if tier>1 then R.apply(s,attack_upgrade.effect) end
 near(L.number(s,'fire','Value'),threshold,'Rapid shot attack threshold')
 local before=#H.projectiles
 for _=1,threshold-1 do normal_attack() end
 H.advance(10,10)
 assert(#H.projectiles==before,'Rapid shot must wait for the configured threshold')
 normal_attack()
 H.advance(1500,10)
 assert(#H.projectiles==before+4 and s.fire_attacks==0,'The configured attack threshold triggers four arrows at level one')
end
A.combo=combo
s.vars['急速射击攻击需求']=100
near(L.number(s,'fire','Value'),1,'Rapid shot cannot go below one attack')
reset({'fire'})
h:set('攻击距离',800)
local near_target,edge_target,out_of_range=enemy(200),enemy(800),enemy(801)
L.cast(s,'fire',near_target)
H.advance(1700,10)
assert(hits(near_target,'fire')==4 and hits(edge_target,'fire')==4,'Each volley hits every enemy in attack range')
assert(hits(out_of_range,'fire')==0,'Rapid Shot excludes enemies outside attack range')
local _,rapid_damage=hits(edge_target,'fire')
near(rapid_damage,800,'Four arrows at 2 times attack')
s.skill_levels.fire=5
R.apply(s,C.enhancements['急速射击_强化效果4'].effect)
near(L.number(s,'fire','Value',2),10,'Volley count includes bonus arrows and caps at ten')
L.cast(s,'fire',edge_target)
H.advance(1700,10)
assert(hits(edge_target,'fire')==14 and hits(near_target,'fire')==14,'The capped volley count applies to each enemy')
local first_effect
local function new_effects(model)
 local found={}
 for i=first_effect,#H.effects do
  local effect=H.effects[i]
  if effect.data.model==model then found[#found+1]=effect end
 end
 return found
end
reset({'blizzard'});u=enemy(200)
local at_edge,beyond_edge=enemy(600),enemy(601)
near(S.cooldown(s,'blizzard'),8)
R.apply(s,C.enhancements['流星雨_强化效果7'].effect)
h:set('单位力量',400)
R.apply(s,C.enhancements['流星雨_强化效果5'].effect)
near(L.number(s,'blizzard','Hurt'),850,'Starfall enhancement five uses intelligence')
first_effect=#H.effects+1
L.cast(s,'blizzard',u);assert(hits(u,'blizzard')==0)
H.advance(2600,10)
local stars=new_effects(L.models.starfall_hit)
assert(#stars==9,'Each of the three waves creates three native Starfall effects')
for i=first_effect,#H.effects do
 local data=H.effects[i].data
 assert(data.follow~=h or data.socket~='origin','Starfall leaves the hero origin clear')
end
for i=1,#stars,3 do
 local center,left,right=stars[i].point,stars[i+1].point,stars[i+2].point
 near(center:distance(u:get_point()),0,'Center star targets the cast point')
 near(left:distance(center),220,'First side star is inside the radius')
 near(right:distance(center),220,'Second side star is inside the radius')
 near(left:distance(right),440,'Side stars do not overlap')
end
assert(stars[2].point:distance(stars[5].point)>0,'Successive waves turn their side stars')
assert(hits(u,'blizzard')==3 and hits(at_edge,'blizzard')==3 and hits(beyond_edge,'blizzard')==0,'Meteor radius is 400 around the target point')
near(s.stats.intelligence,6,'Every Starfall hit grants one point of intelligence')
for _=1,120 do L.impact(s,'blizzard',u,1,'法术')end
near(s.stats.intelligence,126,'Starfall permanent intelligence grows past the old cap')
reset({'blizzard'});u=enemy(200)
local meteor_edge,meteor_outside=enemy(1000),enemy(1001)
R.apply(s,assert(C.enhancements['流星雨_强化效果9']).effect)
first_effect=#H.effects+1
L.cast(s,'blizzard',u);H.advance(1390,10)
assert(#new_effects(L.models.starfall_hit)==6 and #new_effects(L.models.starfall_meteor)==0,'The first two waves use ordinary Starfall')
H.advance(50,10)
local meteors=new_effects(L.models.starfall_meteor)
assert(#meteors==1 and meteors[1].animation=='Birth','Enhancement nine plays one falling meteor in the last wave')
local meteor=meteors[1]
local start_height,start_distance=meteor.high,meteor.point:distance(u:get_point())
assert(start_height>0 and start_distance>0,'The meteor starts above and to the side of the target')
H.advance(400,10)
assert(meteor.high>0 and meteor.high<start_height and meteor.point:distance(u:get_point())<start_distance,'The meteor descends towards the target')
assert(#new_effects(L.models.starfall_hit)==6 and hits(meteor_edge,'blizzard')==0)
H.advance(760,10)
assert(meteor.animation=='Death' and not meteor.removed,'Landing plays the rock impact animation')
near(meteor.point:distance(u:get_point()),0,'The meteor lands at the cast point')
near(meteor.high,0,'The impact is at ground height')
assert(hits(u,'blizzard')==3 and hits(meteor_edge,'blizzard')==1 and hits(meteor_outside,'blizzard')==0,'The meteor uses the doubled radius')
near(meteor_edge.last_damage.final_damage,2400,'The meteor deals triple damage')
H.advance(1500,10);assert(meteor.removed,'The meteor is removed after its landing animation')
reset({'blizzard'});u=enemy(200)
local first_attack_target,next_attack_target=enemy(1200),enemy(2200)
local moved_edge,moved_outside=enemy(3300,120),enemy(3301,120)
local get_current_attack_target=h.get_current_attack_target
local attack_target
h.get_current_attack_target=function()return attack_target end
R.apply(s,C.enhancements['流星雨_强化效果9'].effect)
first_effect=#H.effects+1
L.cast(s,'blizzard',u);H.advance(1000,10)
attack_target=first_attack_target
H.advance(440,10)
meteor=assert(new_effects(L.models.starfall_meteor)[1])
near(meteor.data.point:distance(first_attack_target:get_point()),360,'The meteor starts towards the current attack target')
attack_target=next_attack_target
H.advance(850,10)
next_attack_target:set_point_mover2(H.point(12500,10120))
H.advance(100,10)
near(meteor.point:distance(next_attack_target:get_point()),0,'The meteor lands at the latest position of the new attack target')
assert(hits(u,'blizzard')==2 and hits(first_attack_target,'blizzard')==0,'Only the normal waves use the original cast point')
assert(hits(next_attack_target,'blizzard')==1 and hits(moved_edge,'blizzard')==1 and hits(moved_outside,'blizzard')==0,'Meteor damage shares the new landing point')
h.get_current_attack_target=get_current_attack_target
reset({'blizzard'});u=enemy(200)
R.apply(s,C.enhancements['流星雨_强化效果9'].effect)
first_effect=#H.effects+1
L.cast(s,'blizzard',u);H.advance(1500,10)
local cancelled=assert(new_effects(L.models.starfall_meteor)[1])
local moves=cancelled.moves
S.clear_learning(s);H.advance(1000,10)
assert(cancelled.removed and cancelled.moves==moves,'Clearing the skill removes the falling meteor and its movement timer')
reset({'chain'},{'AB05'});u=enemy();local other=enemy(300);S.roll=function()return true end
local lightning,beams=game.lightning,{}
game.lightning=function(id,start,target)
 assert(id=='FORK','Forked Lightning must use the native Naga beam')
 local beam={start=start,target=target,remove=function(self)self.removed=true end};beams[#beams+1]=beam;return beam
end
L.cast(s,'chain',u);H.advance(1800,10)
assert(#beams==4 and beams[4].removed,'All native beams are produced and cleaned up')
assert(hits(u,'chain')+hits(other,'chain')==4);assert(hits(u,'hero_star')+hits(other,'hero_star')==1,'One star roll per entire chain cast')
reset({'chain'},{'AB05'});u=enemy();other=enemy(300);local fork_target=enemy(450)
local split_upgrade=assert(C.enhancements['叉状闪电_强化效果7'])
assert(split_upgrade.text:find('每条主链',1,true))
R.apply(s,split_upgrade.effect);beams={};S.roll=function()return true end
L.cast(s,'chain',u)
assert(#beams==4,'Each of the two primary chains forks once on its first hit')
near(beams[1].start:distance(h:get_point()),0)
near(beams[2].start:distance(u:get_point()),0)
near(beams[3].start:distance(h:get_point()),0)
near(beams[4].start:distance(other:get_point()),0)
near(beams[2].target:distance(fork_target:get_point()),0)
near(beams[4].target:distance(fork_target:get_point()),0)
H.advance(1800,10)
assert(#beams==12 and hits(u,'chain')==4 and hits(other,'chain')==4 and hits(fork_target,'chain')==4,'Four independent chains jump without recursive forks')
assert(hits(u,'hero_star')+hits(other,'hero_star')+hits(fork_target,'hero_star')==1,'Forks share the original cast identity')
reset({'chain'});u=enemy();R.apply(s,split_upgrade.effect);beams={}
L.cast(s,'chain',u);H.advance(400,10);game.lightning=lightning
assert(#beams==4 and hits(u,'chain')==4,'A lone target receives both primary hits and both split hits')
reset({'swarm'});u=enemy(500)
near(S.cooldown(s,'swarm'),7,'Breath of Fire cast cooldown')
s.vars['火焰吐息施法间隔']=4
near(S.cooldown(s,'swarm'),3,'Breath of Fire with both cooldown upgrades')
s.skill_levels.swarm=3
s.vars['火焰吐息往返']=1
s.vars['火焰吐息返程双倍']=1
s.vars['火焰吐息终点分裂']=6
s.vars['火焰吐息燎原']=1
first_effect=#H.effects+1
L.cast(s,'swarm',u)
H.advance(200,10)
local flights=new_effects(L.models.swarm)
assert(#flights==3 and #new_effects(L.models.burn)==0,'Fire fields wait until the slower flame arrives')
near(flights[2].point:distance(h:get_point()),180,'Breath of Fire after six movement updates')
H.advance(10,10)
assert(#new_effects(L.models.burn)==3,'Fire fields appear at the first reached marker')
H.advance(590,10)
assert(#new_effects(L.models.swarm)==3,'Returning and splitting must wait for the outward flame to reach its endpoint')
H.advance(40,10)
flights=new_effects(L.models.swarm)
assert(#flights==24,'Three outward flames each start one return and six splits at the endpoint')
near(flights[2].point:distance(h:get_point()),800,'Breath of Fire travel stays at 800 at higher levels')
for i=4,#flights do
 local flight=flights[i]
 near(flight.data.point:distance(flight.point),30,'Return and split flight use the adjusted speed')
end
H.advance(1160,10)
assert(hits(u,'swarm')>=2,'Outward and return segments hit')
reset({'spikes'});u=enemy();s.vars['荆棘光环反弹次数']=2;s.vars['荆棘光环穿刺']=1
local aura=s.learning.thorns_aura
assert(aura and aura.data.model==L.models.thorns_aura and aura.data.follow==h,'Native Thorns Aura is attached to the hero')
s.applied['单位护甲']=nil
M.refresh(s);near(h:get('护甲'),C.hero.armor+200,'Thorns level-one armor')
assert(s.learning.thorns_aura==aura,'Refreshing the hero does not duplicate the aura')
first_effect=#H.effects+1
local attack={source=u,is_common_attack=function()return true end};for _=1,49 do L.incoming(s,attack)end;assert(s.spike_count==49);L.incoming(s,attack);assert(s.spike_count==0)
local reflect=new_effects(L.models.thorns_hit)
assert(#reflect==51 and reflect[1].data.follow==u and reflect[1].data.socket=='head','Reflection and area pulse use Thorns Aura art')
s.skills.spikes=nil;L.sync(s)
assert(aura.removed and reflect[1].removed,'Removing Thorns Aura clears persistent and in-flight effects')
reset({'light'});u=enemy(400);local outside_nova=enemy(401);s.vars['神圣新星友军回血']=2;s.vars['神圣新星溢出转伤']=50;s.vars['神圣新星圣域']=1
near(S.cooldown(s,'light'),4,'Holy Nova cooldown')
u:set('护盾',500);L.cast(s,'light',u)
assert(u:get('护盾')==0 and u.last_damage.damage_type=='法术' and hits(outside_nova,'light')==0)
near(u.last_damage.final_damage,900,'Holy Nova attack scaling and overflow damage')
s.vars['神圣新星治疗减冷却']=1;S.begin_cooldown(s,'light',3);h:set('生命',8000);A.heal(s,1000);near(s.cooldowns.light,game.clock()/1000+2)
reset({'cut'});local profile=require('game.map.thief.cut').profile(s);s.vars['守护剑刃转速']=40;s.vars['守护剑刃轨道数量']=2;s.vars['守护剑刃刀片数量']=4
local stronger=require('game.map.thief.cut').profile(s);near(stronger.speed/profile.speed,1.4);assert(stronger.tracks==3 and stronger.blades==6)
near(stronger.pulse_interval,.5/1.4)
first_effect=#H.effects+1
reset({'nature'});u=enemy();L.cast(s,'nature',u)
assert(hits(u,'nature')==3 and #s.summons==3)
assert(s.summons[1].model:find('SpiritWolf',1,true),'Real wolf model')
local wolf_births=new_effects(L.models.wolf_birth)
assert(#wolf_births==3 and wolf_births[1].data.follow==s.summons[1],'Each wolf has native Feral Spirit summon art')
assert(s.summons[1].animation=='attack' and #new_effects(L.models.vines)==0,'Normal bites animate the wolves')
s.skill_levels.nature=3;s.vars['幽灵狼数量']=1;s.vars['幽灵狼继承护甲']=50
M.refresh(s);near(h:get('护甲'),C.hero.armor+350,'Wolves level-three armor')
assert(#s.summons==6,'Wolves learn two plus level, with extra count from upgrades')
h:set('单位攻击',100);L.cast(s,'nature',u)
assert(hits(u,'nature')==9);near(u.last_damage.final_damage,900,'Wolves use attack scaling and retain the inherited-armor upgrade bonus')
s.vars['幽灵狼攻击藤蔓']=1;L.attack(s,u,false,false)
assert(#new_effects(L.models.vines)==1,'The vine upgrade still has its own effect')
reset({}, {'AB01'});u=enemy();s.main_stage=15;V.tick(s);near(s.rain_at,game.clock()/1000+3.05);H.advance(4000,10);assert(hits(u,'hero_rain')==4)
reset({}, {'AB02'});u=enemy();V.kill(s,u);H.advance(5100,10);near(s.stats.attack,.6);assert(hits(u,'hero_beetle')==5)
reset({}, {'AB03'});u=enemy(200);assert(V.punch(s,u));H.advance(1100,10);assert(hits(u,'hero_spin')>0 and s.attacks==1,'Rotating attack counts once')
reset({}, {'AB06'});s.conversion='法术';u=enemy();strike(u);assert(u.last_damage.damage_type=='法术');near(u:get('移动速度'),204);near(u.last_damage.final_damage,122);H.advance(4100,10);near(u:get('移动速度'),300)
reset({}, {'AB07'});s.conversion='物理';s.main_stage=15;u=enemy();u:set('单位护甲',1000);strike(u,'法术');near(u:get('护甲'),200);H.advance(6100,10);near(u:get('护甲'),1000)
reset({}, {'AB08'});u=enemy(200);other=enemy(279);local outside=enemy(281);V.dodge(s,{source=u});assert(hits(u,'hero_dodge')==1 and hits(other,'hero_dodge')==1 and hits(outside,'hero_dodge')==0)
reset({}, {'AB09'});u=enemy(400);h.level=100;s.equipment.haste=1000;V.tick(s);assert(hits(u,'hero_nova')==1);near(s.dragon_at-game.clock()/1000,3.5);near(u:get('移动速度'),174)
reset({}, {'AB12','AB16'});u=enemy();S.roll=function()return false end;for _=1,20 do strike(u)end;assert(hits(u,'hero_panda')==6 and hits(u,'hero_curse')==6)
H.advance(1000,10);strike(u);assert(hits(u,'hero_panda')==7)
reset({}, {'AB13'});u=enemy();h.level=100;for _=1,4 do strike(u,'法术')end;near(u.last_damage.final_damage,220)
reset({}, {'AB14'});u=enemy();h.level=100;s.equipment.haste=1000;V.cast(s,'light');near(s.fireball_at-game.clock()/1000,.24);H.advance(600,10);assert(hits(u,'hero_fire')==6)
reset({}, {'AB15'});s.main_stage=15;h:set('生命',1);s.tranquil_until=game.clock()/1000+6;u=enemy();V.kill(s,u);near(h:get('生命'),10000);near(s.stats.regen,19)
reset({}, {'AB17'});u=enemy();for _=1,23 do V.attack(s,u,false,false)end;assert(hits(u,'hero_rocket')==0);V.attack(s,u,false,false);H.advance(1200,10);assert(hits(u,'hero_rocket')>0)
reset({}, {'AB18'});u=enemy();for _=1,8 do V.attack(s,u,false,false)end;assert(hits(u,'hero_fan')==0);V.attack(s,u,false,false);H.advance(400,10);assert(hits(u,'hero_fan')==1)
reset({}, {'AB19'});u=enemy();h:set('生命',3000);strike(u,'真实',100);near(h:get('生命'),3032);h:set('生命',4000);strike(u,'真实',100);near(h:get('生命'),4016)
reset({}, {'AB20'});u=enemy();h:set('单位护甲',0);h:damage{source=u,damage=200,damage_type='真实',skill=false,common_attack=false};near(h:get('魔法'),100-200/2.2);near(h.last_damage.final_damage,0)
local mana=h:get('魔法');h:damage{source=u,damage=100,damage_type='真实',skill=false,common_attack=false};near(h:get('魔法'),mana);near(h.last_damage.final_damage,100)
h:set('魔法',32);h:damage{source=u,damage=100,damage_type='真实',skill=false,common_attack=false};near(h:get('魔法'),0);near(h.last_damage.final_damage,29.6)
reset({'moon'});u=enemy();other=enemy(350);local third=enemy(500);s.vars['多重射击冲锋概率']=10
local random=T.random
T.random=function()return 1 end
L.cast(s,'moon',u);H.advance(1500,10);T.random=random
assert(hits(u,'moon')+hits(other,'moon')+hits(third,'moon')==14,'Each of two bounces splits six arrows without recursive splits')
reset({}, {'AB06'});u=enemy();s.conversion='法术';s.hexes['穿心']=true;s.artifact_names['黄金刀']=true;S.roll=function()return true end
u:damage{source=h,damage=100,damage_type='物理',skill=false,common_attack=true};assert(u.last_damage.damage_type=='法术','Conversion also covers true-damage effects')
reset({'blizzard','fire'},{'AB01','AB14'});u=enemy();L.cast(s,'blizzard',u);L.cast(s,'fire',u);V.tick(s);S.clear_learning(s);S.clear_evolution(s);local n=#(u.damage_events or {});s.support_mode=true;H.advance(6000,10);assert(#(u.damage_events or {})==n,'No delayed damage after support/clear')
S.roll=original_roll
reset()
assert(A.learn(s,'frenzy') and A.learn(s,'arrows'))
local attack_target,multishot_target=enemy(200),enemy(300)
T.random=function()return 1 end
S.attack(s,attack_target,false)
H.advance(1000,10)
T.random=random
local _,multishot_damage=hits(multishot_target,'multi')
near(multishot_damage,150,'Scatter Arrow grants 25% multi-shot damage and 5% final damage per arrow')
assert(hits(attack_target,'combo')==2 and hits(multishot_target,'combo')==2,'Eagle Claw gives primary and multi-shot combos two hits')

reset()
assert(A.learn(s,'attributes') and A.learn(s,'recovery'))
M.refresh(s)
near(h:get('力量'),(C.hero.attribute+1000)*1.1,'Basic Training converts 10% of attributes on hero refresh')
near(s.equipment.regen,.01,'Blood Art starts with 1% maximum-life regeneration')
local hp=h:get('生命上限')*.6
local agility=h:get('敏捷')
h:set('生命',hp)
u=enemy()
S.attack(s,u,false)
near(h:get('生命'),hp+agility+50,'Blood Art adds 50 life on top of the native agility-based heal')
R.apply_hex(s,'质变[恢复之源]');M.refresh(s)
near(s.equipment.regen,.03,'The existing Blood Art breakthrough gives 3% regeneration')
print('PASS: 9 linear skills, precise ranges and cooldowns, rapid-shot volleys and thresholds, uncapped Starfall intelligence, wolf scaling, 94 upgrades, 20 heroes and live auxiliary combat')
