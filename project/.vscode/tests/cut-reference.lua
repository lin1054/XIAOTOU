package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
dofile('map/script/系统/伤害/base.lua')
local M=require 'game.map.thief'
local Cut=require 'game.map.thief.cut'
local T=require 'game.map.thief.talents'
H.play(M)
local s=M.states[1]
local combat=M.combat
for _,timer in ipairs({M.timer,M.spawn_timer,s.skill_timer,s.income_timer}) do timer:remove() end
local test_units={}
local function reset()
 Cut.clear(s)
 for _,unit in ipairs(test_units) do
  if not unit.removed then unit:remove() end
 end
 test_units={}
 s.vars={}
 s.stats.area=0
 s.skill_area_bonus=0
 s.stats.crit=0
 s.skills={cut=true}
 s.skill_levels.cut=1
 s.hero:set_point_mover2(H.point(0,0))
 s.hero:set('单位攻击',100)
 s.hero:set('暴击几率',0)
end
local function enemy(x,y,hp,armor)
 local unit=M.create(s,{
  ['名字']='guardian-blade-target', ['最大生命值']=hp or 1e9,
  ['攻击力']=1, ['护甲']=armor or 0,
 },H.point(x,y))
 test_units[#test_units+1]=unit
 return unit
end
local function hits(unit,tag)
 local n=0
 for _,event in ipairs(unit.damage_events or {}) do
  if event.thief_tag==(tag or 'cut') then n=n+1 end
 end
 return n
end
local function near(a,b)
 assert(math.abs(a-b)<1e-6,tostring(a)..' ~= '..tostring(b))
end

reset()
local p=Cut.profile(s)
assert(p.total_blades==2 and p.range==300 and p.radii[1]==300,'Level one radius is 300')
near(p.pulse_interval,.5)
local center,edge,outside=enemy(0,0),enemy(300,0),enemy(301,0)
combat.tick(s)
for _=1,10 do combat.cast(s,'cut',center) end
H.advance(490,10)
assert(hits(center)==0 and hits(edge)==0,'Damage waits for the first period')
H.advance(30,10)
assert(hits(center)==1 and hits(edge)==1 and hits(outside)==0,'One pulse hits each enemy at or within 300')
near(center.last_damage.final_damage,200)
assert(center.last_damage.thief_cast==edge.last_damage.thief_cast,'Each pulse shares one cast identity')
local late=enemy(150,0)
combat.cast(s,'cut',late)
assert(hits(late)==0,'Manual testing cannot duplicate a periodic pulse')
H.advance(510,10)
assert(hits(center)==2 and hits(edge)==2 and hits(late)==1)

reset()
s.skill_levels.cut=3
s.vars['守护剑刃刀片数量']=2
s.vars['守护剑刃轨道数量']=1
local enhancements=M.config.enhancements
local rules=M.rules
rules.apply(s,enhancements['守护剑刃_强化效果3'].effect)
rules.apply(s,enhancements['守护剑刃_强化效果4'].effect)
p=Cut.profile(s)
assert(p.blades==8 and p.tracks==2 and p.total_blades==16)
near(p.range,700)
near(p.pulse_interval,.5/1.2)
center=enemy(0,0)
local extended_edge,extended_outside=enemy(700,0),enemy(701,0)
combat.tick(s)
H.advance(410,10);assert(hits(center)==0)
H.advance(20,10)
assert(hits(center)==1 and hits(extended_edge)==1 and hits(extended_outside)==0,'The range enhancement adds 200 map units')
H.advance(600,10);assert(hits(center)==2,'Rotation speeds up pulses independently of visual blade count')
near(center.last_damage.final_damage,600)

reset()
s.skill_levels.cut=3
local original_strength=s.hero:get('单位力量')
local original_agility=s.hero:get('单位敏捷')
s.hero:set('单位力量',800)
s.hero:set('单位敏捷',100)
rules.apply(s,enhancements['守护剑刃_强化效果5'].effect)
rules.apply(s,enhancements['守护剑刃_强化效果6'].effect)
rules.apply(s,enhancements['守护剑刃_强化效果8'].effect)
local inner,overlap,outer,outside=enemy(100,0),enemy(250,0),enemy(500,0),enemy(501,0)
combat.tick(s)
H.advance(520,10)
assert(hits(inner)==1 and hits(overlap)==1 and hits(outer)==1 and hits(outside)==0)
near(inner.last_damage.final_damage,1300)
near(overlap.last_damage.final_damage,1300)
near(outer.last_damage.final_damage,1300)
s.hero:set('单位力量',original_strength)
s.hero:set('单位敏捷',original_agility)

reset()
rules.apply(s,enhancements['守护剑刃_强化效果6'].effect)
local inner_edge,gap,outer_edge=enemy(100,0),enemy(150,0),enemy(200,0)
combat.tick(s);H.advance(520,10)
near(inner_edge.last_damage.final_damage,400)
near(gap.last_damage.final_damage,200)
near(outer_edge.last_damage.final_damage,200)
rules.apply(s,enhancements['守护剑刃_强化效果8'].effect)
H.advance(510,10)
near(gap.last_damage.final_damage,200)
near(outer_edge.last_damage.final_damage,400)

reset()
local crowd={}
for _=1,12 do crowd[#crowd+1]=enemy(100,0) end
local queries=0
local selector=game.selector
game.selector=function() queries=queries+1;return selector() end
combat.tick(s);H.advance(490,10)
assert(queries==0,'Visual rotation does not scan enemies before damage is due')
H.advance(30,10)
assert(queries==1,'All blades share the target lookup for a pulse')
game.selector=selector
for _,target in ipairs(crowd) do assert(hits(target)==1) end

reset()
local between,new_center=enemy(600,0),enemy(1280,0)
combat.tick(s)
s.hero:set_point_mover2(H.point(1200,0))
H.advance(520,10)
assert(hits(between)==0 and hits(new_center)==1,'A blink changes the pulse center without a damage trail')

reset()
s.vars['守护剑刃血色回血']=1
s.hero:set('生命',400)
local survivor=enemy(100,0)
combat.tick(s);H.advance(520,10)
assert(hits(survivor)==1 and s.hero:get('生命')==400,'Blood blades heal only on a kill')

reset()
s.vars['守护剑刃血色回血']=1
s.vars['守护剑刃伤害偷钱']=.4
s.vars['守护剑刃绞肉']=1
s.hero:set('生命',400)
local victim=enemy(150,0,100)
local neighbor=enemy(330,0)
local max_hp=s.hero:get('生命上限')
local steals=0
local steal=combat.steal
combat.steal=function(state,target,...)
 if target==victim then
  steals=steals+1
  assert(target:is_alive(),'Skill steal is captured before lethal damage')
 end
 return steal(state,target,...)
end
combat.tick(s);H.advance(520,10)
combat.steal=steal
assert(not victim:is_alive() and steals==1)
near(s.hero:get('生命'),400+max_hp*.01)
assert(hits(neighbor)==0 and hits(neighbor,'cut_explosion')==1,'Death blast has its own center and radius')
near(neighbor.last_damage.final_damage,200)

reset()
s.vars['守护剑刃伤害减甲']=1
s.vars['守护剑刃伤害增加力量']=.2
local armored=enemy(100,0,1e9,10)
local strength=s.stats.strength
local original_random=T.random
T.random=function(_,limit) assert(limit==10000);return 1501 end
combat.tick(s);H.advance(520,10)
assert(armored:get('护甲')==10)
near(s.stats.strength-strength,.2)
Cut.clear(s)
T.random=function() return 1500 end
combat.tick(s);H.advance(520,10)
assert(armored:get('护甲')==9,'Armor reduction includes the exact 15% boundary')
T.random=original_random

reset()
local foreign=enemy(100,0)
foreign.thief_owner=2
local invulnerable=enemy(100,0)
invulnerable:add_restriction('无敌')
combat.tick(s);H.advance(520,10)
assert(hits(foreign)==0 and hits(invulnerable)==0)
local effects,timer=s.cut_effects,s.cut_timer
M.finish(true,'guardian blade fixture')
assert(timer.removed and not s.cut_orbit)
for _,effect in ipairs(effects) do assert(effect.removed) end
print('PASS: Guardian Blade fixed pulses, level and upgrade range, two damage bands, overlap, agility, steal, heal, explosion and cleanup')
