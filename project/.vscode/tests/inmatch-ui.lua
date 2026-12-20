package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local frames,loops,messages,keys={},{},{},{}
local methods={show=function(s)s.shown=true end,hide=function(s)s.shown=false end,set_text=function(s,v)s.text=v end,
 set_font_size=function(s,size,path)s.font_size=size;s.font_path=path end,
 set_normal_image=function(s,v)s.normal_image=v end,set_position=function(s,x,y)s.x,s.y=x,y end,
 set_control_size=function(s,w,h)s.w,s.h=w,h end}
local function builder(_,data)
 local f=setmetatable(data,{__index=methods});f.shown=data.is_show~=false
 for k,v in pairs(data) do if k~='parent' and type(v)=='table' and v.type then v.parent=f;f[k]=builder(nil,v) end end;frames[#frames+1]=f;return f
end
function methods:set_relative_size(scale)
 local ratio=scale/(self.relative_size or 1);self.relative_size=scale
 self:set_control_size(self.w*ratio,self.h*ratio)
 for _,child in ipairs(frames) do if child.parent==self then
  child:set_relative_size(scale);child:set_position(child.x*ratio,child.y*ratio)
 end end
end
class={panel={builder=builder},text={builder=builder},button={builder=builder}}
package.preload['ui.client.util']=function()return {send_message=function(info)messages[#messages+1]=info end}end
local callbacks={};local server={player={}};function server.register_event(name,event)callbacks[name]=event end
package.preload['ui.server.util']=function()return server end
japi={GetChatState=function()return false end,IsWindowActive=function()return true end};KEY={Q=81,F2=113,F3=114,F4=115,F5=116,F7=118,F8=119,S=83}
ui={register_event=function(e)keys=e end,loop=function(_,fn)loops[#loops+1]=fn end}
local top=builder(nil,{type='panel',x=590,y=0,w=740,h=65,
 ['金币面板']={type='panel',['数量文本']={type='text',text='legacy gold'}},
 ['木头面板']={type='panel',['数量文本']={type='text',text='legacy lumber'}},
 ['关卡信息']={type='panel',['波数文本']={type='text',text=''},['倒计时文本']={type='text',text=''}}})
UI={['游戏界面']={['上控制台']=top}}
local R=require('game.map.thief.rules');local s=R.new(1);s.enemies={}
local created_hero={is_alive=function()return true end,get=function()return 1000 end}
local handlers={};game={player={self={thief=s}},ui_base_parent={l10={}},wait=function(_,fn)fn()end,instance={}}
game.thief={states={s},phase='mode'};s.player=game.player.self
function game.instance:event_path()return function(name)return function(fn)handlers[name]=fn end end end
dofile('map/script/界面/小偷初版.lua')
local function find(caption)for _,f in ipairs(frames) do if f.caption and f.caption.text==caption then return f end end;error('Missing '..caption)end
local choice,mode,modal,hud;for _,f in ipairs(frames) do
 assert(f.role~='evolution-choice' and f.role~='chest-choice' and f.role~='hex-choice','Unused reward panels must not allocate at startup')
 if f.role=='growth-choice' then choice=f elseif f.role=='difficulty-selection' then mode=f.parent elseif f.x==438 and f.y==155 then modal=f end
 if f.role=='inmatch-hud' then hud=f end
end
assert(choice and mode and modal and hud and not choice.shown and mode.shown and not hud.shown and not s.hero,'Difficulty opens before talent or hero exists')
local difficulty12;for _,f in ipairs(frames)do if f.role=='difficulty-route-node' and f.difficulty==12 then difficulty12=f end end
local mode_messages=#messages;assert(difficulty12);difficulty12.on_button_clicked();assert(#messages==mode_messages,'Difficulty buttons only preview')
local confirm;for _,f in ipairs(frames)do if f.caption and f.caption.text=='确认难度 12 · 选择天赋' then confirm=f end end
assert(confirm);confirm.on_button_clicked();assert(messages[#messages].params[1]=='mode' and messages[#messages].params[2]==12)
game.thief.phase='talent';loops[1]();assert(not mode.shown and not hud.shown and not s.hero,'Talent phase keeps hero/HUD absent')
s.opening_talent.options={'thief','bag'};assert(R.choose_talent(s,s.opening_talent.token,1))
loops[1]();assert(not hud.shown and not s.hero,'Early talent choice waits without a hero')
s.hero=created_hero;assert(R.buy_skill(s));game.thief.phase='preparation';loops[1]();assert(not mode.shown and hud.shown)
handlers['小偷-打开成长选择'](nil,game.player.self);loops[1]();assert(choice.shown)
local before=s.gold;local token=s.choices[1].id;local first
for _,f in ipairs(frames) do if f.parent==choice and f.icon then first=first or f end end
assert(first);first.on_button_clicked();assert(messages[#messages].params[1]=='choose' and messages[#messages].params[2]==token and s.gold==before)
local sent=#messages;first.on_button_clicked();assert(#messages==sent,'Repeated clicks must not submit twice')
local offer=s.choices[1];offer.id=offer.id+100
first.on_button_clicked();assert(#messages==sent,'An old rendered token must not select a new offer')
loops[1]()
-- Reproduce the three long skill descriptions from the screenshot.
offer.options={'light','blizzard','nature'};loops[1]()
local cards={};for _,f in ipairs(frames)do if f.parent==choice and f.icon and f.shown then cards[#cards+1]=f end end
assert(#cards==3)
table.sort(cards,function(a,b)return a.x<b.x end)
assert(math.abs(cards[1].x-(choice.w-cards[3].x-cards[3].w))<1,'Three candidates must be centered')
for i,card in ipairs(cards)do
 assert(card.x>=20 and card.x+card.w<=choice.w-20)
 if i>1 then assert(cards[i-1].x+cards[i-1].w<card.x,'Cards cannot overlap')end
 for _,part in ipairs({card.icon,card.name,card.kind,card.body,card.previous,card.next,card.confirm,card.page_label})do
  assert(part.w>0 and part.h>0 and part.x>=0 and part.x+part.w<=card.w and part.y+part.h<=card.h,'Explicit bounded card content')
 end
 assert(card.icon.normal_image:find('.blp',1,true))
 assert(not card.content:find('〔',1,true) and not card.content:find('↓',1,true),'Display evaluated values instead of formula markers')
 local all=table.concat(card.pages,''):gsub('|n','')
 assert(all==card.content:gsub('\n',''),'Paging must preserve the entire description')
 for _,p in ipairs(card.pages)do local _,breaks=p:gsub('|n','');assert(breaks<=5,'At most six lines per description page')end
end
local long=cards[3];local saved=long.page
local hover=cards[1];local bx,by,bw,bh=hover.x,hover.y,hover.w,hover.h
local frame_count,message_count=#frames,#messages
hover.on_button_mouse_enter()
assert(not hover.glow and math.abs(hover.w-bw*1.04)<.001 and math.abs(hover.h-bh*1.04)<.001,'Hover enlarges the card without a glow overlay')
assert(math.abs(hover.x+hover.w/2-bx-bw/2)<.001 and math.abs(hover.y+hover.h/2-by-bh/2)<.001,'Hover keeps the card center fixed')
for _=1,20 do loops[1]() end
assert(math.abs(hover.w-bw*1.04)<.001 and #frames==frame_count and #messages==message_count,'Refresh preserves hover size without accumulation, allocations or sync messages')
hover.on_button_mouse_leave()
assert(math.abs(hover.w-bw)<.001 and math.abs(hover.x-bx)<.001 and math.abs(hover.y-by)<.001,'Mouse leave restores the base layout')
hover.on_button_mouse_enter();offer.id=offer.id+1;loops[1]()
assert(not hover.hovered and math.abs(hover.w-bw)<.001,'A new offer resets the old hover state')
if #long.pages>1 then long.next.on_button_clicked();assert(long.page==saved+1 and #messages==sent,'Description paging must not select a reward')end
if arg[1] then
 local function quote(v)return '"'..tostring(v):gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','')..'"' end
 local out={'{"w":1080,"h":560,"cards":['}
 for i,card in ipairs(cards)do
  if i>1 then out[#out+1]=','end
  out[#out+1]='{"x":'..card.x..',"y":'..card.y..',"w":'..card.w..',"h":'..card.h..',"name":'..quote(card.name.text)..',"kind":'..quote(card.kind.text)..',"body":'..quote(card.pages[1])..',"pages":'..#card.pages..'}'
 end
 out[#out+1]=']}'
 local file=assert(io.open(arg[1],'wb'));file:write(table.concat(out));file:close()
end
-- Four-card offers also fit the panel; update does not allocate controls.
local C=require 'game.map.thief.config'
local function plain(text)return text:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('|n','') end
offer.options={'@流星雨_强化效果3','@流星雨_强化效果1','@荆棘光环_强化效果1'};offer.qualities={3,2,1};loops[1]()
local expected={{3,64,64,255},{2,230,80,180},{1,255,255,255}}
for i,entry in ipairs(expected) do
 local card=cards[i]
 local border='UI\\thief\\quality-'..entry[1]..'.tga'
 assert(card.quality==entry[1] and card.normal_image==[[core\黑.blp]],'Every quality keeps the black card background')
 for _,edge in ipairs(card.edges) do assert(edge.normal_image==border,'All four outer edges use the candidate quality color') end
 assert(card.rule.normal_image==[[ReplaceableTextures\TeamColor\TeamColor04.blp]],'Quality changes only the outer frame')
 local file=assert(io.open('resource/'..border:gsub('\\','/'),'rb'));local asset=file:read('a');file:close()
 assert(#asset==274 and asset:byte(17)==32 and asset:byte(19)==entry[2] and asset:byte(20)==entry[3] and asset:byte(21)==entry[4] and asset:byte(22)==255,'Bright red, purple and white border textures have the expected colors')
end
assert(not cards[3].body.text:find('|cff252932',1,true) and cards[3].kind.text=='专属强化' and cards[3].name.text:find('|cff40ffd0',1,true),'White-bordered cards retain the original text colors and show only the category without quality text')
assert(plain(cards[1].name.text):find('（强化）流星雨',1,true) and cards[1].icon.normal_image==C.skills.blizzard.art)
assert(cards[1].content=='施法间隔−2秒','Enhancement cards show a concise effect without internal names')
assert(cards[2].content:find('释放波次：3 → 4',1,true) and cards[2].content:find('单次伤害：8000 → 1.6万',1,true),'Mixed skill offers explain level-up effects')
assert(cards[2].body.font_size==9 and cards[1].body.font_size==11,'Level improvements use a smaller font than regular effects')
assert(cards[2].body.text:find('|cff40ffd0[提升效果]|r',1,true) and cards[2].body.text:find('|cff76ef528000|r',1,true),'Improvement headers are cyan and values are green')
assert(cards[1].body.text:find('|cff76ef522|r',1,true) and cards[1].name.text:find('|cff40ffd0（强化）',1,true),'Regular effects and enhancement labels use the same highlight colors')
local display=require '界面.成长选择'
local rich=display.highlight('伤害+30%，10.27万 → 11.54万，[提升效果]【致命收割】')
assert(rich:find('|cff76ef52+30%|r',1,true) and rich:find('|cff76ef5210.27万|r',1,true) and rich:find('|cff40ffd0【致命收割】|r',1,true),'Signs, percentages, units and bracketed labels retain their colors')
for _,card in ipairs(cards) do
 assert(plain(card.body.text)==card.pages[card.page]:gsub('|n',''),'Highlighting preserves each page without consuming text width')
end
assert(not cards[3].content:find('强化效果1',1,true) and plain(cards[3].name.text):find('（强化）荆棘光环',1,true))
offer.kind='enhancement';offer.qualities=nil;offer.options={'流星雨_强化效果1'};loops[1]()
assert(plain(cards[1].name.text):find('（强化）流星雨',1,true) and cards[1].content:find('[提升效果]',1,true),'Dedicated enhancement offers use the same presentation')
assert(cards[1].quality==C.enhancements['流星雨_强化效果1'].quality,'Without overrides the border reads the actual configured quality')
offer.kind='evolution';offer.options={C.hero_order[1]};loops[1]()
local evolution;for _,f in ipairs(frames) do if f.role=='evolution-choice' then evolution=f end end
assert(evolution and evolution.shown and not choice.shown,'Evolution opens its own automatic hero window')
for _,f in ipairs(frames) do if f.parent==evolution and f.icon and f.shown then assert(f.normal_image==[[core\黑.blp]] and f.edges[1].normal_image==[[ReplaceableTextures\TeamColor\TeamColor04.blp]],'Independent hero cards use their own gold frame') end end
offer.options={'AB01','AB06','AB18','AB19','AB20'};loops[1]()
local hero_cards={};for _,f in ipairs(frames)do if f.parent==evolution and f.icon and f.shown then hero_cards[#hero_cards+1]=f end end
assert(#hero_cards==5,'All five evolution candidates are visible')
table.sort(hero_cards,function(a,b)return a.x<b.x end)
for i,card in ipairs(hero_cards)do
 assert(card.x>=20 and card.x+card.w<=evolution.w-20,'Five-card layout stays inside the window')
 if i>1 then assert(hero_cards[i-1].x+hero_cards[i-1].w<card.x,'Five evolution cards cannot overlap')end
 assert(not card.content:find('〔',1,true)and not card.content:find('主线阶段',1,true),'New hero cards resolve all numeric formulas')
end
offer.kind='skill'
offer.options={'light','blizzard','nature','blizzard'};loops[1]()
assert(cards[2].body.font_size==11,'Switching back to a regular skill restores its normal font size')
local last;for _,f in ipairs(frames)do if f.parent==choice and f.icon and f.shown then assert(f.x+f.w<=choice.w-20);last=f end end
assert(last)
cards[1].on_button_mouse_enter()
for _,f in ipairs(frames) do if f.parent==choice and f.caption and f.caption.text=='×' then f.on_button_clicked() end end
loops[1]();assert(not choice.shown and #s.choices==1)
assert(not cards[1].hovered and cards[1].hover_scale==1,'Closing the choice resets scaled cards')
find('科技研究').on_button_clicked();loops[1]();assert(modal.shown and modal.pages==2)
local buy=modal.buttons[1];buy.on_button_clicked();assert(messages[#messages].params[1]=='research' and s.gold==before)
for _,name in ipairs({'神器商店','杀敌商店','资源挑战','当前构筑','装备管理','资源流水'}) do find(name).on_button_clicked();loops[1]();assert(modal.shown) end
local n=#frames;for _=1,50 do loops[1]() end;assert(#frames==n,'UI refresh cannot allocate more frames')
keys.on_key_down(KEY.F4);local count=#messages;keys.on_key_down(KEY.F4);assert(#messages==count);keys.on_key_up(KEY.F4)
keys.on_key_down(KEY.F2);assert(messages[#messages].params[1]=='home');keys.on_key_up(KEY.F2)
-- The header and right-side status use the current phase's clock, including
-- idle mode where the engine deliberately leaves preparation remaining alone.
local state_keys={'mode','elapsed','wave','remaining','status','result'}
local match_keys={'mode','phase','elapsed','wave','remaining','boss_warning','boss_left','ended'}
local function preserve(object,list)
 local saved={};for _,key in ipairs(list)do saved[#saved+1]={key,object[key]}end
 return function()for _,entry in ipairs(saved)do object[entry[1]]=entry[2]end end
end
local restore_state,restore_match=preserve(s,state_keys),preserve(game.thief,match_keys)
local status;for _,frame in ipairs(frames)do if frame.parent==hud and frame.x==1450 and frame.y==130 then status=frame end end
assert(status,'The real right-side status control must be present')
local m=game.thief
local clock_frames=#frames
local function clock(expected_wave,expected_clock)
 loops[1]()
 assert(top['关卡信息']['波数文本'].text==expected_wave,'Header must identify the actual mode/wave')
 assert(top['关卡信息']['倒计时文本'].text==expected_clock,'Header must display the current phase countdown: '..expected_clock)
 assert(status.text:find(expected_clock,1,true),'Right-side status must use the same phase countdown')
 assert(not top['关卡信息']['倒计时文本'].text:find('%-%d'),'Displayed countdown cannot be negative')
 assert(#frames==clock_frames,'Phase and countdown refreshes cannot allocate controls')
end
m.ended=false;m.boss_left=nil;s.mode='idle';m.mode='idle';m.phase='idle';s.wave=0;m.wave=0;s.remaining=37;m.remaining=37
s.elapsed=10;m.elapsed=10;clock('挂机模式','挂机剩余 '..(C.flow.match.idle_seconds-10)..'秒')
s.elapsed=11;m.elapsed=11;clock('挂机模式','挂机剩余 '..(C.flow.match.idle_seconds-11)..'秒')
assert(status.text:find('不推进波次',1,true),'Idle mode must explain why ordinary waves do not advance')
s.elapsed=C.flow.match.idle_seconds+1;m.elapsed=s.elapsed;clock('挂机模式','挂机剩余 0秒')
s.mode='normal';m.mode='normal';s.elapsed=12;m.elapsed=12;m.phase='preparation'
for remaining=10,9,-1 do s.remaining=remaining;m.remaining=remaining;clock('第0/'..C.wave_count..'波','准备 '..remaining..'秒')end
s.wave=1;m.wave=1;m.phase='waves'
for remaining=20,19,-1 do s.remaining=remaining;m.remaining=remaining;clock('第1/'..C.wave_count..'波','剩余 '..remaining..'秒')end
m.phase='boss_warning';s.remaining=19;m.remaining=19
for warning=5,4,-1 do m.boss_warning=warning;clock('第1/'..C.wave_count..'波','BOSS来袭 '..warning..'秒')end
m.phase='boss'
for remaining=30,29,-1 do m.boss_left=remaining;clock('第1/'..C.wave_count..'波','BOSS '..remaining..'秒')end
m.boss_left=nil;m.phase='wave_gap';s.remaining=3;clock('第1/'..C.wave_count..'波','波间准备 3秒')
m.phase='treasure';m.treasure_left=900;s.treasure={yin=0,mutant=0}
clock('第1/'..C.wave_count..'波','已通关 · 存档挑战 900秒')
local box_button=find('存档宝藏');assert(box_button.shown)
assert(modal.shown and #modal.entries==2,'Archive catalog opens automatically and replaces queued growth on victory')
local entry=modal.entries[1];modal.buttons[1].on_button_clicked()
assert(messages[#messages].params[1]=='treasure' and messages[#messages].params[2]==entry.a)
handlers['小偷-开始存档挑战'](nil,s.player);loops[1]();assert(not modal.shown)
box_button.on_button_clicked();loops[1]();assert(modal.shown);box_button.on_button_clicked();loops[1]();assert(not modal.shown)
handlers['小偷-打开存档宝藏'](nil,s.player);loops[1]();assert(modal.shown)
box_button.on_button_clicked();s.treasure=nil
m.ended=true;s.result='计时显示回归'
for _,result in ipairs({'victory','defeat'})do
 m.phase=result;s.status=result;s.remaining=-1;m.remaining=-1
 clock('第1/'..C.wave_count..'波','本局已结束')
end
restore_state();restore_match();loops[1]()
assert(#frames==clock_frames and not top['金币面板']['数量文本'].shown and not top['木头面板']['数量文本'].shown)
print('PASS: centered 3/4-card choice, explicit content bounds, icons, evaluated formulas, lossless paged descriptions, stale-token/click guards, local-only UI, catalogs, keyboard debounce and stable frame count')
print('PASS: header/status clocks advance for idle, preparation, waves, BOSS warning and BOSS battle; idle/ended clocks clamp and refreshes reuse controls')
return {keys=keys,frames=frames,loops=loops,find=find,modal=modal,messages=messages,player=game.player.self,handlers=handlers}
