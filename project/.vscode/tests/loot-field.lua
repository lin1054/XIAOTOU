local H=dofile('.vscode/tests/inmatch-fixture.lua')
for n=2,4 do H.add_player(n) end
local M=require 'game.map.thief'
local s=H.play(M,1)
local I,R=M.interaction,M.rules
local jass=require 'jass.common'
local centers={{1280,1920},{1280,-1216},{-1728,-1216},{-1728,1920}}
local f=assert(io.open('map/war3map.wpm','rb'));local grid=f:read('a');f:close()
local width,height=string.unpack('<I4I4',grid,9)
local function drop(t)
 M.action(t.player,'summon')
 local box=assert(t.gear_chest)
 box:kill();box:emit('单位-死亡')
 assert(t.pending_loot and not t.gear_chest)
 H.advance(1)
 local it=t.inventory[#t.inventory]
 assert(not t.pending_loot and it and it.field_slot and it.carried==false and not it.physical.owner)
 assert(it.level==box.gear_tier and it.physical.thief_state==t)
 return it
end
local taken={}
for i,t in ipairs(M.states) do
 t.gold=50000
 local before=R.equipment_stats(t)
 for slot=1,25 do
  local item=drop(t);local h=item.physical.handle
  local x,y=h.x,h.y
  assert(math.abs(x-centers[i][1])<=256 and math.abs(y-centers[i][2])<=256)
  if slot==1 then assert(x==centers[i][1] and y==centers[i][2]) end
  local key=x..','..y
  assert(not taken[key]);taken[key]=true
  local offset=((y+height*16)//32)*width+((x+width*16)//32)
  assert(grid:byte(17+offset)&2==0,'Ground item on blocked terrain')
 end
 assert(R.inventory_count(t)==0 and #t.inventory==25)
 for k,v in pairs(before) do assert(R.equipment_stats(t)[k]==v) end
 local gold,seed=t.gold,t.seed
 M.action(t.player,'summon')
 assert(t.gold==gold and t.seed==seed and not t.gear_chest)
end
local first=s.inventory[1];local old=first.physical
M.action(M.states[2].player,'take_loot',90000)
assert(not first.carried)
local native_add=jass.UnitAddItem
jass.UnitAddItem=function() return false end
M.action(s.player,'take_loot',first.uid);assert(first.field_slot and not old.removed)
jass.UnitAddItem=native_add
M.action(s.player,'take_loot',first.uid);M.action(s.player,'take_loot',first.uid)
assert(first.physical==old and I.owns(s,first) and not first.field_slot and R.inventory_count(s)==1)
local rep=drop(s);assert(rep.physical.handle.x==1280 and rep.physical.handle.y==1920)
assert(I.buy(s,'gem') and I.owns(s,s.inventory[#s.inventory]))
for i=3,6 do assert(I.give_loot(s,'loot1',1)) end
local uid=rep.uid
M.action(s.player,'take_loot',uid);assert(rep.field_slot and R.inventory_count(s)==6)
local seen={}
for _,it in ipairs(s.inventory) do
 if it.field_slot then
  local key=it.id..it.level
  if seen[key] then
   local old_uid,level=it.uid,it.level
   M.action(s.player,'merge_field',old_uid)
   assert(it.level==level+1 and it.field_slot and it.uid~=old_uid and R.inventory_count(s)==6)
   M.action(s.player,'merge_field',old_uid)
   break
  end
  seen[key]=true
 end
end
assert(s.quests.merge.progress==1)
s.slots=7
local extra=s.inventory[2];assert(extra.field_slot)
M.action(s.player,'take_loot',extra.uid)
assert(I.owns(s,extra) and s.extra_item==extra.physical and R.inventory_count(s)==7)
jass.UnitRemoveItem=function(h,item)
 for i,it in pairs(h.unit.native_items) do if it.handle==item then h.unit.native_items[i]=nil;it.owner=nil;it.skill.owner=nil end end
end
function s.hero:update_item_bar()end
jass.SetItemPosition=function(h,x,y)h.x,h.y=x,y end
local x,y=s.hero:get_point():get()
assert(I.drop_item(s,first.uid,{from=1,x=x+40,y=y}))
M.action(s.player,'take_loot',first.uid)
assert(not first.field_slot and not I.owns(s,first) and old.handle.x==x+40 and old.handle.y==y)
print('PASS: four 25-slot loot fields, pathing, stats, full bags, physical transfer, retry, reuse, field merge and manual drops')
