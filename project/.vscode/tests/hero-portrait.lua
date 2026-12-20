-- Portrait clicks remain custom; F1 belongs entirely to the native game.
local frames,hidden,events={},{},{}
local methods={show=function(s)s.shown=true end,hide=function(s)s.shown=false end,
 set_text=function(s,v)s.text=v end,set_normal_image=function(s,v)s.normal_image=v end}
local function build(_,data)
 setmetatable(data,{__index=methods});data._id=#frames+1;data.shown=data.is_show~=false;frames[#frames+1]=data
 for k,v in pairs(data) do if k~='parent' and type(v)=='table' and v.type then v.parent=data;data[k]=build(nil,v) end end
 return data
end
class={button={builder=build}};UI={}
local player={selectUnit=function(s,u)s.selected=u end,setCamera=function(s,p)s.camera=p end}
local unit={alive=true,show_name='小偷',is_alive=function(s)return s.alive end,get_art=function()return '' end,get_point=function()return {123,456} end}
game={player={self=player},ui_base_parent={l10={}},instance={},thief={config={heroes={AB01={art='evolved.blp'}}}}}
function game.instance:event_notify(name)events[name]=(events[name] or 0)+1 end
function game.instance:event_path()return function()return function()end end end
japi={FrameGetHeroBarButton=function(i)return i+100 end,FrameGetHeroHPBar=function(i)return i+200 end,
 FrameGetHeroManaBar=function(i)return i+300 end,FrameShow=function(id,value)hidden[id]=not value end,
 FrameGetPortrait=function()return 0 end,IsWindowActive=function()return true end,GetChatState=function()return false end}
