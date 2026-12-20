package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local R,C=M.rules,M.config;local s=M.states[1]
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.choices={};R.enqueue(s,'skill');local ordinary=s.choices[1];R.enqueue(s,'hex');s.hex_pending=true
local q=R.kind_offer(s,'hex');local old=q.id;s.hex_refreshes=1
assert(R.reroll(s,old) and q.id~=old,'Hex refresh finds its own offer behind unrelated rewards')
assert(not R.choose_hex(s,old,1) and not R.choose_hex(s,ordinary.id,1),'Dedicated action rejects stale and unrelated tokens')
q.options={'透支技能点','捣蛋盲盒'}
local free=s.skill_free;M.action(H.p,'choose_hex',q.id,1)
assert(s.hexes['透支技能点'] and s.skill_free==free+10 and not s.hex_pending and s.choices[1]==ordinary)
M.action(H.p,'choose_hex',q.id,1);assert(s.skill_free==free+10,'Repeated selection cannot award twice')
print('PASS: independent synchronized hex selection, refresh behind other rewards, token/duplicate guards and exact effects')

package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua');s=U.player.thief;s.choices={};game.thief.phase='waves'
local views=setmetatable({},{__index=function(_,role) for _,f in ipairs(U.frames) do if f.role==role then return f end end end})
assert(not views['hex-choice'],'Unused hex cards are not built')
local root;local rows={}
local third=C.sorted(C.hexes)[1]
R.enqueue(s,'skill');ordinary=s.choices[1];R.enqueue(s,'reward_chest');R.enqueue(s,'hex');R.enqueue(s,'evolution')
U.loops[1]();assert(views['evolution-choice'].shown and not views['hex-choice'])
local evo=R.kind_offer(s,'evolution');assert(R.choose_evolution(s,evo.id,1));q=R.kind_offer(s,'hex')
q.options={'透支技能点','捣蛋盲盒',third};s.skills.cut=true
U.loops[1]();root=assert(views['hex-choice'])
assert(root.shown and (not views['chest-choice'] or not views['chest-choice'].shown) and not views['growth-choice'].shown,'Hex auto-opens its own window before chest and ordinary rewards')
for _,f in ipairs(U.frames) do if f.parent==root and f.role=='hex-option' then rows[#rows+1]=f end end
assert(#rows==4 and root.w==1080 and root.h==560,'Independent hex window restores the original vertical-card dimensions')
local function plain(t)return t:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','')end
local function bounds()
 local previous
 for _,row in ipairs(rows) do if row.shown then
  assert(row.x>=20 and row.x+row.w<=root.w-20 and row.y==88 and row.h==412)
  if previous then assert(previous.x+previous.w+10<=row.x,'Vertical cards have the original horizontal gaps') end;previous=row
  assert(row.name.y+row.name.h+6<=row.confirm.y,'Title and confirmation button never overlap')
  assert(row.body.font_size==11 and row.body.x==14 and row.body.x+row.body.w==row.w-14,'Original font size and vertical style are retained, with slightly wider details')
  assert(row.cells>math.floor((row.w-36)/11),'Hex details wrap later than the original conservative width')
  assert(row.body.y+row.body.h<=row.previous.y,'Description remains above paging controls')
  assert(row.icon.y==18 and row.name.y==90 and row.kind.y==150 and row.confirm.y==374)
  assert(row.edges and #row.edges==4,'Original gold frame and centered icon/name/category remain')
 end end
end
bounds()
local card=rows[1]
assert(card.content:find('10',1,true))
local Text=require '界面.成长选择'
local sample='但不再获得木材，会将[木材]1:10转换成[杀敌]'
local original_lines=Text.wrap(sample,math.floor((card.w-36)/11))
local current_lines=Text.wrap(sample,card.cells)
assert(utf8.len(current_lines[1])>utf8.len(original_lines[1]),'More description characters fit before the automatic line break')
assert(card.icon.normal_image==[[ReplaceableTextures\CommandButtons\BTNTomeOfRetraining.blp]],'Missing reference artwork uses a valid native icon')
local count=#U.messages;card.confirm.on_button_clicked();card.confirm.on_button_clicked()
assert(#U.messages==count+1 and U.messages[#U.messages].params[1]=='choose_hex','Dedicated UI sends its own action once')
local message=U.messages[#U.messages].params;assert(R.choose_hex(s,message[2],message[3]));U.loops[1]()
assert(not root.shown and views['chest-choice'].shown and s.choices[1]==ordinary,'Closing hex reveals the next independent reward')
s.choices={};R.enqueue(s,'hex');q=R.kind_offer(s,'hex');q.options={'捣蛋盲盒','透支技能点',third}
U.loops[1]()
local refresh
for _,f in ipairs(U.frames) do if f.parent==root and f.caption and f.caption.text:find('刷新候选',1,true) then refresh=f end end
assert(refresh);s.hex_refreshes=1;U.loops[1]();count=#U.messages
refresh.on_button_clicked();refresh.on_button_clicked();assert(#U.messages==count+1 and U.messages[#U.messages].params[1]=='reroll')
old=q.id;assert(R.reroll(s,old));U.loops[1]();assert(not R.choose_hex(s,old,1))
count=#U.messages;refresh.on_button_clicked();assert(#U.messages==count,'No refresh is sent with zero charges')
-- Every configured description is losslessly paged; no punctuation or numbers disappear.
local all=C.sorted(C.hexes)
for first=1,#all,4 do
 q.options={};for i=first,math.min(first+3,#all) do q.options[#q.options+1]=all[i] end
 q.id=q.id+1000;U.loops[1]();bounds()
 for _,row in ipairs(rows) do if row.shown then
  local joined={};for _,page in ipairs(row.pages) do joined[#joined+1]=page:gsub('|n','') end
  assert(table.concat(joined)==row.content:gsub('\n',''),'All hex descriptions survive wrapping and paging')
  local page=row.page;row.next.on_button_clicked();assert(row.page==math.min(page+1,#row.pages))
 end end
end
for n=1,4 do
 q.options={};for i=1,n do q.options[i]=all[i] end;q.id=q.id+1;U.loops[1]();bounds()
 assert(math.abs(rows[1].x-(root.w-rows[n].x-rows[n].w))<1,'All candidate counts remain centered')
end
-- Save the real frame geometry for a preview of the screenshot's examples.
q.options={'透支技能点','捣蛋盲盒',third};q.id=q.id+1;U.loops[1]();assert(rows[1].shown and rows[2].shown and rows[3].shown)
if arg[1] then
 local function quote(v)return '"'..tostring(v):gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','')..'"'end
 local parts={'{"w":1080,"h":560,"rows":['}
 for i,row in ipairs(rows) do if row.shown then
  if i>1 then parts[#parts+1]=','end
  parts[#parts+1]='{"x":'..row.x..',"y":'..row.y..',"w":'..row.w..',"h":'..row.h..',"name":'..quote(plain(row.name.text))..',"lines":['
  local n=0;for line in row.pages[1]:gmatch('[^|]+') do if line:sub(1,1)=='n' and n>0 then line=line:sub(2) end;if n>0 then parts[#parts+1]=','end;n=n+1;parts[#parts+1]=quote(line) end
  parts[#parts+1]=']}'
 end end
 parts[#parts+1]=']}'
 local f=assert(io.open(arg[1],'wb'));f:write(table.concat(parts));f:close()
end
local n=#U.frames;for _=1,50 do U.loops[1]() end;assert(#U.frames==n,'Refreshing the new window does not allocate controls')
s.status='defeat';s.result='测试';U.loops[1]();assert(not root.shown,'Settlement hides the independent window')
count=#U.messages;rows[1].confirm.on_button_clicked();assert(#U.messages==count,'A hidden finished window cannot submit')
print('PASS: original vertical gold cards, later hex-only description wrapping, 1–4 centered candidates, complete pagination, independent actions/priority and settlement cleanup')
