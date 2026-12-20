local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M)
local s=M.states[1];local I,R=M.interaction,M.rules
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.gold=1e9;s.diamonds=1e9
for _,id in ipairs({'gloves','staff','wand'}) do
 assert(I.buy(s,id));local entry=s.inventory[#s.inventory]
 local gold,diamonds,count=s.gold,s.diamonds,#s.inventory
 assert(not I.buy(s,id));assert(not R.buy(s,id))
 assert(s.gold==gold and s.diamonds==diamonds and #s.inventory==count,'Duplicate cannot charge or create a record')
 assert(I.use_item(s,entry.uid),'Existing copy remains upgradeable')
 assert(not I.buy(s,id),'Higher-level copy also blocks purchases')
 assert(entry.physical.describe:find('每种只能携带一个',1,true))
 -- A dropped copy does not occupy the bag; buying a replacement is allowed.
 entry.physical.owner=nil
 for slot,item in pairs(s.hero.native_items) do if item==entry.physical then s.hero.native_items[slot]=nil end end
 I.sync(s);assert(entry.carried==false)
 assert(I.buy(s,id));local replacement=s.inventory[#s.inventory]
 assert(not I.can_pickup(s,entry.physical),'Old copy cannot bypass the limit by pickup')
 assert(I.can_pickup(s,replacement.physical),'Current item does not conflict with itself')
 assert(R.sell(s,replacement.uid));replacement.physical:remove();I.sync(s)
 assert(I.can_pickup(s,entry.physical),'Selling replacement allows old copy to be picked up')
 entry.physical:remove();I.sync(s)
end
assert(I.buy(s,'gloves') and I.buy(s,'staff') and I.buy(s,'wand'),'Three different kinds coexist')
assert(I.buy(s,'gem') and not I.buy(s,'gem'),'Only one growth gem is carried')
-- Execute the real native pickup listener, not just the eligibility helper.
local callbacks={};local candidate=game.item.new(I.items.gloves)
candidate.thief_state=s;candidate.thief_equipment_id='gloves';candidate:spawn(s.hero:get_point())
jass=require 'jass.common'
war3={CreateTrigger=function(fn)callbacks[#callbacks+1]=fn;return fn end}
jass.TriggerRegisterPlayerUnitEvent=function()end
jass.GetTriggerUnit=function()return s.hero.handle end
jass.GetManipulatedItem=function()return candidate.handle end
jass.UnitRemoveItem=function(handle,item)
 for slot,it in pairs(handle.unit.native_items) do if it.handle==item then handle.unit.native_items[slot]=nil end end
end
game.player.__index={};game.unit.j_unit=function()return s.hero end
game.item.j_item=function()return candidate end
for i=1,13 do game.player[i]=game.player[i] or {handle=i} end
dofile('map/script/game/map/item/unit.lua')
s.hero.native_items[6]=candidate
callbacks[4]()
assert(not s.hero.native_items[6] and not candidate.owner and not candidate.removed)
assert(s.notice:find('每种只能携带一个',1,true))
for _,entry in ipairs(s.inventory) do if entry.id=='gloves' then entry.physical:remove() end end
s.hero.native_items[6]=candidate;callbacks[4]()
assert(candidate.owner==s.hero and s.hero.native_items[6]==candidate,'Pickup is allowed after the existing copy leaves')
print('PASS: each special shop equipment is unique, no duplicate debit, upgrade/drop/rebuy/pickup/sell, different kinds and gems coexist')
