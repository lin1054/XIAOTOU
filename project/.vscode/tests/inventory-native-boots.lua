local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local s=M.states[1];local I=M.interaction
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.gold=1e9;s.diamonds=1e9
local jass=require 'jass.common'
game.item.all_items={}
jass.GetItemTypeId=function(h)return h.removed and 0 or h.raw_id or 0x54303130 end
jass.RemoveItem=function(h)
 h.removed=true
 for i,it in pairs(s.hero.native_items)do if it.handle==h then s.hero.native_items[i]=nil end end
end
jass.UnitDropItemSlot=function(h,item,slot)
 for i,it in pairs(h.unit.native_items)do if it.handle==item then
  h.unit.native_items[i],h.unit.native_items[slot+1]=h.unit.native_items[slot+1],it;return true
 end end
 return false
end
jass.UnitAddItem=function(h,item)
 for i=1,6 do if not h.unit.native_items[i] then
  local it=item.object;h.unit.native_items[i]=it;it.owner=h.unit;return true
 end end;return false
end
function s.hero:update_item_bar()end
local original=game.item.new
local inject=true;local boot
game.item.new=function(name)
 local it=original(name);it.handle.object=it
 local spawn=it.spawn
 function it:spawn(target)
  if inject then
   boot={handle={raw_id=0x62737064}}
   for i=1,6 do if not s.hero.native_items[i] then s.hero.native_items[i]=boot;break end end
  end
  return spawn(self,target)
 end
 return it
end
local price=M.config.equipment.gem.price;local gold=s.gold
assert(I.buy(s,'gem'))
assert(boot.handle.removed and s.hero.native_items[1]==s.inventory[1].physical and not s.hero.native_items[2])
assert(s.gold==gold-price and #s.inventory==1)
-- Every delivery can inject a boot, including the last free cell: retry only after cleanup.
for i=2,6 do assert(I.give_loot(s,'loot1',1));assert(boot.handle.removed and s.hero.native_items[i]==s.inventory[i].physical)end
gold=s.gold;assert(not I.give_loot(s,'loot1',1) and s.gold==gold)
-- Boots present BEFORE purchase also need cleanup (the real log has an item before the first buy).
inject=false
local last=s.inventory[6];last.physical:remove();I.sync(s)
local old=s.inventory[5];old.physical:remove();I.sync(s)
local existing={handle={raw_id=0x62737064}};s.hero.native_items[5]=existing
assert(I.give_loot(s,'loot1',1));assert(existing.handle.removed and s.hero.native_items[5]~=existing)
-- A delayed native boot appearing after delivery must be cleaned on the next sync.
local delayed={handle={raw_id=0x62737064}};s.hero.native_items[6]=delayed
I.sync(s);assert(delayed.handle.removed and not s.hero.native_items[6])
-- A registered native boot is preserved, even when introduced during a transaction.
local B=require 'game.map.thief.inventory_slots'
local before=B.snapshot(s.hero);local managed={handle={raw_id=0x62737064}}
s.hero.native_items[6]=managed;game.item.all_items[managed.handle]=managed
B.finish_purchase(s,before,nil,6);B.reconcile(s);assert(not managed.handle.removed)
print('PASS: native boots before/during/after purchase cleaned, gem returns to slot 1, six real items, last-cell retry, single charge, registered boots preserved')
