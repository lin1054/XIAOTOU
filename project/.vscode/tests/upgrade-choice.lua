package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local s=M.states[1];local R=M.rules;local C=M.config
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.choices={};R.enqueue(s,'skill');R.enqueue(s,'upgrade')
local growth=R.growth_offer(s);local upgrade,position=R.upgrade_offer(s);assert(position==2 and growth==s.choices[1])
local id=upgrade.options[1];assert(C.upgrades[id].name=='强化-多重数量','Preserve first-upgrade guarantee')
local bonus=s.stats.multishot_bonus;local token=upgrade.id
M.action(H.p,'choose_upgrade',token,1)
assert(s.stats.multishot_bonus==bonus+1 and #s.choices==1 and s.choices[1]==growth,'Upgrade may settle independently behind a skill choice')
M.action(H.p,'choose_upgrade',token,1);assert(s.stats.multishot_bonus==bonus+1 and #s.choices==1,'Duplicate token cannot pay twice')
s.choices={};R.enqueue(s,'upgrade');R.enqueue(s,'skill')
upgrade=R.upgrade_offer(s);growth=R.growth_offer(s)
M.action(H.p,'choose',growth.id,1)
assert(#s.choices==1 and s.choices[1]==upgrade,'Growth choice may settle behind an independent upgrade')
s.choices={};R.enqueue(s,'upgrade');R.enqueue(s,'evolution')
upgrade=R.upgrade_offer(s);growth=R.growth_offer(s);local old=growth.id
assert(R.reroll(s,old) and growth.id~=old and R.upgrade_offer(s)==upgrade,'Independent upgrade must not block evolution reroll')
assert(not R.choose_upgrade(s,growth.id,1),'Upgrade action cannot consume a different reward kind')
upgrade.options[1]=0;assert(not R.choose_upgrade(s,upgrade.id,1))
assert(R.growth_offer(s)==growth and R.upgrade_offer(s)~=upgrade and #s.choices==2,'Invalid candidate only refreshes its own offer')
local V=require '界面.强化选择'
local strength;for i,d in ipairs(C.upgrades) do if d.name=='强化-力量' then strength=i end end
local q={kind='upgrade',options={strength}};local d=C.upgrades[strength]
s.reward_counts[d.name]=1
assert(V.description(s,q,1)=='力量+120','Display next selection level rather than a constant Lv1 value')
s.blind_box=1;assert(V.description(s,q,1)=='力量+480','Display the existing blind-box reward multiplier')
package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua');local state=U.player.thief
local compact,large,rows
for _,f in ipairs(U.frames) do if f.role=='upgrade-choice' then compact=f elseif f.role=='growth-choice' then large=f end end
assert(compact and large)
local function close_modal()
 for _,f in ipairs(U.frames) do if f.parent==U.modal and f.caption and f.caption.text=='×' then f.on_button_clicked();return end end
 error('Modal close button missing')
end
local function update()U.loops[1]()end
close_modal();state.choices={};R.enqueue(state,'skill');R.enqueue(state,'upgrade');update()
assert(compact.shown and not large.shown,'Upgrade appears automatically without opening Q, even with an older skill offer')
local counter;for _,f in ipairs(U.frames) do if f.role=='upgrade-count' then counter=f end end
assert(counter and not counter.shown,'A single upgrade needs no count label')
R.enqueue(state,'upgrade');update()
assert(counter.shown and counter.text=='2' and counter.parent==compact,'Multiple upgrades share one panel and show a separate total count')
assert(R.choose_upgrade(state,R.upgrade_offer(state).id,1));update();assert(not counter.shown,'The count disappears when only one upgrade remains')
rows={};for _,f in ipairs(U.frames) do if f.parent==compact and f.on_button_clicked and f.shown then rows[#rows+1]=f end end
table.sort(rows,function(a,b)return a.y<b.y end)
assert(#rows==3 and compact.w==352 and compact.x+compact.w/2==960 and compact.y+compact.h==820)
for i,row in ipairs(rows) do
 assert(row.x>=0 and row.x+row.w<=compact.w and row.y+row.h<=compact.h)
 if i>1 then assert(rows[i-1].y+rows[i-1].h<row.y) end
 assert(not row.caption.text:find('「',1,true) and not row.caption.text:find('lv2',1,true),'Display evaluated XLS rewards')
end
local before=#U.messages;token=R.upgrade_offer(state).id;local pending=#state.choices
rows[1].on_button_clicked();rows[1].on_button_clicked()
assert(#U.messages==before+1 and U.messages[#U.messages].params[1]=='choose_upgrade' and U.messages[#U.messages].params[2]==token)
assert(#state.choices==pending,'Local click must not mutate synchronized rewards')
state.choices={};R.enqueue(state,'upgrade');before=#U.messages
rows[1].on_button_clicked();assert(#U.messages==before,'Old rendered token cannot select the next offer')
update();rows[1].on_button_clicked();assert(#U.messages==before+1)
assert(R.choose_upgrade(state,R.upgrade_offer(state).id,1));update();assert(not compact.shown,'Last reward hides the compact list')
R.enqueue(state,'upgrade');R.enqueue(state,'skill');update();assert(compact.shown)
U.handlers['小偷-打开成长选择'](nil,U.player);update();assert(large.shown and not compact.shown,'Manual Q panel must not overlap the compact list')
for _,f in ipairs(U.frames) do if f.parent==large and f.caption and f.caption.text=='×' then f.on_button_clicked() end end
update();assert(compact.shown)
U.find('科技研究').on_button_clicked();update();assert(not compact.shown)
close_modal();update();assert(compact.shown,'Closing a catalog restores pending upgrades')
local count=#U.frames;for _=1,50 do update()end;assert(#U.frames==count,'Upgrade refresh cannot allocate extra controls')
R.enqueue(state,'reward_chest');update()
local chest_panel;for _,f in ipairs(U.frames) do if f.role=='chest-choice' then chest_panel=f end end
assert(chest_panel.shown and not large.shown and not compact.shown,'Wave reward chest opens its own window automatically')
local reward=R.growth_offer(state);assert(reward.kind=='reward_chest' and R.choose(state,reward.id,1))
update();assert(compact.shown and not large.shown,'Settling chest restores the independent upgrade panel')
R.finish(state,false,'测试结束');update();assert(not compact.shown)
print('PASS: independent upgrade settlement and growth/reroll ordering, stale/duplicate tokens, exact next-level and bonus-multiplied XLS descriptions, automatic compact list, catalog/Q priority, lifecycle and stable controls')
