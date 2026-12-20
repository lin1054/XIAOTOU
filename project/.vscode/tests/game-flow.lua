-- 非默认配置直接写入 XLS，验证规则和实际 engine 消费同一份数据。
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local factory=assert(loadfile('map/script/xlsx.lua'))()
XLS=factory.init({})
local validate=require 'game.map.thief.flow'
local function invalid(change)
 local data=factory.init({});change(data['游戏流程']);local ok,err=pcall(validate,data)
 assert(not ok and tostring(err):find('游戏流程配置无效',1,true),'Invalid flow must fail with context')
end
invalid(function(f) f.resources[1].cooldown=0 end)
invalid(function(f) f.waves[1].unit='missing' end)
invalid(function(f) f.bosses[#f.bosses].wave=19 end)
invalid(function(f) f.growth.chest_weights={0,0,0,0} end)
invalid(function(f) f.growth.chest_weights={0,0,0,1} end)
invalid(function(f) f.match.mode_seconds=1.5 end)
invalid(function(f) f.waves[2]=nil end)
invalid(function(f) f.growth.level_upgrade_count=-1 end)
invalid(function(f) f.growth.initial_skill_free=-1 end)
invalid(function(f) f.reward_chest.every=0 end)
invalid(function(f) f.reward_chest.options=5 end)
local F=XLS['游戏流程']
F.initial.gold=1234;F.initial.lumber=99;F.initial.kills=9;F.initial.diamonds=7;F.initial.slots=2;F.initial.auxiliary_limit=1
F.hero.hp=4321;F.base.hp=9876
F.match.wave_gap=0;F.match.treasure_seconds=2;F.match.mode_seconds=3;F.match.default_difficulty=2;F.match.preparation_base=2;F.match.preparation_min=1;F.match.revive_seconds=2
F.spawn.interval=.2;F.spawn.first_cap=2;F.spawn.base_cap=2;F.spawn.cap_per_wave=0;F.spawn.max_cap=2
F.waves={{unit='gw03',seconds=2,choice='auxiliary'},{unit='gw04',seconds=1},{unit='gw05',seconds=1}}
F.bosses={{wave=2,unit='Gc01',warning=1,seconds=4,skills=0,resume_seconds=2,reward_unit='ga11',reward_count=2,reward_lifetime=1},
 {wave=3,unit='Gc02',warning=1,seconds=3,skills=0,final=true}}
F.resources[1].count=2;F.resources[1].cooldown=1
F.challenges.seconds=2;F.challenges.retry=1;F.challenges.main_stage_size=2;F.challenges.hex_cost={2,9};F.challenges.swallow_limit=2
F.growth.skill_limit=1;F.growth.options=2;F.growth.skill_cost='7+lv';F.growth.chest_need=3;F.growth.chest_step=2
F.growth.level_upgrade_count=2
F.growth.chest_weights={0,0,1,0}
F.growth.experience={base=10,per_level=2,steps={{every=2,amount=5}}}
F.shops.artifact_stock=2;F.shops.kill_refresh_seconds=3;F.shops.kill_cost='10+P'
F.quests[1].gold=77
for i=#XLS['主线挑战'],5,-1 do XLS['主线挑战'][i]=nil end
validate(XLS)
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');local R=M.rules;local C=M.config
assert(C.flow==F and C.quests==F.quests and C.hero==F.hero)
assert(C.wave_count==3 and C.main_count==4 and C.main_stages==2 and #C.hex_cost==2)
assert(C.waves[1]==XLS['怪物'].gw03)
M.start();local s=M.states[1]
local xp=require('game.map.thief.experience');assert(xp[2][1]==31 and xp[2][2]==19)
assert(s.gold==1234 and s.lumber==99 and s.kills==9 and s.diamonds==7 and s.slots==2 and s.auxiliary_limit==1)
assert(not s.hero and not M.base and #M.artifact_stock_order==2 and M.spawn_timer.interval==200)
assert(s.revive_left==nil and C.revive_seconds==2 and s.kill_refresh_left==3)
H.advance(2000);assert(M.phase=='mode' and not s.hero)
H.advance(1000);assert(M.phase=='talent' and M.mode=='idle' and M.difficulty==2 and not s.hero,'Timeout must select mode before talent or hero creation')
-- Exercise the explicit normal-mode branch before talents/hero creation as well.
M.phase='mode';M.action(H.p,'mode',2,'normal');assert(M.phase=='talent' and M.remaining==1)
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
assert(M.base:get('生命上限')==9876 and M.phase=='preparation')
local upgrades=0;for _,offer in ipairs(s.choices) do if offer.kind=='upgrade' then upgrades=upgrades+1 end end
s.hero:set_level(2);local after=0;for _,offer in ipairs(s.choices) do if offer.kind=='upgrade' then after=after+1 end end
assert(after-upgrades==2,'Configured upgrade count per hero level must come from XLS')
H.advance(1000);assert(M.wave==1 and M.remaining==2)
H.advance(400);assert(#s.enemies==2,'Configured first-wave cap must apply')
assert(s.resource_cooldowns.gold==s.elapsed+1 and #s.resource_units==0,'Ready resource challenge starts automatically and landing is delayed')
assert(not M.resource(s,'gold'),'Configured cooldown must reject repeat')
R.progress(s,'blink');local before=s.gold;R.claim(s);assert(s.gold==before+77,'Quest reward must come from XLS')
M.chest(s);local chest=s.choices[#s.choices];for _,quality in ipairs(chest.qualities) do assert(quality==3) end
local q=R.new(2);q.talent='thief';q.choices={};assert(q.chest_need==3)
q.skill_free=0
local lumber=q.lumber;assert(R.buy_skill(q));assert(q.lumber==lumber-8 and R.skill_price(q)==8)
assert(R.choose(q,R.skill_offer(q).id,1) and R.skill_price(q)==9,'Configured formula follows completed skill-selection level')
q.skills.cut=true;q.skill_levels.cut=0
for _,key in ipairs(R.pool(q,'skill')) do assert(key:sub(1,1)=='@' or key:sub(1,1)=='&','Configured skill slot cap') end
q.challenge='ready';assert(R.start_challenge(q));assert(q.challenge_left==2)
assert(R.fail_challenge(q) and q.retry_left==1)
q.challenge='ready';assert(R.start_challenge(q));assert(R.complete_challenge(q,q.challenge_id))
assert(R.start_challenge(q));assert(R.complete_challenge(q,q.challenge_id) and q.main_stage==1)
H.advance(1000);assert(#s.resource_units==2,'Configured resource count at landing')
H.advance(2600);assert(M.wave==2 and M.phase=='boss' and M.boss_left==4)
local units=#H.units;M.stage_bosses[1]:kill();assert(M.phase=='wave_gap' and M.remaining==2 and #H.units==units+2)
H.advance(4000);assert(M.wave==3 and M.phase=='boss' and M.boss_left==3)
M.stage_bosses[1]:kill();assert(M.phase=='treasure' and s.cleared and M.treasure_left==2)
local gold=s.gold;H.advance(2000);assert(M.ended and s.status=='victory' and s.gold==gold,'Configured match still freezes after final BOSS')
print('PASS: non-default XLS flow drives initial state, hero/base, wave roster/caps/timing, mode timeout, BOSS stages/final victory, resource cooldown/count, quests, growth prices/limits/weights and challenge timing; invalid configurations fail')
package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua')
local text={};for _,frame in ipairs(U.frames) do if frame.text then text[#text+1]=frame.text end end;text=table.concat(text,'\n')
for _,value in ipairs({'防守3波；3秒','/3波','/4 阶段','/2 符文','/2|n'}) do assert(text:find(value,1,true),'UI retained old flow text: '..value) end
U.find('资源挑战').on_button_clicked();U.loops[1]()
assert(U.modal.buttons[1].caption.text:find('1秒冷却',1,true))
game.thief.artifact_stock_order=M.artifact_stock_order
U.find('神器商店').on_button_clicked();U.loops[1]()
assert(U.messages[#U.messages].params[1]=='select_shop' and U.messages[#U.messages].params[2]=='artifact')
local state=M.states[1];local price=R.blind_price(state)
M.interaction.refresh_progression_products(state)
local found=false;for _,entry in pairs(state.products) do if entry.action=='blind_box' then assert(entry.skill.title:find('/3',1,true) and entry.skill.title:find(tostring(price),1,true));found=true end end
assert(found,'Configured blind-box limit and price appear in the physical store')
print('PASS: UI displays configured wave/main/hex totals, mode timer, resource cooldown and shared blind-box price')
