package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local p2=H.add_player(2)
dofile('map/script/系统/伤害/base.lua')
local M=require 'game.map.thief';H.begin(M)
local C=M.config;local s=H.p.thief;local other=p2.thief
local function action(op,arg,p) M.action(p or H.p,'skill_test',op,arg) end
action('solo','cut');assert(not s.skill_test,'Test actions require the opening talent')
for _,p in ipairs({H.p,p2}) do
 local state=p.thief;state.opening_talent.options={'thief','bag'};M.action(p,'choose_talent',state.opening_talent.token,1)
end
C.skill_test_enabled=false;action('solo','cut');assert(not s.skill_test)
C.skill_test_enabled=true
local initial=s.gold
action('full_resources')
assert(s.gold==initial and not s.sandbox and not other.sandbox,'A player cannot switch a multiplayer match to test mode')
C.skill_test_multiplayer=true -- opt-in test fixture for simultaneous dummies and ownership isolation
for _,arg in ipairs({'unknown',false,{},9}) do action('solo',arg);assert(not s.skill_test) end
action('unknown');assert(not s.skill_test)

local rules=M.rules
local probe=rules.new(3)
probe.difficulty=2
probe.opening_talent.options={'thief','bag'}
assert(rules.choose_talent(probe,probe.opening_talent.token,1))
assert(rules.enqueue(probe,'skill'))
local offer=probe.choices[1]
offer.options={'chain'}
assert(rules.choose(probe,offer.id,1))
assert(rules.enqueue(probe,'enhancement'))
offer=probe.choices[1]
offer.options={'叉状闪电_强化效果1'}
assert(rules.choose(probe,offer.id,1))
assert(probe.skill_levels.chain==2 and probe.skill_levels.blizzard==nil,
       'Enhancing an existing skill must not initialize levels for unlearned skills')

