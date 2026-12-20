package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local C=require('game.map.thief.config');local R=require('game.map.thief.rules');local F=require('game.map.thief.formula');local A=R.auxiliary
local function eq(a,b,msg) assert(math.abs(a-b)<1e-6,(msg or '')..' '..tostring(a)..' != '..tostring(b)) end
local function new() local s=R.new(1,12345);s.opening_talent.options={'thief','bag'};assert(R.choose_talent(s,s.opening_talent.token,1));s.choices={};return s end
assert(#C.waves==20 and #C.main==60 and #C.skill_order==9 and #C.hero_order==20 and #C.quests==15)
eq(F.eval('〔9-魔法飞弹施法间隔〕↓1',{['魔法飞弹施法间隔']=20}),1)
eq(F.eval('250*lv*lv*(1+(lv-1)*0.5)',{lv=2}),1500)
eq(F.eval('10w\\15w',{},2),150000);eq(F.eval('10+lv2*5↑70',{lv2=100}),70)
assert(not pcall(F.eval,'1/0'))
local s=new();eq(s.gold,1000);eq(s.kills,0)
assert(not R.transact(s,{gold=-1001,diamonds=100},'invalid'));eq(s.gold,1000);eq(s.diamonds,0)
assert(not R.transact(s,{gold=0/0},'nan'))
s.stats.steal=9999;s.stats.efficiency=150;eq(R.steal(s),25000);s.stats.efficiency=250;eq(R.steal(s),32142)
assert(R.building(s,'mine'));assert(not R.building(s,'mine'))
for n=1,60 do
 assert(R.start_challenge(s));local token=s.challenge_id
 assert(R.complete_challenge(s,token));assert(not R.complete_challenge(s,token),'No duplicate main rewards')
 eq(s.main_completed,n);eq(s.main_stage,n//4)
end
assert(s.challenge=='success');assert(not R.start_challenge(s));eq(s.stats.efficiency,250+45*2+15*5)
s=new();R.building(s,'mine');assert(R.start_challenge(s));local token=s.challenge_id;assert(R.fail_challenge(s));assert(not R.complete_challenge(s,token))
R.building(s,'grave');assert(R.start_challenge(s,'evolution'));assert(R.complete_challenge(s,s.challenge_id))
s.choices[1].options={'AB06','AB02','AB01'};assert(R.choose(s,s.choices[1].id,1));assert(s.heroes.AB06 and s.conversion=='法术')
assert(not R.start_challenge(s,'evolution'));R.building(s,'castle');assert(R.start_challenge(s,'evolution'));assert(R.complete_challenge(s,s.challenge_id))
for _,id in ipairs(s.choices[1].options) do assert(id~='AB06') end
s.choices[1].options={'AB02','AB07','AB01'};local choice=s.choices[1].id;assert(R.choose(s,choice,1));assert(not R.choose(s,choice,1));assert(s.heroes.AB06 and s.heroes.AB02 and not s.heroes.AB07 and s.conversion=='法术');assert(not R.start_challenge(s,'evolution'))
s=new();R.transact(s,{diamonds=20000},'test')
for n=1,4 do local before=s.diamonds;assert(R.start_challenge(s,'hex'));eq(before-s.diamonds,C.hex_cost[n]);assert(R.complete_challenge(s,s.challenge_id));assert(not R.start_challenge(s,'hex'));local attempts=0;while s.hex_pending do attempts=attempts+1;assert(attempts<100);R.choose(s,s.choices[1].id,1) end;eq(s.hex_completed,n) end
assert(not R.start_challenge(s,'hex'))
s=new();R.transact(s,{gold=1e9,diamonds=1e6},'test');assert(R.buy(s,'gem'));local it=s.inventory[1]
for lv=2,10 do assert(R.upgrade(s,it.uid));eq(it.level,lv) end
local before=s.diamonds;assert(not R.upgrade(s,it.uid));eq(s.diamonds,before)
assert(R.start_challenge(s,'swallow'));assert(R.complete_challenge(s,s.challenge_id));eq(s.swallowed,1)
assert(not R.start_challenge(s,'swallow') and not R.buy(s,'gem'));eq(s.stats.steal,60001)
for _,id in ipairs({'gloves','staff','wand'}) do assert(R.buy(s,id));local item=s.inventory[#s.inventory];for _=2,6 do assert(R.upgrade(s,item.uid)) end;assert(not R.upgrade(s,item.uid)) end
s=new();s.skills.light=true;s.skill_levels.light=1;s.skills.blizzard=true;s.skill_levels.blizzard=1
R.apply(s,C.enhancements['流星雨_强化效果3'].effect);eq(s.vars['流星雨施法间隔'],2);assert(not s.vars['神圣新星施法间隔'])
s.equipment={haste=200};eq(A.interval(s,10,.01),5);s.skill_flat_cooldown=2;eq(A.interval(s,1,.3),.005)
for _,id in ipairs(C.tech_order) do local x=new();R.transact(x,{gold=1e15,diamonds=1e12,kills=1e9},'test');x.investment_unlocked=true;for key,d in pairs(C.tech) do x.tech[key]=d.cap end;x.tech[id]=0
 for lv=1,C.tech[id].cap do assert(R.research(x,id),id..' Lv'..lv);eq(x.tech[id],lv) end;assert(not R.research(x,id))
end
s=new();s.kills=10000;assert(R.refresh_kill(s));assert(s.kill_options[1]=='KD09');local before=s.kills;assert(R.buy_kill(s,s.kill_token,1));eq(before-s.kills,300);eq(s.stats.lumber_income,.5);assert(not R.buy_kill(s,s.kill_token,1))
for _,id in ipairs(C.artifact_order) do local x=new();x.diamonds=1e9;assert(R.buy_artifact(x,id),id);if C.artifacts[id].name~='国王之冠' and C.artifacts[id].name~='鸡太美' then assert(not R.buy_artifact(x,id)) end end
for id in pairs(C.hexes) do local x=new();x.skills.blizzard=true;x.skill_levels.blizzard=1;R.apply_hex(x,id) end
for id in pairs(C.chests) do for quality=1,4 do local x=new();R.apply_chest(x,id,quality) end end
s=new();assert(R.finish(s,true,'test'));assert(not R.transact(s,{gold=100},'late'));assert(not R.finish(s,false,'late'))
print('PASS: full in-match config, arithmetic boundaries, atomic resources, 60 main stages, stale tokens, dual evolution/conversion, four hex costs, swallow cap, all equipment chains, independent cooldown, all tech/artifact/hex/chest effects and settlement freeze')
