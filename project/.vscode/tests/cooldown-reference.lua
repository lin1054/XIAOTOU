package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');H.play(M)
local A=require('game.map.thief.auxiliary')
local s=M.states[1]
local function near(a,b) assert(math.abs(a-b)<1e-10,tostring(a)..' ~= '..tostring(b)) end
-- Reference: 控制台数据.lua 25-37, nonpositive fallback BEFORE haste division.
for _,base in ipairs({0,.005,.01,.1,2,10}) do
 for _,flat in ipairs({-12,-2,0,3}) do
  for _,haste in ipairs({-199,-120,0,200,800,1800,20000}) do
   s.stats.flat_cd=flat;s.equipment.haste=haste;s.skill_flat_cooldown=2;s.artifact_names={['葫芦法器']=1}
   local expected=base+flat-3;if expected<=0 then expected=.01 end
   near(A.interval(s,base),expected/(1+haste/200))
  end
 end
end
s.stats.flat_cd=0;s.skill_flat_cooldown=0;s.artifact_names={};s.equipment.haste=200
near(A.interval(s,.005),.0025)
near(A.interval(s,0),.005)
near(A.interval(s,10),5)
s.equipment.haste=1800;near(A.interval(s,10),1) -- 90% reduction is allowed.
s.equipment.haste=20000;near(A.interval(s,10),10/101)
local S=M.combat
local cd=S.cooldown(s,'blizzard')
near(S.begin_cooldown(s,'blizzard'),cd)
near(s.cooldowns.blizzard,game.clock()/1000+cd)
near(s.cooldown_durations.blizzard,cd)
near(A.scale_cooldown(2,-200),200);near(A.scale_cooldown(2,-300),200)
print('PASS: reference formula, negative haste boundaries; positive sub-0.01 values, nonpositive fallback, uncapped haste, real cooldown deadline and display duration')
local floors={blizzard=2,chain=1,swarm=2,light=.5,nature=1}
s.stats.flat_cd=0;s.equipment.haste=200
for id,minimum in pairs(floors)do
 near(M.config.cooldown_min[id],minimum);s.skills[id]=true
 s.vars[M.config.skills[id].name..'施法间隔']=100
 near(S.cooldown(s,id),id=='chain' and 1 or minimum/2)
end
s.vars['神圣新星治疗减冷却']=1;S.begin_cooldown(s,'light',5)
S.healed(s,s.hero:get('生命上限'));near(s.cooldowns.light,game.clock()/1000)
local D=require 'game.map.thief.description'
local tip=D.skill(s,'light'):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','')
assert(tip:find('基础间隔下限：0.5秒',1,true))

s.vars['叉状闪电施法间隔']=0
s.equipment.haste=200
near(S.cooldown(s,'chain'),2)
s.vars['叉状闪电施法间隔']=2
s.equipment.haste=20000
s.skill_flat_cooldown=2
s.artifact_names={['葫芦法器']=1}
near(S.cooldown(s,'chain'),1)
near(S.begin_cooldown(s,'chain',.25),1)
near(s.cooldowns.chain,game.clock()/1000+1)
local chain_tip=D.skill(s,'chain'):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','')
assert(chain_tip:find('冷却：1秒',1,true) and chain_tip:find('最终冷却下限：1秒',1,true))

for _,timer in ipairs({M.timer,M.spawn_timer,s.skill_timer,s.income_timer})do timer:remove()end
s.skills={chain=true};s.cooldowns={}
local center=s.hero:get_point()
local enemy=H.unit(H.enemy,'cooldown-target',H.point(center[1]+200,center[2]));enemy.thief_owner=s.id
enemy:set('单位生命',1e12);enemy:set('生命',1e12)
S.learning.cycle(s)
local started=s.cooldown_started.chain
local remaining,duration=require('game.map.thief.interaction').skill_cooldown(s,'chain')
near(remaining,1);near(duration,1)
H.advance(990,10);S.learning.cycle(s)
near(s.cooldown_started.chain,started)
H.advance(10,10);S.learning.cycle(s)
near(s.cooldown_started.chain,started+1)
print('PASS: base cooldown floors, final 1s Forked Lightning floor, actual recast timing, healing CD shortcut and tooltips')
