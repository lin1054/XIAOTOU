local H=dofile('.vscode/tests/inmatch-fixture.lua')
for i=2,4 do H.add_player(i) end
local M=require 'game.map.thief';H.begin(M)
local I,R,C=M.interaction,M.rules,M.config
local jass=require 'jass.common'
local objects={};local new=game.item.new;local reject=false
game.item.new=function(name)local o=new(name);objects[o.handle]=o;return o end
jass.UnitRemoveItem=function(h,it)
 for i,o in pairs(h.unit.native_items)do if o.handle==it then h.unit.native_items[i]=nil;if not o.update_flag then o.owner=nil end;return end end
end
jass.UnitAddItem=function(h,it)
 local o=assert(objects[it])
 if reject and o.thief_equipment_id=='IC22' then return false end
 for i=1,6 do if not h.unit.native_items[i] then h.unit.native_items[i]=o;o.owner=h.unit;o.skill.owner=h.unit;I.sync(o.thief_state);return true end end
 return false
end
for _,s in ipairs(M.states) do
 s.opening_talent.options={'thief','bag'};M.action(s.player,'choose_talent',s.opening_talent.token,1)
 s.gold=1e9;s.diamonds=1e9
end
local s=M.states[1]
local base=s.stats.strength;local income=s.stats.strength_income or 0
for i=1,3 do assert(I.give_loot(s,'loot1',1))end
assert(I.buy(s,'IC14',true));assert(I.buy(s,'IC15',true))
s.stats.strength=s.stats.strength+123 -- Previously earned permanent growth must survive.
local diamonds=s.diamonds;assert(I.buy(s,'IC16',true));M.refresh(s)
assert(#s.inventory==4 and s.artifacts.IC22==1 and not s.artifacts.IC14 and not s.artifacts.IC15 and not s.artifacts.IC16)
assert(s.stats.strength==base+123 and s.stats.attributes>=26666,'Material strength removed; permanent growth preserved')
assert(s.stats.strength_income==income+16 and s.stats.agility_income==16 and s.stats.intelligence_income==16)
assert(s.diamonds==diamonds and s.artifact_names['全能之境']==1 and not s.artifact_names['力量之境'])
local uid=s.next_item;local attributes=s.stats.attributes
for i=1,10 do M.refresh(s)end
assert(s.next_item==uid and s.stats.attributes==attributes,'Reentry/repeated refresh cannot duplicate result')

s=M.states[2];assert(I.buy(s,'IC14',true));assert(I.buy(s,'IC15',true))
local dropped=s.inventory[1];jass.UnitRemoveItem(s.hero.handle,dropped.physical.handle);I.sync(s)
assert(I.buy(s,'IC16',true));assert(not s.artifacts.IC22,'Ground material is not a recipe ingredient')
jass.UnitAddItem(s.hero.handle,dropped.physical.handle);M.refresh(s)
assert(s.artifacts.IC22==1 and #s.inventory==1,'Pickup completes recipe')
local result=s.inventory[1];local before=s.stats.attributes
jass.UnitRemoveItem(s.hero.handle,result.physical.handle);M.refresh(s)
assert(s.stats.attributes==before-26666 and not s.artifact_names['全能之境'])
jass.UnitAddItem(s.hero.handle,result.physical.handle);M.refresh(s)
assert(s.stats.attributes==before,'Result drop/pickup restores exactly once')

s=M.states[3];assert(I.buy(s,'IC14',true));assert(I.buy(s,'IC15',true));reject=true
assert(I.buy(s,'IC16',true));assert(#s.inventory==3 and not s.artifacts.IC22 and not s.artifact_fusing)
for _,e in ipairs(s.inventory)do assert(I.owns(s,e) and not e.physical.removed)end
assert(s.stats.strength_income==5,'Failed delivery cannot consume stats')
reject=false;M.refresh(s);assert(#s.inventory==1 and s.artifacts.IC22==1)

s=M.states[4];assert(I.buy(s,'IC22',true))
for _,id in ipairs({'IC14','IC15','IC16'})do assert(I.buy(s,id,true))end
assert(#s.inventory==4 and s.artifacts.IC22==1,'Existing result blocks duplicate fusion without consuming materials')
print('PASS: full bag auto-fusion, pickup, ground exclusion, permanent growth, result lifecycle, reentry, failed delivery rollback and result limit')
