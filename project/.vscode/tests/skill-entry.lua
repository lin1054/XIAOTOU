package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua');local M=require 'game.map.thief';H.begin(M)
local R,C,s=M.rules,M.config,M.states[1]
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
assert(s.skill_free==1 and #s.choices==0 and s.choice_skill.key=='F')
assert(s.hero.skills[11]==s.choice_skill,'Skill selection occupies the third button in the top row')
assert(s.choice_skill.title:find('技能选择',1,true) and not s.choice_skill.title:find('成长',1,true))
local messages=#H.messages;s.choice_skill:on_local_mouse_click();s.choice_skill:on_local_mouse_click()
assert(#H.messages==messages+1 and H.messages[#H.messages].params[1]=='buy_skill' and s.skill_free==1,'Local skill click sends one request and does not change resources')
local opened=0;game.instance:event_path()('小偷-打开技能选择')(function(_,p)assert(p==H.p);opened=opened+1 end)
R.enqueue(s,'upgrade');R.enqueue(s,'evolution');local wood=s.lumber
M.action(H.p,'buy_skill');local q=R.skill_offer(s)
assert(q and q.kind=='skill' and q.skill_free_used and s.skill_free==0 and s.lumber==wood and #q.options==3 and opened==1)
assert(R.growth_offer(s)==q and s.choice_skill.title:find('选择中',1,true),'F opens a skill session rather than consuming another reward')
local token=q.id;M.action(H.p,'buy_skill');assert(R.skill_offer(s)==q and s.lumber==wood and s.skill_free==0,'Reopening cannot spend again')
q.options={'blizzard'};M.action(H.p,'choose',token,1)
assert(s.skills.blizzard and s.skill_selection_level==2 and R.skill_price(s)==40 and not R.skill_offer(s))
M.action(H.p,'choose',token,1);assert(s.skill_selection_level==2)
M.action(H.p,'buy_skill');assert(not R.skill_offer(s) and s.lumber==wood,'Insufficient wood creates no offer')
R.transact(s,{lumber=40},'test');M.action(H.p,'buy_skill');q=R.skill_offer(s)
assert(q and not q.skill_free_used and q.skill_cost==40 and s.lumber==0 and s.skill_purchases==1)
local paid=q.id;M.action(H.p,'buy_skill');assert(s.skill_purchases==1 and s.lumber==0 and R.skill_offer(s).id==paid)
q.options={'&alchemy'};assert(R.choose(s,paid,1));assert(s.auxiliary.alchemy and s.skill_selection_level==3 and R.skill_price(s)==50)
local choices=#s.choices;R.apply(s,'技能选择+2');assert(s.skill_free==2 and #s.choices==choices,'Reward grants free charges rather than pre-rolling skill cards')
R.progress(s,'mine');assert(R.claim(s));assert(s.skill_free==3,'Mine task feeds the same free counter')
R.apply_hex(s,'透支技能点');assert(s.skill_free==13)
R.buy_skill(s);q=R.skill_offer(s);assert(q.skill_free_used and s.skill_free==12 and s.lumber==0)
q.options[1]='removed';local before=s.skill_free;assert(not R.choose(s,q.id,1));assert(R.skill_offer(s) and R.skill_offer(s).skill_free_used and s.skill_free==before,'Invalid candidate rebuild retains its paid session')
for level,price in ipairs({20,40,50,60,105,115}) do local x=R.new(2);x.skill_selection_level=level;assert(R.skill_price(x)==price) end
local x=R.new(2);x.talent='thief';x.skill_free=0;x.lumber=100;x.vars['技能选择折扣']=25;assert(R.buy_skill(x) and x.lumber==85)
x=R.new(2);x.talent='thief';x.vars['博学之书']=1;assert(R.buy_skill(x) and #R.skill_offer(x).options==4,'Book adds one candidate')
for _,id in ipairs(R.pool(R.new(2),'skill')) do assert(id:sub(1,1)~='&' and id~='critical','No auxiliary without ordinary skill; difficulty-one filters critical') end
local multishot;for i,d in ipairs(C.upgrades) do if d.name=='强化-多重数量' then multishot=i end end
R.enqueue(s,'upgrade');local uq=R.upgrade_offer(s);assert(uq.options[1]==multishot,'Ordinary upgrade guarantee remains independent')
x=R.new(2);x.talent='thief';x.support_mode=true;assert(not R.buy_skill(x) and x.skill_free==1)
local saved=C.enhancements;C.enhancements={high={name='high',owner='流星雨',quality=3,cap=1}}
for i=1,9 do C.enhancements['low'..i]={name='low'..i,owner='流星雨',quality=1,cap=1} end
local high=0
for seed=1,1000 do local sample=R.new(2,seed*7919);sample.skills.blizzard=true;sample.difficulty=2;R.enqueue(sample,'enhancement');if sample.choices[1].options[1]=='high' then high=high+1 end end
assert(high>120 and high<280,'80/0/20 chooses quality before the item, regardless of nine-to-one item counts')
C.enhancements=saved
for _,free in ipairs({true,false}) do
 local expired=R.new(2);expired.talent='thief';expired.skill_free=free and 1 or 0;expired.lumber=20;assert(R.buy_skill(expired));local offer=R.skill_offer(expired)
 for _,id in ipairs(C.skill_order) do expired.skills[id]=true end
 for _,id in ipairs(C.auxiliary_order) do expired.auxiliary[id]=1 end
 for id,d in pairs(C.enhancements) do expired.enhancement_counts[id]=d.cap end
 offer.options[1]='removed';assert(not R.choose(expired,offer.id,1))
 assert(not R.skill_offer(expired) and expired.lumber==20 and expired.skill_free==(free and 1 or 0),'An exhausted skill pool refunds the original free/wood payment')
end
s.evolutions={C.hero_order[1],C.hero_order[2]};M.interaction.refresh(s)
assert(s.hero.skills[11]==s.choice_skill,'Both evolutions preserve the skill selection button')
assert(s.hero.skills[10]==s.evolution_icons[s.evolutions[1]] and s.hero.skills[12]==s.evolution_icons[s.evolutions[2]],'Evolution icons use the second and fourth buttons in the top row')
M.finish(false,'test');before=s.skill_free;assert(not R.buy_skill(s) and s.skill_free==before)
package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua');local us=U.player.thief;local large
for _,f in ipairs(U.frames) do if f.role=='growth-choice' then large=f end end
for _,f in ipairs(U.frames) do if f.parent==U.modal and f.caption and f.caption.text=='×' then f.on_button_clicked() end end
us.choices={};us.skill_free=1;assert(R.buy_skill(us));q=R.skill_offer(us)
U.handlers['小偷-打开技能选择'](nil,U.player);U.loops[1]();assert(large.shown,'Successful synchronized skill consumption automatically opens the skill cards')
local subtitle=false;for _,f in ipairs(U.frames) do if f.parent==large and f.text and f.text:find('已消耗1次免费次数',1,true) then subtitle=true end end;assert(subtitle)
for _,f in ipairs(U.frames) do if f.parent==large and f.caption and f.caption.text=='×' then f.on_button_clicked() end end
U.loops[1]();assert(not large.shown and R.skill_offer(us)==q)
U.handlers['小偷-打开技能选择'](nil,{});U.loops[1]();assert(not large.shown,'Another player cannot open this player’s skill cards')
assert(R.buy_skill(us) and us.skill_free==0);U.handlers['小偷-打开技能选择'](nil,U.player);U.loops[1]();assert(large.shown)
assert(R.choose(us,q.id,1));R.enqueue(us,'evolution');U.loops[1]();assert(not large.shown,'Skill completion does not continue into unrelated rewards')
print('PASS: F skill consumption, sync-only click, free-first/resource costs, expression levels and discounts, one paid session, duplicate/reopen/stale guards, free reward routing, slot requirements, book candidate and independent ordinary upgrades')
