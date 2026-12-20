package.path='map/script/?.lua;'..package.path
local function noop()end
local events,queue={},{}
table.auto_free_table=function()return {}end
table.removeValue=function(t,v)for i=#t,1,-1 do if t[i]==v then table.remove(t,i)end end end
register_japi=noop
local allocated=0
util={handle_manager={create=function()return {allocate=function()allocated=allocated+1;return allocated end,free=noop}end}}
war3={order2id={},string2id=function(x)return x end}
log={debug=noop,warn=error,error=error}
game={skill_class={},instance={event_notify=noop,event_path=function()return function(name)return function(fn)events[name]=fn end end end},
 wait_path=function()return function(_,fn)queue[#queue+1]=fn end end}
local pickup=false
local jass={}
jass.CreateItem=function(id,x,y)assert(not pickup,'Creating a replacement inside native pickup corrupts inventory');return {id=id,x=x,y=y}end
jass.RemoveItem=function(h)assert(not pickup,'Removing an item inside native pickup corrupts inventory');h.removed=true end
jass.GetItemX=function(h)return h.x end;jass.GetItemY=function(h)return h.y end
jass.GetItemTypeId=function(h)return h and not h.removed and h.id or 0 end
jass.UnitItemInSlot=function(u,i)return u.slots[i+1] or 0 end
jass.SetItemPosition=function(h,x,y)h.x,h.y=x,y end
UnitItemInSlot=jass.UnitItemInSlot
package.preload['jass.common']=function()return jass end
for _,name in ipairs({'jass.japi','jass.runtime','jass.storm'})do package.preload[name]=function()return {}end end
local K=dofile(arg[1] or 'map/script/game/map/item/base.lua')
local u={type='unit',handle={slots={}},using_item={}}
u.get_point=function()return {get=function()return 10,20 end}end
u.carry_skill=function(_,skill)skill.owner=u end
u.event_dispatch=noop
u.event_notify=function(_,name,...)if events[name] then events[name](nil,...)end end
u.update_item_bar=function()end
u.find_item=function()local list={};for i=1,6 do local h=u.handle.slots[i];if h then list[#list+1]=K.all_items[h]end end;return list end
jass.UnitAddItem=function(native,h)
 assert(not pickup,'Reentrant UnitAddItem during pickup')
 for i=1,6 do if not native.slots[i] then
  native.slots[i]=h;local it=K.all_items[h];it.owner=u;pickup=true
  u:event_notify('单位-拾取物品',u,it);pickup=false;return true
 end end
 return false
end
local function flush()while #queue>0 do local batch=queue;queue={};for _,fn in ipairs(batch)do fn()end end end
local objects={}
for i=1,6 do
 local skill={set_target=noop,set_range=noop,set_area=noop,remove=function(s)s.owner=nil end}
 local it=setmetatable({name='test',skill=skill,safe_var={count=1},item_type={},max_stack=1,is_visible=true,
  update=noop,set_art=noop,get_art=noop,set_model=noop,refresh_count=noop,set_pawnable=noop,is_auto_use=function()return false end}, {__index=K})
 skill.item=it
 assert(it:spawn(u)==it);objects[i]=it
 assert(u.handle.slots[i]==it.handle,'First purchase must use slot 1; all six slots must fill sequentially')
 for j=1,i-1 do assert(it._index~=objects[j]._index)end
end
local it=objects[1];local handle,index=it.handle,it._index
u.handle.slots[1]=nil;u:event_notify('单位-丢弃物品',u,it);it:on_drop();it.owner=nil;flush()
assert(it.handle==handle and it._index==index and not it._activing and not handle.removed)
assert(jass.UnitAddItem(u.handle,handle));flush()
assert(it.handle==handle and it._index==index and it.owner==u and it._activing and u.handle.slots[1]==handle)
assert(game.item.get_total_count()==6)
print('PASS: real item spawn/pickup/drop lifecycle, sequential six slots, unique IDs, no reentrant native replacement, stable handle on ground and pickup')
