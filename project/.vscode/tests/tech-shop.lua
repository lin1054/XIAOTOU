package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local R,C,I=M.rules,M.config,M.interaction;local s=M.states[1]
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
local V=require 'game.map.thief.technology'
assert(#C.tech_order==26 and C.tech.KA03 and #s.tech_products==7,'Initial building only shows the seven unlocked research branches')
local function entry(id)for uuid,p in pairs(s.products)do if p.store==s.tech_shop and p.id==id then return p,uuid end end end
local multi=assert(entry('multishot'));assert(multi.skill.title:find('1000金币',1,true) and multi.skill.tip:find('多重数量+1',1,true),'Native product reads actual XLS price and next effect')
local top_slots={9,10,11,12,5,6,7,8}
for i,uuid in ipairs(s.tech_products) do
 assert(s.tech_shop.skills[top_slots[i]]==s.products[uuid].skill,'Research buttons fill the top two rows from left to right')
end
for slot=1,4 do assert(not s.tech_shop.skills[slot],'The bottom research row stays empty') end
local seen={}
for _,uuid in ipairs(s.tech_products) do
 local p=s.products[uuid]
 if p.action=='research' then
  local id=R.tech_aliases[p.id] or p.id;local status=R.tech_status(s,id)
  assert(not status.locked and not status.complete and id~='KA03' and id~='KA13' and id~='KA33' and id~='KA23');seen[id]=true
  assert(p.skill.art and p.skill.art~='','Every visible technology has a configured icon')
 end
end
assert(seen.KA04 and seen.KA08 and not seen.KA14 and not seen.KA18 and not seen.KA10)
assert(not entry('worker') and not entry('cargo'),'Worker and carrying upgrades are absent from building products')
assert(not entry('KA33') and not entry('KA23'),'Extra kills and worker speed are absent from the technology building')
assert(not entry('tech_previous') and not entry('tech_next') and not entry('tech_catalog'),'Technology building has no paging or catalog buttons')
for _,uuid in ipairs(s.tech_products) do assert(s.products[uuid].action=='research') end
local investment=R.tech_status(s,'investment');assert(investment.locked and not R.research(s,'investment'))
local info=I.tech_info(s,'book');assert(info.status.locked and info.tip:find('研究15次任意科技',1,true))
assert(not R.research(s,'book') and not s.tech.KA10,'Free book cannot bypass the documented research-count requirement')
-- Even simultaneous talent/count unlocks fit in one building view without navigation.
s.investment_unlocked=true;s.tech={KA04=4,KA05=4,KA06=4,KA07=3};M.refresh(s)
assert(#s.tech_products==9 and entry('book') and s.investment_product,'Every unlocked branch is reachable directly')
local rectangles={}
for _,uuid in ipairs(s.tech_products) do
 local p=s.products[uuid];local pos=assert(p.skill.thief_command_position)
 assert(pos[1]>=1400 and pos[1]+64<=1731 and (pos[2]==810 or pos[2]==900),'Nine technologies remain inside the top two rows')
 for _,rect in ipairs(rectangles) do assert(pos[2]~=rect[2] or pos[1]+64<=rect[1] or rect[1]+64<=pos[1],'Compact icons and click areas cannot overlap') end
 rectangles[#rectangles+1]=pos
end
local old_products={};for _,uuid in ipairs(s.tech_products) do old_products[#old_products+1]=uuid end
s.investment_unlocked=false;s.tech={};M.refresh(s);assert(#s.tech_products==7 and not s.investment_product)
for i,uuid in ipairs(s.tech_products) do assert(s.tech_shop.skills[top_slots[i]]==s.products[uuid].skill and not s.products[uuid].skill.thief_command_position,'Fewer technologies restore the normal four-column layout') end
for _,uuid in ipairs(old_products) do assert(not s.products[uuid],'Changed branches retire every old product token') end
-- Real synchronized actions replace each finished branch and retire old credentials.
s.gold=1e12;s.diamonds=1e12;s.kills=1e12
local _,stale=entry('KA04')
M.action(H.p,'research','KA14');assert(not s.tech.KA14)
M.action(H.p,'research','KA18');assert(not s.tech.KA18,'Critical damage follows the XLS critical-chance path')
M.action(H.p,'research','KA04');local _,current=entry('KA04');assert(current==stale,'An unfinished level retains its product token')
for i=2,C.tech.KA04.cap do M.action(H.p,'research','KA04') end
assert(not entry('KA04') and entry('KA14') and not entry('KA24'))
assert(not s.products[stale]);local gold=s.gold;M.action(H.p,'shop_buy',stale);assert(s.gold==gold,'Retired research token cannot buy the newly revealed technology')
for _,chain in ipairs({{'KA14','KA24','KA34'},{'KA05','KA15','KA25','KA35'},{'KA06','KA16','KA26','KA36'},{'KA07','KA17','KA27','KA37'},{'KA08','KA18'}}) do
 for _,id in ipairs(chain) do
  local visible={};for _,v in ipairs(V.order(s)) do visible[v]=true end;assert(visible[id],'Current research stage is visible: '..id)
  for _=1,C.tech[id].cap do M.action(H.p,'research',id) end
  visible={};for _,v in ipairs(V.order(s)) do visible[v]=true end;assert(not visible[id],'Completed stage disappears: '..id)
 end
end
s.investment_unlocked=true;M.refresh(s)
local reached={};for _,id in ipairs(V.order(s)) do reached[id]=true end
assert(reached.KA01 and reached.KA10 and not reached.KA20,'Talent and research-count unlocks become visible')
M.action(H.p,'research','KA10');reached={};for _,id in ipairs(V.order(s)) do reached[id]=true end
assert(reached.KA20 and not reached.KA10)
local other=R.new(2);local other_visible={};for _,id in ipairs(V.order(other)) do other_visible[id]=true end
assert(other_visible.KA04 and not other_visible.KA14 and not other_visible.KA01 and not other_visible.KA10,'Research visibility is independent for each player')
-- Moving the UI entry preserves worker creation and charging semantics.
local kills,workers=s.kills,s.workers
H.set_worker_fail(true);M.action(H.p,'research','KA03');H.set_worker_fail(false)
assert(s.kills==kills and s.workers==workers and not s.tech.KA03,'Failed worker creation never charges')
M.action(H.p,'research','KA03')
assert(s.kills==kills-100 and s.workers==workers+1 and #s.workers_list==s.workers)
assert(s.workers_list[#s.workers_list].worker:has_restriction('无敌'))
local cargo=s.cargo;gold=s.gold;M.action(H.p,'research','KA13')
assert(s.gold==gold-40000 and s.cargo==cargo+1,'Carrying upgrade retains the configured gold cost and applies to workers')
for _,w in ipairs(s.workers_list) do assert(w.load_amount==s.cargo) end
local bonus=s.stats.kill_bonus;kills=s.kills;M.action(H.p,'research','KA33')
assert(s.kills==kills-500 and s.stats.kill_bonus==bonus+1,'Extra kills retains its configured price and reward')
local speed=s.worker_speed_bonus or 0;gold=s.gold;M.action(H.p,'research','KA23')
assert(s.gold==gold-10000 and s.worker_speed_bonus==speed+15,'Worker speed retains its configured price and effect')
for _,w in ipairs(s.workers_list) do assert(w.worker:get('移动速度')==(160+200)*(1+s.worker_speed_bonus/100)) end
local x=R.new(2);x.talent='thief';x.gold=1e12;x.diamonds=1e12;x.kills=1e12
x.vars['科技【铁剑术】效果']=50;x.vars['科技加成']=50
assert(R.research(x,'KA04') and x.stats.attack==60 and x.stats.attack_max==80,'Technology formula uses current technology bonuses')
local after=I.tech_info(x,'KA04');assert(after.tip:find('攻击力+60',1,true) and after.tip:find('最大攻击力+80',1,true) and not after.tip:find('「',1,true))
assert(not R.research(x,'KA14'),'Tier prerequisite blocks advanced research')
for i=2,5 do assert(R.research(x,'KA04')) end
for _,id in ipairs({'KA05','KA06'}) do for i=1,5 do assert(R.research(x,id)) end end
assert(R.tech_count(x)==15)
x.vars['科技【属性之书】奖励']=50
assert(R.research(x,'book') and x.stats.strength==250 and x.stats.agility==250 and x.stats.intelligence==250)
assert(not R.research(x,'KA20'),'Full attributes require 40 completed researches')
for _,id in ipairs({'KA07','KA08','KA09','KA14'}) do for i=1,C.tech[id].cap do assert(R.research(x,id)) end end
for i=1,3 do assert(R.research(x,'KA15')) end
assert(R.tech_count(x)==39 and not R.research(x,'KA20'))
assert(R.research(x,'KA15') and R.tech_count(x)==40 and R.research(x,'KA20'))
assert(x.stats.strength==2300 and x.stats.agility==2300 and x.stats.intelligence==2300,'Full-attribute reward is applied once with the configured book bonus')
local before=x.stats.strength;assert(not R.research(x,'KA20') and x.stats.strength==before,'Capped free reward never repeats')
local poor=R.new(3);poor.gold=0;local status=R.tech_status(poor,'KA04');assert(status.missing.gold==700 and not R.research(poor,'KA04') and poor.gold==0)
assert(I.tech_info(poor,'KA04').tip:find('还缺：700金币',1,true))
local completed=I.tech_info(x,'KA04');assert(completed.status.complete and not completed.tip:find('下一级消耗',1,true))
print('PASS: progressive building branches, all combat tiers, critical path, talent/count unlocks, stale credentials, worker failure atomicity, carrying effects and exact prices')
M.finish(false,'科技商店结算回归');M.refresh(s)
assert(#V.order(s)==0 and #s.tech_products==0,'Settlement clears research products instead of showing every inactive stage')

package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua')
U.handlers['小偷-打开科技列表'](nil,U.player);U.loops[1]()
assert(U.modal.shown and U.modal.pages==2,'Research catalog only shows current unlocked branches')
for _,d in ipairs(U.modal.entries) do assert(d.tooltip and not d.tooltip:find('「',1,true));local _,lines=d.text:gsub('\n','');assert(lines==3,'Catalog summary fits each row') end
U.modal.buttons[1]:on_button_clicked()
assert(U.messages[#U.messages].params[1]=='research','Catalog and building both use synchronized research')
local function visible_catalog()
 local ids={}
 for page=1,U.modal.pages do
  for _,d in ipairs(U.modal.entries) do ids[d.a]=true;assert(d.a~='KA03' and d.a~='KA13' and d.a~='KA33' and d.a~='KA23' and not R.tech_status(U.player.thief,d.a).locked) end
  if page<U.modal.pages then for _,f in ipairs(U.frames) do if f.parent==U.modal and f.caption and f.caption.text=='下一页' then f.on_button_clicked() end end;U.loops[1]() end
 end
 return ids
end
local ids=visible_catalog();assert(ids.KA04 and ids.KA08 and not ids.KA14 and not ids.KA18)
U.player.thief.tech.KA04=C.tech.KA04.cap;U.loops[1]()
U.handlers['小偷-打开科技列表'](nil,U.player);U.loops[1]();ids=visible_catalog()
assert(ids.KA14 and not ids.KA04 and not ids.KA24,'Open research UI follows the same branch replacement as the building')
U.find('杀敌商店').on_button_clicked();U.loops[1]()
assert(#V.kill_order==4)
for i,id in ipairs(V.kill_order) do assert(U.modal.entries[i].a==id,'All four upgrades are fixed kill-shop entries') end
for i,id in ipairs(V.kill_order) do U.modal.buttons[i]:on_button_clicked();local params=U.messages[#U.messages].params;assert(params[1]=='research' and params[2]==id) end
local us=U.player.thief;us.kills=10000;assert(R.refresh_kill(us));U.loops[1]()
assert(#U.modal.entries==6 and U.modal.pages==2)
assert(U.modal.entries[5].action=='kill_buy' and U.modal.entries[6].action=='kill_buy')
for _,f in ipairs(U.frames) do if f.parent==U.modal and f.caption and f.caption.text=='下一页' then f.on_button_clicked() end end;U.loops[1]()
assert(U.modal.entries[1].action=='kill_buy' and not U.modal.entries[2],'Paid/free refresh share the footer button')
U.modal.refresh:on_button_clicked();assert(U.messages[#U.messages].params[1]=='kill_refresh_auto')
U.find('杀敌商店').on_button_clicked();U.loops[1]()
us.tech.KA03=C.tech.KA03.cap;U.loops[1]();assert(U.modal.entries[1].text:find('已满级',1,true))
print('PASS: no technology navigation products, all unlocked branches visible, four fixed kill-shop upgrades, synchronized prices/effects, random stock and refresh coexist')