local tick;local pending={};local stale_calls=0
local stale=function()stale_calls=stale_calls+1;error('A stale F1 handler cannot survive reload')end
KEY={F1=112,F2=113}
ui={hero_shortcut={on_key_down=stale,on_key_up=stale},
 loop_path=function()return function(interval,fn)assert(interval==250);tick=fn end end,
 register_event=function()error('The hero portrait must not register keyboard handlers')end,
 wait=function(_,fn)pending[#pending+1]=fn end}
dofile('map/script/界面/控制台/英雄按钮.lua')
assert(ui.hero_shortcut==nil,'Reload must clear the old custom F1 shortcut')
assert(not UI['宠物按钮'] and not UI['英雄按钮'].shown,'No pet template access or empty portrait before hero exists')
player.hero=unit;player.thief={evolutions={}};tick()
local button=UI['英雄按钮'];assert(button.shown and button.x==20 and button.y==70)
assert(button.icon.normal_image:find('BTNAcolyte.blp',1,true),'Initial thief has a valid explicit portrait')
for i=0,6 do assert(hidden[i+100] and hidden[i+200] and hidden[i+300],'Native hero placeholder and HP/MP layout stay hidden') end
button.on_button_clicked();assert(player.selected==unit and not player.camera)
button.on_button_double_clicked();assert(player.camera[1]==123 and player.camera[2]==456)
player.thief.evolutions={'AB01'};tick();assert(button.icon.normal_image=='evolved.blp')
unit.alive=false;player.thief.revive_left=8.2;tick();assert(button['复活倒计时'].shown and button['复活倒计时'].text:find('9秒',1,true))
unit.alive=true;tick();assert(not button['复活倒计时'].shown)
player.thief.support_mode=true;tick();assert(button.icon.normal_image:find('BTNSheep.blp',1,true))
local count=#frames;for _=1,100 do tick()end;assert(#frames==count and events['本地英雄头像初始化']==1)
unit.removed=true;tick();assert(not button.shown)
unit.removed=false;unit.handle=42;tick()

local function read(path)local f=assert(io.open(path,'rb'));local value=f:read('a');f:close();return value end
-- Avatar clicks keep the shared selection API, independent of native F1.
local selection=read('map/script/game/map/player/select.lua')
local select_first=assert(selection:find('function game.player.__index:selectUnit(u)',1,true))
local select_last=assert(selection:find('function game.player.__index:addSelect(u)',select_first,true))
local native_calls,cameras,native_reads={},0,0
japi.GetRealSelectUnit=function()native_reads=native_reads+1;return player.selected and player.selected.handle or 0 end
local select_env={game={player={self=player,__index={}}},japi=japi,jass={
 ClearSelection=function()native_calls[#native_calls+1]='ClearSelection';player.selected=nil end,
 SelectUnit=function(handle,value)assert(handle==unit.handle and value);native_calls[#native_calls+1]='SelectUnit';player.selected=unit end}}
assert(load(selection:sub(select_first,select_last-1),'hero-selection','t',select_env))()
player.selectUnit=select_env.game.player.__index.selectUnit
player.setCamera=function(self,point)cameras=cameras+1;self.camera=point end
player.selected=nil;player.camera=nil
button.on_button_clicked()
assert(table.concat(native_calls,',')=='ClearSelection,SelectUnit' and player.selected==unit and cameras==0,'Avatar click preserves the shared clear-then-select behavior')
local first_native=#native_calls+1
button.on_button_double_clicked()
assert(table.concat(native_calls,',',first_native)=='' and cameras==1 and player.camera[1]==123,'Double click on the selected hero only centers the camera')
player:selectUnit(unit)
assert(table.concat(native_calls,',',first_native)=='','Selecting the same hero does not clear or select again')
player:selectUnit(nil)
assert(player.selected==nil and table.concat(native_calls,',',first_native)=='ClearSelection','Clearing local selection does not select a replacement')
local old_native,old_reads=#native_calls,native_reads
player.selectUnit({},unit);player.selectUnit({},nil)
assert(#native_calls==old_native and native_reads==old_reads,'Other players cannot call local selection natives')

-- Execute the real Window down/up dispatch and full message hook. Their return
-- conventions differ: Window true blocks, whereas message false blocks.
local source=read('map/script/ui/base/detail/game.lua')
local first=assert(source:find('  on_key_down = function()',1,true))
local last=assert(source:find('  on_item_mouse_enter = function(',first,true))
local trigger_key=KEY.F1
japi.GetTriggerKey=function()return trigger_key end
local errors,generic_messages,generic_keys,button_keys=0,0,{},{}
local function report_error(err)errors=errors+1;return err end
local ordinary_button={is_enable=true,keys={'F2'},get_is_show=function()return true end,
 event_notify=function(_,name,key)button_keys[#button_keys+1]=name..':'..key end}
local env=setmetatable({japi=japi,KEY_STR={[KEY.F1]='F1',[KEY.F2]='F2'},holdingKeys={},
 class={button={button_map={ordinary=ordinary_button}}},os={clock=function()return 2 end},error_handle=report_error,
 game_event_callback=function(name,key)generic_keys[#generic_keys+1]={name,key};return key==KEY.F2 end},{__index=_G})
local dispatch=assert(load('return {'..source:sub(first,last-1)..'}','keyboard-dispatch','t',env))()
env.event={[7]=dispatch.on_key_down,[8]=dispatch.on_key_up}
local window_first=assert(source:find('function WindowEventCallBack(event_id)',1,true))
local window_last=assert(source:find('local frame_event =',window_first,true))
assert(load(source:sub(window_first,window_last-1),'window-dispatch','t',env))()
local smart_source=read('map/script/game/map/skill/smart_cast.lua')
local hook_first=assert(smart_source:find('function message.hook(msg)',1,true))
local hook_last=assert(smart_source:find('local find_order_item =',hook_first,true))
local hook_env=setmetatable({message={},japi=japi,keyboard={F1=KEY.F1},error_handle=report_error,
 unit={all_units={}},game={clock=function()return 10 end,cancel_all_message=0},
 cancel_clock=-1,fresh_all_tooltip=true,num_order_map={},
 custom_shop_message=function()generic_messages=generic_messages+1;return false end,
 is_book_ui=function()return false end,is_select_ui=function()return false end},{__index=_G})
assert(load(smart_source:sub(hook_first,hook_last-1),'message-dispatch','t',hook_env))()
local function deliver(entry,kind,state)
 if entry=='window' then
  assert(env.WindowEventCallBack(kind=='key_down' and 7 or 8)~=true,'Window must leave native F1 unblocked, including auto-repeat')
 else
  assert(hook_env.message.hook({type=kind,code=trigger_key,state=state})==true,'Message hook must let native F1 down/up/repeats pass')
 end
end
local function pair(order,kind,state)for _,entry in ipairs(order)do deliver(entry,kind,state)end end
player.selected=nil;player.camera=nil
local calls_before,cameras_before,pending_before=#native_calls,cameras,#pending
local messages_before=generic_messages
for _,order in ipairs({{'window','message'},{'message','window'}})do
 pair(order,'key_down',0)
 for _=1,3 do pair(order,'key_down',1)end
 pair(order,'key_up',0)
end
assert(generic_messages==messages_before+10,'F1 messages must retain the ordinary message path')
assert(#pending==pending_before and #native_calls==calls_before and cameras==cameras_before and not player.selected and not player.camera,'F1 must not schedule UI callbacks or select/center through Lua')
assert(stale_calls==0 and ui.hero_shortcut==nil and errors==0,'No stale custom F1 callback or handler errors remain')

-- A normally bound non-F1 button still receives press/release notifications.
trigger_key=KEY.F2
assert(env.WindowEventCallBack(7)==true and env.WindowEventCallBack(8)==true)
assert(button_keys[1]=='on_button_key_down:F2' and button_keys[2]=='on_button_key_up:F2','Removing custom F1 must preserve other bound keys')
local before_messages=generic_messages
assert(hook_env.message.hook({type='key_down',code=KEY.F2,state=0})==true)
assert(hook_env.message.hook({type='key_up',code=KEY.F2,state=0})==true)
assert(generic_messages==before_messages+2)
print('PASS: portrait click/double-click and lifecycle; stale F1 handler cleared; native Window/message F1 down/up/repeat passthrough without Lua selection/tasks; ordinary bound keys and shared selection ordering/idempotence/isolation')
