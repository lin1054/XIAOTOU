package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
dofile('map/script/系统/伤害/base.lua')
local M=require('game.map.thief');M.start();local p=H.p;local s=p.thief;local R=M.rules;local C=M.config
assert(s.gold==1000 and not s.hero and not M.base)
H.advance(3000);assert(M.phase=='mode' and s.elapsed==0)
M.action(p,'mode',1,'normal');assert(M.phase=='talent' and not s.hero)
s.opening_talent.options={'thief','bag'};M.action(p,'choose_talent',s.opening_talent.token,1)
assert(M.phase=='preparation' and M.base:get('生命上限')==15000)
R.transact(s,{gold=1e9,diamonds=1e6,lumber=100000,kills=100000},'test')
local function product(id) for uuid,d in pairs(s.products) do if d.id==id then M.action(p,'shop_buy',uuid);return end end;error(id) end
product('gem');assert(s.inventory[1].physical.owner==p.hero)
local before=s.gold;H.set_fail(true);product('gloves');H.set_fail(false);assert(s.gold==before,'Failed item creation cannot debit')
local artifact=M.artifact_stock_order[1];M.action(p,'artifact',artifact);assert(s.artifacts[artifact]==1 and s.inventory[#s.inventory].physical.owner==p.hero,'Artifacts use real item slots')
local diamonds=s.diamonds;M.action(p,'artifact',artifact);assert(s.diamonds==diamonds,'Duplicate artifact is not charged')
while #s.inventory<6 do assert(M.interaction.give_loot(s,'loot1',1)) end
local other=M.artifact_stock_order[2];M.action(p,'artifact',other);assert(not s.artifacts[other] and s.diamonds==diamonds,'Full real inventory rejects artifacts atomically')
M.action(p,'sell',s.inventory[1].uid);assert(#s.inventory==5)
s.mine:kill();assert(s.challenge=='ready')
M.action(p,'challenge');local old=s.boss;M.action(p,'auto');M.action(p,'auto');assert(s.challenge=='cooldown' and old.removed)
old:emit('单位-死亡');assert(s.main_completed==0)
H.advance(10000);M.action(p,'challenge');local list={table.unpack(s.challenge_units)};assert(#list==C.main[1]['挑战数量'])
for _,u in ipairs(list) do u:kill();u:emit('单位-死亡') end
assert(s.main_completed==1 and s.main_stage==0)
for _,id in ipairs(C.skill_order) do
 s.skills={};s.skill_levels={};s.skills[id]=true;s.skill_levels[id]=0;s.cooldowns={};M.refresh(s)
 local target=M.create(s,{['名字']='test',['最大生命值']=1e12,['攻击力']=1,['护甲']=100},s.hero:get_point())
 if id~='spikes' and id~='critical' and id~='missile' then M.combat.cast(s,id,target) end
 M.combat.tick(s);M.combat.attack(s,target,false);target:remove()
end
-- Inspect actual CalcDamage with only this mode's modifiers.
s.skills={};s.skill_levels={};s.stats.crit=0;s.stats.final=0;s.stats.physical=0;s.stats.spell=0;s.stats.physical_ex=0;s.stats.spell_ex=0
M.refresh(s)
local target=M.create(s,{['名字']='armor',['最大生命值']=1e9,['攻击力']=100,['护甲']=100},s.hero:get_point());target:set('单位护甲',1000)
local function damage(source,victim,n) return CalcDamage({source=source,target=victim,damage=n,damage_type='物理',is_common_attack=function() return false end}) end
local a=damage(s.hero,target,100);assert(math.abs(a-50)<1e-6,'Documented armor curve')
local E=require 'game.map.thief.effects'
E.add(s,'固定物伤',40);E.add(s,'固定法伤',60);M.refresh(s)
assert(s.hero:get('固定物伤')==40 and s.hero:get('固定法伤')==60)
assert(math.abs(damage(s.hero,target,100)-90)<1e-6,'Physical flat damage is added after armor')
local function spell(kind) return CalcDamage({source=s.hero,target=target,damage=100,damage_type=kind,is_common_attack=function()return false end}) end
assert(math.abs(spell('法术')-110)<1e-6 and spell('真实')==100)
s.stats.spell=50;s.stats.spell_ex=100;M.refresh(s)
assert(math.abs(spell('法术')-210)<1e-6,'Fixed spell damage bypasses existing multiplier stages')
E.add(s,'法术固伤加成',50);E.add(s,'法术固伤加成ex',10);E.add(s,'绿字法术固伤',20);M.refresh(s)
assert(math.abs(s.hero:get('固定法伤')-119)<1e-6 and math.abs(spell('法术')-269)<1e-6)
E.add(s,'法术固伤加成',-50);E.add(s,'法术固伤加成ex',-10);E.add(s,'绿字法术固伤',-20)
E.add(s,'固定物伤',-40);E.add(s,'固定法伤',-60);s.stats.spell=0;s.stats.spell_ex=0;M.refresh(s)
assert(damage(s.hero,target,100)==a and spell('法术')==50,'Removing flat bonuses restores original damage')
M.stand(s,true);local b=damage(s.hero,target,100);assert(math.abs(b/a-1.15)<1e-6)
local incoming=damage(target,s.hero,100);M.stand(s,false);local normal=damage(target,s.hero,100);assert(math.abs(incoming/normal-1.25)<1e-6,'Stand penalty belongs to victim')
assert(not s.hero.restrictions['定身'])
s.heroes.AB12=true;s.heroes.AB16=true
local n=#(target.damage_events or {});M.combat.hit(s,target,100,'法术','test')
assert(#target.damage_events==n+3,'Panda and curse each attach once without recursive chains')
assert(target.damage_events[n+2].thief_tag=='hero_panda' and target.damage_events[n+2].damage_type=='物理')
assert(target.damage_events[n+3].thief_tag=='hero_curse' and target.damage_events[n+3].damage_type=='法术')
s.heroes={}
local death_count=s.deaths;p.hero:kill();H.advance(10000);assert(p.hero:is_alive() and s.deaths==death_count+1,'Death revives without three-life limit')
-- Play the defense on its normal timer, killing each actual wave and both bosses.
local boss_waves,seen_waves,styles={},{},{}
for _=1,3000 do
 H.advance(1000)
 for _,u in ipairs({table.unpack(s.enemies)}) do if u.thief_wave then seen_waves[u.thief_wave]=true end;u:kill() end
 if M.phase=='boss' then
  local style=assert(M.stage_bosses[1].show_name:match('^(.-)·第'));assert(not styles[style]);styles[style]=true
  boss_waves[#boss_waves+1]=M.wave;for _,u in ipairs({table.unpack(M.stage_bosses)}) do u:kill();u:emit('单位-死亡') end end
 if M.phase=='treasure' then break end
end
for i=1,20 do assert(seen_waves[i],'No regular mobs actually spawned in wave '..i) end
assert(table.concat(boss_waves,',')=='10,20' and s.cleared and s.wave==20 and M.treasure_left==900)
for i=1,899 do M.tick() end
assert(M.phase=='treasure' and M.treasure_left==1);M.tick()
assert(s.status=='victory' and M.ended,'Complete 20 waves and the archive window')
local gold=s.gold;H.advance(10000);assert(s.gold==gold and s.skill_timer.removed and s.income_timer.removed)
for _,w in ipairs(s.workers_list) do assert(w.timer.removed) end
print('PASS: actual runtime, 13 skill execution paths, CalcDamage armor/stand, physical purchase failure, stale challenges, revival, complete 20-wave/two-BOSS victory and postgame freeze')
