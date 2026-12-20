local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local s=M.states[1];local I=M.interaction
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.gold=1e9;s.diamonds=1e9
local jass=require 'jass.common'
local fail,raise,calls=false,false,0
jass.UnitDropItemSlot=function(handle,item,slot)
 calls=calls+1
 assert(item.droppable,'Bound item must only be unlocked for the synchronized operation')
 if raise then error('native failure')end
 if fail then return false end
 local u=handle.unit
 for i=1,6 do local object=u.native_items[i];if object and object.handle==item then
  local other=u.native_items[slot+1]
  if other then assert(other.handle.droppable)end
  u.native_items[i],u.native_items[slot+1]=other,object
  return true
 end end
 return false
end
function s.hero:update_item_bar()
 self.item_map={}
 for i=1,6 do local item=self.native_items[i];self.item_map[i]=item;if item then item.slot_id=i end end
end
assert(I.buy(s,'gem'));assert(I.buy(s,'staff'))
local a,b=s.inventory[1],s.inventory[2]
local gold,diamonds,steal,haste=s.gold,s.diamonds,s.stats.steal,s.stats.haste
local function stable()
 assert(s.gold==gold and s.diamonds==diamonds and s.stats.steal==steal and s.stats.haste==haste)
 assert(a.level==1 and b.level==1 and #s.inventory==2)
 assert(a.physical.owner==s.hero and b.physical.owner==s.hero)
 assert(a.physical.handle.droppable and b.physical.handle.droppable)
end
M.action(H.p,'move_item',a.uid,{from=1,slot=6,target=0})
assert(not s.hero.native_items[1] and s.hero.native_items[6]==a.physical)
assert(s.hero.item_map[6]==a.physical and not s.hero.item_map[1]);stable()
M.action(H.p,'move_item',a.uid,{from=6,slot=2,target=b.uid})
assert(s.hero.native_items[2]==a.physical and s.hero.native_items[6]==b.physical);stable()
local before=calls
for _,request in ipairs({{from=1,slot=2,target=a.uid},{from=2,slot=6,target=0},
 {from=2,slot=0,target=0},{from=2,slot=7,target=0},{from=2,slot=1.5,target=0},
 {from=2,slot='1',target=0}}) do assert(not I.move_item(s,a.uid,request))end
assert(not I.move_item(s,999,{from=2,slot=1,target=0}))
assert(not I.move_item(s,a.uid,nil) and calls==before);stable()
-- Malicious/old requests cannot move an unowned or hidden seventh item.
a.physical.owner={};assert(not I.move_item(s,a.uid,{from=2,slot=1,target=0}));a.physical.owner=s.hero
a.physical.thief_extra=true;assert(not I.move_item(s,a.uid,{from=2,slot=1,target=0}));a.physical.thief_extra=nil
local foreign={handle={}};s.hero.native_items[1]=foreign
assert(not I.move_item(s,a.uid,{from=2,slot=1,target=0}));s.hero.native_items[1]=nil
fail=true;assert(not I.move_item(s,a.uid,{from=2,slot=6,target=b.uid}));stable()
fail=false;raise=true;assert(not I.move_item(s,a.uid,{from=2,slot=6,target=b.uid}));stable()
raise=false
-- Upgrading still follows UID after a slot swap.
assert(I.use_item(s,a.uid));assert(a.level==2 and b.level==1)
assert(s.hero.native_items[2]==a.physical and s.hero.native_items[6]==b.physical)
print('PASS: synchronized inventory move/swap, native/cache agreement, unchanged stats/resources/levels, stale/foreign/out-of-range/extra-slot rejection, binding restored on success/error and upgrade by UID')
