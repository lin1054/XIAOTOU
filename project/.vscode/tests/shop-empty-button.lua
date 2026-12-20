package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local V=require '界面.控制台.商店按钮'
local frames,changes={},0
japi={FrameShow=function(id,show)frames[id]=frames[id] or {};frames[id].shown=show;changes=changes+1 end,
 FrameSetEnable=function(id,enable)frames[id]=frames[id] or {};frames[id].enabled=enable;changes=changes+1 end}
local shop={is_type=function(_,kind)return kind=='NPC'end}
local hero={is_type=function()return false end}
local product={is_hide=function()return false end,get_name=function()return '正常商品'end}
local hidden={is_hide=function()return true end,get_name=product.get_name}
local placeholder={is_hide=product.is_hide,get_name=function()return '空白占位技能'end}
local hero_skill={is_hide=product.is_hide,get_name=function()return '真实英雄技能'end}
assert(V.empty(nil) and V.empty(hidden) and V.empty(placeholder) and not V.empty(product))
local btn={slot_id=4,type_name='技能',native_btn={_id=12}}
for _,empty in ipairs({false,hidden,placeholder}) do
 V.sync(btn,shop,empty or nil)
 assert(not frames[12].shown and not frames[12].enabled and btn.shop_native_hidden,'Every empty shop slot loses the native hit area')
 assert(not V.allow_empty_cancel(shop,btn,true),'Shop cannot pass clicks through its empty bottom-right slot')
end
-- Warcraft rebuilds native buttons on selection; the next refresh suppresses it again.
frames[12].shown=true;frames[12].enabled=true;V.sync(btn,shop,nil)
assert(not frames[12].shown and not frames[12].enabled)
V.sync(btn,shop,product)
assert(frames[12].shown and frames[12].enabled and not btn.shop_native_hidden,'A real product in the same slot remains usable')
local before=changes;V.sync(btn,shop,product);assert(changes==before,'Normal product controls are not repeatedly altered')
V.sync(btn,shop,nil);before=changes
V.sync(btn,hero,nil)
assert(not frames[12].shown and not frames[12].enabled and changes==before,'Switching from empty shop to empty hero slot cannot force-enable or show a native command')
assert(btn.shop_native_hidden,'Keep the per-slot restore marker until a real command exists')
for _=1,100 do V.sync(btn,hero,nil)end
V.sync(btn,hero,hidden);V.sync(btn,hero,placeholder)
assert(changes==before and not frames[12].shown and not frames[12].enabled,'Repeated empty hero refresh does not mutate the native slot')
V.sync(btn,nil,nil);V.sync(btn,nil,product)
assert(changes==before and not frames[12].shown and not frames[12].enabled,'No selected unit cannot restore native state, even with stale skill data')
-- The engine can rebuild a genuine Cancel command while Lua still has no
-- ordinary skill in this slot. Preserve that engine-owned state without writes.
frames[12].shown=true;frames[12].enabled=true
V.sync(btn,hero,nil)
assert(changes==before and frames[12].shown and frames[12].enabled,'An engine-rebuilt native Cancel remains visible/enabled for an empty Lua hero slot')
assert(V.allow_empty_cancel(hero,btn,true) and not V.allow_empty_cancel(hero,btn,false),'Non-shop targeting keeps its cancel command')
V.sync(btn,shop,nil);before=changes
V.sync(btn,hero,hero_skill)
assert(frames[12].shown and frames[12].enabled and not btn.shop_native_hidden and changes==before+2,'A real hero skill may restore its own suppressed native command')
before=changes;V.sync(btn,hero,hero_skill);assert(changes==before,'Real hero commands are not repeatedly modified')
local slot5={slot_id=5,type_name='技能',native_btn={_id=15}}
V.sync(slot5,shop,nil);before=changes;V.sync(slot5,hero,nil)
assert(changes==before and not frames[15].shown and not frames[15].enabled,'The main-shop empty slot 5 stays untouched when the selected hero also has no skill there')
local item={slot_type='物品',native_btn={_id=99}};before=changes;V.sync(item,shop,nil);assert(changes==before,'Inventory controls are separate from command slots')
local a={native_btn={_id=1}};local b={native_btn={_id=2}}
V.sync(a,shop,nil);V.sync(b,shop,product);assert(a.shop_native_hidden and not b.shop_native_hidden,'Suppression stays local to each slot')
V.sync(a,hero,product)
assert(frames[1].shown and frames[1].enabled and frames[2]==nil)
print('PASS: empty shop suppression; empty hero/no-unit transitions never force native commands; engine Cancel preserved; real goods/hero skills restore; inventory and per-slot isolation')
