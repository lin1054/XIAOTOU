package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local events,frames,messages={}, {}, {}
local methods={hide=function(s)s.shown=false end,show=function(s)s.shown=true end,
 set_normal_image=function(s,v)s.image=v end,set_position=function(s,x,y)s.x,s.y=x,y end}
class={texture={builder=function(_,t)return setmetatable(t,{__index=methods})end}}
package.preload['ui.client.util']=function()return {send_message=function(info)messages[#messages+1]=info end}end
local hero={handle={},is_type=function()return false end,is_alive=function(s)return not s.dead end}
local shop={is_type=function(_,kind)return kind=='NPC'end}
local foreign={is_type=function()return false end}
local selected=hero;local x,y=0,0;local slot=1;local active=true
local native_items={}
local function item(uid)
 local it={handle={},owner=hero,thief_uid=uid};it.skill={item=it,get_art=function()return 'item'..uid..'.blp'end};return it
end
local a,b=item(10),item(20);native_items[1],native_items[6]=a,b
game={player={self={thief={hero=hero}}},unit={all_units={[hero]=hero,[shop]=shop,[foreign]=foreign}},
 item={all_items={[a.handle]=a,[b.handle]=b}},ui_base_parent={l10={}}}
hero.get_owner=function()return game.player.self end
game.player.self.thief.inventory={{physical=a},{physical=b}}
local jass={UnitItemInSlot=function(_,i)local it=native_items[i+1];return it and it.handle or 0 end}
package.preload['jass.common']=function()return jass end
japi={GetRealSelectUnit=function()return selected end,IsWindowActive=function()return active end,
 FrameShow=function(id,v)frames[id]=frames[id] or {};frames[id].shown=v end,
 FrameSetEnable=function(id,v)frames[id]=frames[id] or {};frames[id].enabled=v end}
ui={register_event=function(e)events=e end,get_mouse_pos=function()return x,y end,
 point_in_native_skill_btn=function()return slot and {slot_type='物品',slot_id=slot}end}
local V=require '界面.控制台.物品整理'
assert(V.unit(hero)==hero and V.unit(shop)==hero and not V.unit(foreign))
local function click(n,right)
 slot=n
 if right then events.on_mouse_right_down();assert(events.on_mouse_right_up())
 else events.on_mouse_down();assert(events.on_mouse_up())end
 ui.block_window_event=nil
end
click(1,true);assert(V.is_selected(a.skill) and #messages==0)
click(6,false);local m=messages[1]
assert(m.params[1]=='move_item' and m.params[2]==10 and m.params[3].from==1 and m.params[3].slot==6 and m.params[3].target==20)
assert(not V.is_selected(a.skill),'Drop consumes local selection without upgrading destination')
click(1,true);click(2,false);assert(messages[2].params[3].target==0,'Empty cells are valid destinations')
click(1,true);click(1,false);assert(#messages==2 and not V.is_selected(a.skill),'Same cell cancels')
click(1,true);click(6,true);assert(#messages==2 and not V.is_selected(a.skill),'Right click cancels')
click(1,true);events.on_key_down(27);assert(not V.is_selected(a.skill))
click(1,true);slot=nil;assert(events.on_mouse_down());assert(not V.is_selected(a.skill));assert(#messages==2)
click(1,true);selected=foreign;events.on_update();assert(not V.is_selected(a.skill));selected=hero
click(1,true);active=false;events.on_update();assert(not V.is_selected(a.skill));active=true
click(1,true);native_items[1]=nil;events.on_update();assert(not V.is_selected(a.skill) and not V.skill(hero,1))
native_items[1]=a;click(1,false);assert(messages[3].params[1]=='use_item' and messages[3].params[2]==10)
ui.getMouseFocus=function()return {}end
slot=1;events.on_mouse_right_down();events.on_mouse_right_up()
assert(not V.is_selected(a.skill),'A dialog covering the backpack must not click through to its items')
ui.getMouseFocus=nil
-- Ground drop sends only a synchronized UID/source/coordinate request.
japi.GetMouseX=function()return 123 end;japi.GetMouseY=function()return 456 end
local count=#messages
click(1,true);slot=nil;events.on_mouse_down();events.on_mouse_up()
assert(#messages==count+1 and messages[#messages].params[1]=='drop_item')
assert(messages[#messages].params[3].from==1 and messages[#messages].params[3].x==123)
click(1,true);slot=nil;events.on_mouse_right_down();assert(#messages==count+1)
click(1,true);slot=nil;y=900;events.on_mouse_down();assert(#messages==count+1);y=0
click(1,true);slot=nil;ui.getMouseFocus=function()return {}end;events.on_mouse_down()
assert(#messages==count+1);ui.getMouseFocus=nil
local btn={slot_type='物品',native_btn={_id=123}}
V.sync_native(btn,hero);assert(not frames[123].shown and not frames[123].enabled)
frames[123].shown=true;frames[123].enabled=true;V.sync_native(btn,hero)
assert(not frames[123].shown and not frames[123].enabled,'Suppress engine-rebuilt native icons underneath the custom layer')
V.sync_native(btn,false);assert(frames[123].shown and frames[123].enabled)
-- A stale cached icon cannot survive a native remove/move.
hero.item_map={[1]=a};native_items[1]=nil;native_items[5]=a
assert(not V.skill(hero,1) and V.skill(hero,5)==a.skill)
print('PASS: right-pick/left-move-or-swap, empty targets, no accidental upgrade, cancel/same-cell/selection/focus/removal cleanup, native duplicate suppression/restoration and native-truth item lookup')

-- Execute the real skill-bar refresh, including empty/deselected slots and detached overlays.
local controls={}
local function noop()end
methods.set_text=function(s,v)s.text=v end
methods.rebuild=noop
methods.get_real_position=function(s)return s.x or 0,s.y or 0 end
methods.event_notify=function(s,name,...)if s[name]then return s[name](s,...)end end
methods.get_cooldown_model=function(s)s.cool=s.cool or {_id=s._id+1000};return s.cool end
methods.set_control_size=function(s,w,h)s.w,s.h=w,h end
methods.set_cooldown_size=noop;methods.set_cooldown_offset=noop
methods.point_in_rect=function(s,px,py)return px>=(s.x or 0) and py>=(s.y or 0) and px<(s.x or 0)+(s.w or 0) and py<(s.y or 0)+(s.h or 0)end
local function build(_,data)
 local t=setmetatable(data,{__index=methods});controls[#controls+1]=t;t._id=#controls;t.shown=t.is_show~=false
 local children={};for k,v in pairs(t)do if k~='parent' and type(v)=='table' and v.type then children[#children+1]={k,v}end end
 for _,child in ipairs(children)do child[2].parent=t;t[child[1]]=build(nil,child[2])end
 return t
end
class.button={builder=build};class.panel={builder=build};class.text={builder=build};class.texture.builder=build
class.ui_base={remove_tooltip=noop}
package.preload['界面.console']=function()return {get=function()return build(nil,{})end}end
package.preload['ui.server.util']=function()return {register_event=noop}end
package.preload['jass.message']=function()return {button=function()return 0,0 end}end
UI={['主控台']={['技能栏']=build(nil,{x=0,y=0,on_set_position={}})},
 ['游戏界面']={['物品面板']=build(nil,{on_set_position={}})}}
game.hotfix_loading=true
game.ui_base_parent.l1={_id=10000}
game.instance={event_path=function()return function()return noop end end}
local refresh
ui.loop_path=function()return function(_,fn)refresh=fn;return {on_timer=fn}end end
error_handle=function(e)error(e,0)end
game.player.self.is_self=function()return true end
hero.get_owner=function()return game.player.self end
hero.find_skill=function()return nil end
hero.get=function()return 100 end
hero.find_item=function(_,i)return hero.item_map[i]end
shop.get_owner=hero.get_owner;shop.find_skill=hero.find_skill
for _,it in ipairs({a,b})do
 local sk=it.skill;sk.owner=hero
 sk.get_name=function()return '装备'end;sk.is_hide=function()return false end
 sk.is_enable=function()return true end;sk.is_ability_enable=sk.is_enable
 sk.get_cost=function()return 0 end;sk.get=function()return nil end
 sk.get_level=function()return 1 end;sk.get_cd=function()return 0 end
end
selected=hero
dofile('map/script/界面/控制台/新技能栏.lua')
local function tick()assert(pcall(refresh))end
tick()
local first=UI['游戏界面']['物品面板'].item0
local bottom=UI['游戏界面']['物品面板'].item4
assert(first.shown and not first.art.shown and bottom.shown and bottom.art.image=='item10.blp')
for i=0,5 do local frame=UI.native_item[i]._id;assert(not frames[frame].shown and not frames[frame].enabled)end
-- Sell/consume a bottom-row item while old item_map and detached cooldown still point at it.
bottom.cooldown_model2:show();bottom.icon_mask:show();bottom.high_light_mask:show()
native_items[5]=nil;tick()
assert(bottom.shown and not bottom.art.shown and not bottom.cooldown_model2.shown and not bottom.icon_mask.shown and not bottom.high_light_mask.shown)
native_items[1]=a;tick();assert(first.art.shown)
selected=nil;tick();assert(not first.shown and not first.art.shown and not first.cooldown_model2.shown)
selected=shop;tick();assert(first.art.shown,'Selecting a shop displays the same hero inventory')
-- A genuine native item must be visible/usable instead of appearing as a false empty cell.
native_items[5]={handle={}}
tick();assert(not bottom.shown and frames[bottom.native_btn._id].shown and frames[bottom.native_btn._id].enabled)
native_items[5]=nil;tick();assert(bottom.shown and not bottom.art.shown and not frames[bottom.native_btn._id].shown)
print('PASS: real inventory refresh removes bottom-row stale icons/detached overlays, leaves empty destinations clickable, clears deselected inventory and shares hero inventory with shops')
