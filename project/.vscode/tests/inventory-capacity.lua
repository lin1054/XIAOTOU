local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local s=M.states[1];local I=M.interaction
local B=require 'game.map.thief.inventory_slots'
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.gold=1e9;s.diamonds=1e9
local jass=require 'jass.common'
local function id(code)local a,b,c,d=code:byte(1,4);return a*16777216+b*65536+c*256+d end
jass.GetItemTypeId=function(h)return h and not h.invalid and (h.raw_id or id('T123')) or 0 end
local removed={}
jass.RemoveItem=function(h)
 removed[h]=true
 for slot,it in pairs(s.hero.native_items)do if it.handle==h then s.hero.native_items[slot]=nil end end
end
game.item.all_items={}
function s.hero:update_item_bar()self.item_map={};for slot,it in pairs(self.native_items)do self.item_map[slot]=it end end
-- Reproduce five bought items + an invisible unregistered framework pool handle.
local ghost={handle={raw_id=id('T000')}};s.hero.native_items[1]=ghost
assert(I.buy(s,'gem'));for _=2,5 do assert(I.give_loot(s,'loot1',1))end
assert(removed[ghost.handle] and #s.inventory==5,'Invisible pool handle must not consume one of the six paid equipment slots')
assert(I.buy(s,'gloves'));assert(#s.inventory==6 and B.occupied(s.hero)==6)
local gold=s.gold;assert(not I.give_loot(s,'loot1',1) and s.gold==gold,'The seventh item is genuinely full and cannot debit gold')
for slot=1,6 do local object=B.object(s.hero,slot);assert(object and object.thief_uid and I.owns(s,s.inventory[slot]))end
-- Handle replacement must recover its index/owner from the exact business object.
local first=s.inventory[1];game.item.all_items[first.physical.handle]=nil;first.physical.owner=nil
I.sync(s);assert(I.owns(s,first) and game.item.all_items[first.physical.handle]==first.physical)
assert(B.object(s.hero,1)==first.physical)
-- A removed nonzero engine handle is empty for both rendering and capacity.
s.hero.native_items[6]={handle={invalid=true}};assert(not B.handle(s.hero,6) and B.occupied(s.hero)==5)
-- Genuine native items are retained, even if they do not belong to the Lua pool.
local native={handle={raw_id=id('stwp')}};s.hero.native_items[6]=native
B.reconcile(s);local object,h=B.object(s.hero,6)
assert(not object and h==native.handle and not removed[h] and B.occupied(s.hero)==6)
-- Known initialization placeholder objects are cleaned, rather than merely hidden.
local placeholder={handle={raw_id=id('T00A')},name='空白占位技能'}
function placeholder:remove()jass.RemoveItem(self.handle);self.removed=true end
s.hero.native_items[6]=placeholder;game.item.all_items[placeholder.handle]=placeholder
B.reconcile(s);assert(placeholder.removed and not B.handle(s.hero,6))
local old=s.inventory[6];old.physical.is_removed=function()return true end
I.sync(s);assert(#s.inventory==5,'The real item class uses is_removed(), rather than a removed flag')
assert(I.buy(s,'gloves') and #s.inventory==6,'A deleted business entry must not keep the logical backpack full')
print('PASS: five paid items + invisible pool/placeholder, sixth purchase succeeds, true-full no debit, handle/owner repair, invalid nonzero handles empty and genuine native items preserved')
