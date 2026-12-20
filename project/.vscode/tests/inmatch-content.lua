package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local R=require('game.map.thief.rules');local C=require('game.map.thief.config');local X=require('game.map.thief.experience')
assert(X[1][2]==100 and X[10][2]==750 and X[20][2]==1950)
local total=0;for lv=1,400 do total=total+X[lv][2];assert(X[lv][1]==total) end
local s=R.new(1,74);s.opening_talent.options={'thief','bag'};R.choose_talent(s,s.opening_talent.token,1);assert(R.buy_skill(s));s.choices[1].options={'blizzard'};assert(R.choose(s,s.choices[1].id,1));R.enqueue(s,'skill')
local found=false;for _,id in ipairs(s.choices[1].options) do if id:sub(1,1)=='@' then local d=C.enhancements[id:sub(2)];if d.owner=='流星雨' and d.quality==3 then found=true end end end;assert(found,'Difficulty-one first skill guarantees a quality-three enhancement')
s.choices={};R.enqueue(s,'upgrade');assert(C.upgrades[s.choices[1].options[1]].name=='强化-多重数量')
s.choices={};R.building(s,'mine');R.building(s,'grave');R.start_challenge(s,'evolution');R.complete_challenge(s,s.challenge_id)
local token=s.choices[1].id;assert(R.reroll(s,token));assert(s.evolution_refreshes==0 and s.choices[1].id~=token and not R.choose(s,token,1) and not R.reroll(s,s.choices[1].id))
local H=dofile('.vscode/tests/inmatch-fixture.lua');local M=require('game.map.thief');H.begin(M,9);s=H.p.thief
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
assert(#M.artifact_stock_order==9);local stock={};for _,id in ipairs(M.artifact_stock_order) do assert(not stock[id]);stock[id]=true end
R.transact(s,{gold=100000,diamonds=10000},'test');local before=s.diamonds
R.transact(s,{kills=1000},'test');local workers,kills=s.workers,s.kills;H.set_worker_fail(true);M.action(H.p,'research','KA03');H.set_worker_fail(false);assert(s.workers==workers and s.kills==kills and not s.tech.KA03,'Failed worker creation cannot debit')
M.action(H.p,'research','KA03');assert(s.workers==workers+1 and #s.workers_list==s.workers and s.kills==kills-100)
for _=1,3 do M.action(H.p,'blind_box') end
assert(s.blind_bought==3 and #s.inventory==3 and before-s.diamonds==100+700+1300)
for _,it in ipairs(s.inventory) do assert(it.artifact and not stock[it.id] and it.physical.owner==s.hero) end
before=s.diamonds;M.action(H.p,'blind_box');assert(s.diamonds==before and s.blind_bought==3)
while #s.inventory<6 do assert(M.interaction.give_loot(s,'loot1',1)) end
R.apply_hex(s,'神器传送门');local pending=#s.pending_artifacts;assert(pending>=1);M.refresh(s);assert(#s.pending_artifacts==pending,'Full slots retain gift without granting its passive')
M.action(H.p,'sell',s.inventory[#s.inventory].uid);assert(#s.pending_artifacts==pending-1 and #s.inventory==6,'Gift redeemed into a freed physical slot')
M.wave=1;M.phase='wave_gap';M.remaining=1;M.tick();local special;for _,u in ipairs(s.enemies) do if u.thief_elite then special=u end end;assert(M.wave==2 and special)
local native=require('jass.common');local hour=12;native.GetFloatGameState=function() return hour end
M.wave=4;M.phase='wave_gap';M.remaining=1;local count=#s.enemies;M.tick();assert(s.night and #s.enemies==count+7,'Wave five adds a chest, a special and five night guards');M.tick();assert(#s.enemies==count+7,'Night transition only fires once')
M.wave=9;M.phase='wave_gap';M.remaining=1;M.tick();assert(M.wave==10 and M.phase=='waves');M.remaining=1;M.tick();for _=1,5 do M.tick() end;assert(M.phase=='boss')
local boss=M.stage_bosses[1];local n=0;for _ in pairs(boss.thief_random_skills) do n=n+1 end;assert(n==2)
local B=require('game.map.thief.monsters');local dummy=M.create(s,{['名字']='all random skills',['最大生命值']=1000,['攻击力']=1,['护甲']=100},s.hero:get_point());B.random(dummy,s,17)
n=0;for _,lv in pairs(dummy.thief_random_skills) do n=n+1;assert(lv>=1 and lv<=3) end;assert(n==17)
M.stage_bosses[#M.stage_bosses+1]=dummy;local debuffs=B.debuffs(s.hero);assert(debuffs.speed>=50 and debuffs.attack>=10 and debuffs.armor>=10 and debuffs.hp>=5)
M.base:kill();assert(M.ended and s.status=='defeat')
print('PASS: XP curve, skill guarantees, stale reroll tokens, random stock, blind-box pool/cost/cap, physical pending gifts, special/night waves, all seventeen boss random skills and shared-base defeat')