local foreign_gold,foreign_wood,foreign_kills,foreign_diamonds=other.gold,other.lumber,other.kills,other.diamonds
s.lumber=2.25;s.lumber_overdraft=true
action('full_resources')
assert(s.sandbox and other.sandbox)
assert(s.gold==800000,'Resource fill tops gold up to 800,000')
for _,key in ipairs({'lumber','kills','diamonds'})do assert(s[key]==100000000,'Other resource fill targets remain 100 million')end
assert(s.lumber_overdraft and not s.skill_test,'Resource fill preserves the conversion effect and does not start a skill test session')
assert(game.player.self.lumber_fraction==0,'Native wood fraction is refreshed after filling')
assert(other.gold==foreign_gold and other.lumber==foreign_wood and other.kills==foreign_kills and other.diamonds==foreign_diamonds,'Resource fill only affects the sender')
local ledger=#s.ledger;local earned=s.totals.gold.earned
action('full_resources');assert(#s.ledger==ledger and s.totals.gold.earned==earned,'Repeated fill cannot mint extra resources or duplicate ledger entries')
s.gold=1000000;action('full_resources');assert(s.gold==1000000,'Higher balances must never be reduced')
s.gold=799999;action('full_resources');assert(s.gold==800000,'Only the gold shortfall is restored')
local kills=s.kills;assert(M.rules.transact(s,{lumber=1},'normal conversion probe'))
assert(s.lumber==100000000 and s.kills==kills+10,'Normal lumber conversion still works after direct test grants')
s.lumber_overdraft=nil

s.skills={nature=true,fire=true};s.skill_levels={nature=2,fire=1,cut=0};s.stats.combo=s.stats.combo+15
s.vars['守护剑刃刀片数量']=1;s.vars['幽灵狼等级']=2;M.refresh(s)
local old_trees={table.unpack(s.summons)};local old_icons={};for id,icon in pairs(s.learned_icons) do old_icons[id]=icon end
local combo,crit=s.stats.combo,s.stats.crit
action('solo','cut')
assert(s.skills.cut and M.rules.count(s.skills)==1 and s.skill_test)
assert(s.skill_levels.cut==1 and s.vars['守护剑刃等级']==1,'F6 starts at level one even if a previous enhancement recorded zero')
for _,tree in ipairs(old_trees) do assert(tree.removed,'Switching away from nature removes its summons') end
for _,icon in pairs(old_icons) do assert(icon.removed,'Replaced learned-skill icons must be removed') end
assert(s.stats.combo==combo-15)
action('learn','chain');action('learn','swarm');action('learn','light')
assert(M.rules.count(s.skills)==3 and not s.skills.light,'Test combinations still fit the three skill slots')
action('level_up','cut');assert(s.skill_levels.cut==2 and s.vars['守护剑刃等级']==2)
action('level_down','cut');action('level_down','cut');assert(s.skill_levels.cut==1)
s.skill_levels.cut=100;action('level_up','cut');assert(s.skill_levels.cut==100)
s.skill_levels.cut=1;s.vars['守护剑刃等级']=1

action('targets',5);assert(#s.skill_test.targets==5)
local first_targets={table.unpack(s.skill_test.targets)};local first_timer=s.skill_test.timer
action('targets',5)
for _,u in ipairs(first_targets) do assert(u.removed) end
assert(first_timer.removed and #s.skill_test.targets==5)
local targets=s.skill_test.targets
for _,u in ipairs(targets) do assert(u.thief_owner==s.id and u:has_restriction('免死') and u:has_restriction('缴械') and u:get('护甲')==0) end
local gold=s.gold;assert(M.combat.steal(s,targets[1],100)==0 and s.gold==gold,'Wooden dummies do not pay steal income')
action('targets',100);assert(s.skill_test.targets==targets,'Invalid target counts cannot create units')
action('targets',1,p2);assert(#other.skill_test.targets==1)
local foreign=other.skill_test.targets[1]
for _,u in ipairs(M.combat.targets(s,foreign:get_point(),1e6,100)) do assert(u~=foreign,'Test targets remain private to the owning player') end

-- Drive every real skill through the synchronized action and actual damage pipeline.
for _,id in ipairs(C.skill_order) do
 action('solo',id);assert(s.skills[id] and M.rules.count(s.skills)==1)
 action('cast',id)
 if C.skills[id].raw.TriggerSystemData.jn1.CD then assert(s.learned_icons[id]:get_cd()>0,'Manual test casts also display their real cooldown') end
 if id=='missile' then assert(targets[1].last_damage.thief_missile_primary,'Missile test uses the empowered primary-attack path') end
 if id=='spikes' then assert(s.hero.last_damage.source==targets[1] and targets[1].last_damage.thief_tag=='spikes','Spikes test goes through incoming common-attack reflection') end
end
assert(s.skill_test.hits>0 and s.skill_test.total>0 and s.skill_test.last>0,'Record actual post-mitigation damage')
assert(s.actual_kills==0 and not s.hero.xp,'Dummy hits do not grant kill progress or experience')
for _=1,3 do action('solo','light');assert(s.stats.crit==crit);action('solo','fire');assert(s.stats.crit==crit and s.stats.combo==combo) end
action('solo','cut');action('cut_blades_up');action('cut_tracks_up')
H.advance(100)
assert(#s.cut_effects==8,'Panel cut modifiers update the persistent orbit')
local timer=s.cut_timer
for _=1,10 do action('cut_tracks_up') end;assert(s.vars['守护剑刃轨道数量']==3)
for _=1,20 do action('cut_blades_up') end;assert(s.vars['守护剑刃刀片数量']==10)
for _=1,20 do action('cut_blades_down');action('cut_tracks_down') end
assert(s.vars['守护剑刃刀片数量']==0 and s.vars['守护剑刃轨道数量']==0)
for _,u in ipairs(s.skill_test.targets) do if u:is_alive() then assert(u:get('生命')==u:get('生命上限'),'Dummies regenerate without becoming invulnerable') end end
action('attack');assert(s.hero.order=='attack' and s.hero.target.thief_test_dummy==s.id)
action('stop');assert(s.hero.order=='stop')
s.hero:set('生命',1);s.hero:set('魔法',0);action('heal');assert(s.hero:get('生命')==s.hero:get('生命上限') and s.hero:get('魔法')==100)
s.cooldowns.cut=999;action('cooldown');assert(not next(s.cooldowns))
action('reset_stats');assert(s.skill_test.hits==0 and s.skill_test.total==0 and s.skill_test.last==0)

action('restore');H.advance(100)
assert(not s.skill_test and s.skills.nature and s.skills.fire and M.rules.count(s.skills)==2)
assert(s.skill_levels.nature==2 and s.skill_levels.fire==1 and s.vars['幽灵狼等级']==2)
assert(s.vars['守护剑刃刀片数量']==1 and s.vars['守护剑刃轨道数量']==nil)
assert(s.stats.combo==combo and s.stats.crit==crit and #s.summons==4)
assert(timer.removed and not s.cut_effects)
for _,u in ipairs(targets) do assert(u.removed) end
assert(not foreign.removed,'Restoring one player does not clear another player’s targets')
action('targets',1);s.support_mode=true;local saved=s.skills
action('solo','cut');assert(s.skills==saved,'Support players cannot change test skills')
H.advance(100);assert(#s.skill_test.targets==0,'Support transition cleans target timers and units')
s.support_mode=false;action('targets',1)
local remaining=s.skill_test.targets[1];local remaining_timer=s.skill_test.timer
M.finish(true,'skill test fixture')
assert(remaining.removed and remaining_timer.removed and foreign.removed,'Settlement removes all players’ test units and timers')
saved=s.skills;action('solo','cut');assert(s.skills==saved,'Testing cannot bypass the postgame freeze')
local end_gold,end_wood,end_kills,end_diamonds=s.gold,s.lumber,s.kills,s.diamonds
action('full_resources');assert(s.gold==end_gold and s.lumber==end_wood and s.kills==end_kills and s.diamonds==end_diamonds,'Resource fill cannot bypass settlement')
print('PASS: nine-skill F6 actions, enhancement-to-test level initialization, test damage and target isolation, limits, restoration and cleanup')
