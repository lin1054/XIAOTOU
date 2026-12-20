local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');H.play(M)
local s=M.states[1];local I=M.interaction
local shop=s.kill_shop_unit;local added,removed=0,0
local add,remove=shop.add_sell,shop.remove_skill
shop.add_sell=function(self,...)added=added+1;return add(self,...)end
shop.remove_skill=function(self,...)removed=removed+1;return remove(self,...)end
local ids={table.unpack(s.kill_products)};local initial=s.kill_product_signature
for i=1,100 do s.kills=i;s.gold=i;s.lumber=i;I.refresh(s) end
assert(initial~=s.kill_product_signature,'Exercise changed resource/status descriptions')
assert(added==0 and removed==0,'Resource changes must not recreate native shop abilities')
for i,id in ipairs(ids) do assert(s.kill_products[i]==id and s.products[id]) end
local refresh
for _,id in ipairs(ids) do if s.products[id].action=='kill_refresh_auto' then refresh=s.products[id] end end
s.kill_refreshes=0;I.refresh(s);assert(refresh.skill.title:find('杀敌',1,true))
s.kill_refreshes=2;I.refresh(s);assert(refresh.skill.title:find('2次',1,true))
assert(added==0 and removed==0,'Free/paid changes reuse the same synchronized action')
s.kills=1000000;s.gold=1000000;s.lumber=1000000
M.rules.refresh_kill(s);I.refresh(s);assert(added>0 and removed>0,'New random offers rebuild and invalidate old UUIDs')
for _,id in ipairs(ids) do assert(not s.products[id]) end
local n=added;local old={table.unpack(s.kill_products)}
M.rules.refresh_kill(s);I.refresh(s);assert(added>n,'New purchase token invalidates the previous offer even when contents match')
for _,id in ipairs(old) do assert(not s.products[id]) end
print('PASS: 100 resource updates create/remove zero kill-shop abilities; free/paid text updates, offer/token changes invalidate stale UUIDs')
