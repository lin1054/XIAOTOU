-- Execute production fresh(), retaining native behavior for initial/ordinary skills.
local f=assert(io.open('map/script/game/map/skill/base.lua','rb'))
local source=f:read('a');f:close()
local first=assert(source:find('function mt:fresh(is_fresh_item)',1,true))
local last=assert(source:find('function mt:add_ability()',first,true))
local mt={}
assert(load(source:sub(first,last-1),'fresh','t',{mt=mt}))()
local updates,native=0,0
local owner={thief_custom_shop=true,show_fresh=function()native=native+1 end}
local s={owner=owner,update_data=function()updates=updates+1 end,is_visible=function()return true end,
 get_hotkey=function()return '' end}
for _,name in ipairs({'fresh_art','set_target','set_range','set_area','set_cost','set_hotkey'})do
 s[name]=function()native=native+1 end
end
mt.fresh(s);assert(updates==1 and native==7,'Initial slot must initialize native ability')
s.thief_product=true;native=0
for i=1,100 do mt.fresh(s) end
assert(updates==101 and native==0,'Selection and product text updates must not mutate native abilities')
owner.thief_custom_shop=false;mt.fresh(s);assert(native==7,'Other stores retain behavior')
s.thief_product=nil;owner.thief_custom_shop=true;native=0;mt.fresh(s,true)
assert(native==5,'Non-product/item refresh retains behavior')
print('PASS: real fresh() initializes slots, skips subsequent native custom-product mutations and preserves other skills')
