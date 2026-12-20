package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local R,C=M.rules,M.config;local s=M.states[1]
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
local function count(kind)local n=0;for _,q in ipairs(s.choices) do if q.kind==kind then n=n+1 end end;return n end
s.choices={};s.hero:set_level(2);assert(count('upgrade')==1)
s.hero:set_level(5);assert(count('upgrade')==4,'Skipped levels pay each new level exactly once')
s.hero:set_level(5);assert(count('upgrade')==4)
local function next_wave()
 M.remaining=1;M.tick();assert(M.phase=='wave_gap' and M.remaining==3)
 for i=1,3 do M.tick() end
end
M.phase='waves';M.wave=1;next_wave()
assert(M.wave==2 and count('upgrade')==4 and count('reward_chest')==0,'Wave end alone grants no ordinary upgrade')
next_wave();assert(M.wave==3 and count('upgrade')==4 and count('reward_chest')==0)
local chest;for _,u in ipairs(s.enemies) do if u.thief_reward_chest then assert(not chest);chest=u end end
assert(chest and chest.show_name=='奖励宝箱','Every third wave spawns one reward chest per active player')
assert(chest.model=='491.mdx' and chest:has_restriction('定身') and not chest:has_restriction('缴械') and chest.order=='attack','Large reward chests use 491, stay rooted and retain attacks')
local small=M.create(s,C.plan.units['怪物'].gba3,s.hero:get_point())
assert(small.model=='305.mdx' and small:has_restriction('定身') and small:has_restriction('缴械') and small:get('移动速度')==0 and small.order=='stop','Small chests use 305 and cannot move or attack')
H.advance(1600,100)
assert(small.order=='stop' and chest.order=='attack' and chest:has_restriction('定身'),'Periodic targeting must never reactivate small chests or unroot large chests')
small:remove()
chest:kill();chest:emit('单位-死亡')
assert(count('reward_chest')==1 and count('upgrade')==4,'Chest death opens reward selection once; it does not directly give an upgrade')
local q=R.growth_offer(s);assert(q.kind=='reward_chest');q.options={'upgrade'}
M.action(H.p,'choose',q.id,1);assert(count('reward_chest')==0 and count('upgrade')==5)
M.action(H.p,'choose',q.id,1);assert(count('upgrade')==5,'Chest choice token cannot pay twice')
for _,id in ipairs(R.pool(s,'reward_chest')) do assert(id~='skill','No skill-level reward before learning a skill') end
s.skills.cut=true;s.skill_levels.cut=0
local found=false;for _,id in ipairs(R.pool(s,'reward_chest')) do if id=='skill' then found=true end end;assert(found)
R.enqueue(s,'reward_chest');q=R.growth_offer(s);q.options={'skill'};q.skill_id='cut'
assert(R.choose(s,q.id,1) and s.skill_levels.cut==1 and s.vars['守护剑刃等级']==1)
s.choices={};local expected=0
for _,d in ipairs(C.quests) do if d.choice=='upgrade' then R.progress(s,d.id,d.goal);assert(R.claim(s));expected=expected+1;assert(count('upgrade')==expected) end end
assert(expected==7 and not R.claim(s) and count('upgrade')==7,'Seven task upgrades claim exactly once')
s.choices={};s.challenge='ready';s.main_completed=0
for i=1,4 do assert(R.start_challenge(s));assert(R.complete_challenge(s,s.challenge_id));assert(count('upgrade')==(i==4 and 1 or 0)) end
assert(not R.complete_challenge(s,s.challenge_id) and count('upgrade')==1)
s.vars['主线强化选择奖励概率']=100
for _=5,8 do assert(R.start_challenge(s));assert(R.complete_challenge(s,s.challenge_id)) end
assert(count('upgrade')==3,'Stage reward plus optional stage-only bonus; no unconditional account perk')
local monster=M.create(s,C.plan.units['怪物'].ga05,s.hero:get_point());monster:kill();monster:emit('单位-死亡')
assert(count('upgrade')==4,'Configured enhancement-monster kill reward is paid once')
R.enqueue(s,'reward_chest');q=R.growth_offer(s);q.options={'skill'};q.skill_id='missing'
assert(not R.choose(s,q.id,1) and count('reward_chest')==1,'Stale skill-level targets refresh only their own chest')
M.finish(false,'测试结束');local n=#s.choices;chest:emit('单位-死亡');s.hero:set_level(6)
assert(#s.choices==n,'Settlement stops level and death grants')
print('PASS: per-level upgrades, skipped/repeated events, no fixed wave grant, every-third-wave reward chests, conditional upgrade reward, skill eligibility, seven tasks, main-stage rewards/bonus, monster kill and settlement guards')
