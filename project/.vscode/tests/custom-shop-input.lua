local f=assert(io.open('map/script/game/map/skill/smart_cast.lua','rb'));local src=f:read('a');f:close()
local first=assert(src:find('local function custom_shop_message',1,true))
local last=assert(src:find('function message.hook(msg)',first,true))
local sent=0
local skill={thief_product=true,ability_id='AD00',_call_event=function()sent=sent+1;return true end}
local shop={thief_custom_shop=true,each_skill=function()local done=false;return function()if not done then done=true;return skill end end end}
local env={war3={id2string=function(id)return id end}}
local gate=assert(load(src:sub(first,last-1)..'return custom_shop_message','shop-input','t',env))()
assert(gate({type='mouse_ability',code=1,ability='AD00'},shop) and sent==1)
assert(gate({type='mouse_ability',code=1,ability='bspd'},shop) and sent==1,'Unknown native sale is consumed without purchase')
assert(gate({type='mouse_ability',code=2,ability='AD00'},shop) and sent==1,'Other clicks do not purchase')
assert(not gate({type='key_down'},shop) and not gate({type='mouse_ability'},{}) and not gate({},nil))
assert(gate({type='mouse_down',code=4},shop),'Neutral shop smart interaction must be blocked before the engine resolves an order')
assert(not gate({type='mouse_down',code=1},shop) and not gate({type='mouse_down',code=4},{}) and sent==1)
local start=assert(src:find('function message.order_hook(info)',1,true))
local calls=0
local e={message={},japi={GetRealSelectUnit=function()return 1 end},game={unit={all_units={[1]=shop}}},event_map={order_immediate=function()calls=calls+1;return true end}}
assert(load(src:sub(start),'shop-order','t',e))()
assert(e.message.order_hook({'order_immediate'})==false and calls==0,'Original shop orders cannot reach the engine')
shop.thief_custom_shop=nil;shop.has_buff=function()return false end
assert(e.message.order_hook({'order_immediate'})==true and calls==1,'Other unit commands retain their behavior')
print('PASS: custom shop click sends one purchase; unmatched/native clicks and orders blocked; other units unchanged')
