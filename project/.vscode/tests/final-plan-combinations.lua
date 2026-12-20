local H=dofile('.vscode/tests/inmatch-fixture.lua');H.add_player(2)
dofile('map/script/系统/伤害/base.lua')
local M=require 'game.map.thief';H.play(M);local S,R=M.combat,M.rules;local V=S.evolution;local L=S.learning
local a,b=M.states[1],M.states[2]
M.timer:remove();M.spawn_timer:remove()
for _,s in ipairs(M.states)do s.skill_timer:remove();s.income_timer:remove();s.hero:set_point_mover2(H.point(10000+s.id*100,10000));s.hero:set('生命',10000);s.heroes={AB11=true};s.evolutions={'AB11'};s.paladin_armor=0;s.stats.armor=0;M.refresh(s)end
local function near(x,y)assert(math.abs(x-y)<1e-6,x..' ~= '..y)end
near(a.hero:get('护甲'),320*1.16);near(b.hero:get('护甲'),320*1.16)
V.tick(a);V.tick(b);local base=M.base;local base_armor=base:get('护甲')
for _=1,70 do M.tick()end
near(a.paladin_armor,120);near(b.paladin_armor,120);near(a.stats.armor,120)
b.hero:set_point_mover2(H.point(50000,50000));M.refresh(a);near(a.hero:get('护甲'),(120+320)*1.16)
a.heroes={};a.evolutions={};V.clear(a);M.refresh(a);near(a.hero:get('护甲'),120)
-- A player's proc quota is independent of the other player's quota.
local u=H.unit(H.enemy,'target',H.point(10200,10000));u.thief_owner=1;u:set('单位生命',1e12);u:set('生命',1e12)
local function count(tag)local n=0;for _,d in ipairs(u.damage_events or {})do if d.thief_tag==tag then n=n+1 end end;return n end
a.bonus_hits={};for i=1,50 do S.hit(a,u,1,'物理','test_bonus',true)end;assert(count('test_bonus')==32)
H.advance(1000,10);S.hit(a,u,1,'物理','test_bonus',true);assert(count('test_bonus')==33)
-- All three qualities are actually selectable, and an exhausted upgrade is excluded.
a.skills={blizzard=true};a.skill_levels={blizzard=1};a.auxiliary={};a.enhancement_counts={};a.difficulty=2;a.first_skill_guarantee=nil
local seen={};for _=1,250 do a.choices={};assert(R.enqueue(a,'enhancement'));for _,key in ipairs(a.choices[1].options)do seen[M.config.enhancements[key].quality]=true end end
assert(seen[1]and seen[2]and seen[3]);a.enhancement_counts['流星雨_强化效果1']=5
for _,key in ipairs(R.pool(a,'enhancement'))do assert(key~='流星雨_强化效果1')end
-- A level-four barrage has enough arrows to exercise the five-layer burn cap.
a.skills={fire=true};a.skill_levels={fire=4};a.vars={['急速射击灼烧']=1,['急速射击叠加灼烧']=1,['急速射击弹幕']=1};a.bonus_hits={};M.refresh(a)
a.hero:set_point_mover2(H.point(10000,10000));local speed=a.hero:get('攻击速度');L.cast(a,'fire',u);assert(a.hero:get('攻击速度')>speed)
H.advance(1700,10);local burn=a.learning.burns.fire and a.learning.burns.fire[u];assert(burn and burn.layers==5)
L.clear(a);M.refresh(a);near(a.hero:get('攻击速度'),speed);assert(not next(a.learning.tasks))
-- Non-stacking flame-rain pulses remain independent across all three waves.
a.skills={blizzard=true};a.skill_levels={blizzard=1};a.vars={['流星雨火焰雨']=1};a.bonus_hits={};M.refresh(a)
local before=count('blizzard');L.cast(a,'blizzard',u);H.advance(4500,10);assert(count('blizzard')-before==6)
-- Every hero tooltip resolves the new stage/hero-level variables and ranges.
local D=require 'game.map.thief.description';a.main_stage=15
for _,id in ipairs(M.config.hero_order)do local text=D.render(a,M.config.heroes[id]);assert(not text:find('主线阶段',1,true)and not text:find('〔',1,true),id..': '..text)end
assert(D.render(a,M.config.heroes.AB06):find('提高49%',1,true),'Standalone percent formulas preserve percentage units')
assert(D.render(a,M.config.heroes.AB15):find('恢复100%生命',1,true),'Tranquility tooltip reflects its healing cap')
near(tonumber((D.render(a,{text='<最大生命*〔(9+1.8*主线阶段)%〕>'}))),a.hero:get('生命上限')*.36)
print('PASS: cooperative aura maximum, +120 armor cap, independent proc limits, all quality draws, burn cap, rain waves, restoration and 20 hero tooltips')
