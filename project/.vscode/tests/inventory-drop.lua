local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M,1,'idle');local s=M.states[1];local I=M.interaction
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.gold=1e9;s.diamonds=1e9
local jass=require 'jass.common'
jass.UnitRemoveItem=function(h,item)
 for i,it in pairs(h.unit.native_items)do if it.handle==item then h.unit.native_items[i]=nil;it.owner=nil;it.skill.owner=nil;return end end
end
jass.SetItemPosition=function(h,x,y)h.x,h.y=x,y end
function s.hero:update_item_bar()end
assert(I.buy(s,'gem'));for i=2,6 do assert(I.give_loot(s,'loot1',1));assert(s.hero.native_items[i]==s.inventory[i].physical)end
assert(not I.give_loot(s,'loot1',1))
local it=s.inventory[1];assert(I.use_item(s,it.uid));local level=it.level;local handle=it.physical.handle
local gold,diamonds=s.gold,s.diamonds
assert(not I.drop_item(s,it.uid,{from=2,x=0,y=0}))
assert(not I.drop_item(s,it.uid,{from=1,x=0/0,y=0}))
assert(I.drop_item(s,it.uid,{from=1,x=1e6,y=1e6}));M.refresh(s)
assert(not s.hero.native_items[1] and it.carried==false and it.physical.handle==handle and it.level==level)
assert(s.gold==gold and s.diamonds==diamonds)
local hx,hy=s.hero:get_point():get();assert((handle.x-hx)^2+(handle.y-hy)^2<=40000.001)
assert(I.buy(s,'staff'),'Dropped records must not consume backpack capacity')
local replacement=s.inventory[#s.inventory];assert(s.hero.native_items[1]==replacement.physical)
assert(I.drop_item(s,replacement.uid,{from=1,x=0,y=0}))
s.hero.native_items[1]=it.physical;it.physical.owner=s.hero;M.refresh(s)
assert(it.carried and it.level==level and it.physical.handle==handle)
assert(not I.give_loot(s,'loot1',1),'Repicked item consumes capacity exactly once')
-- Passive artifact stats are removed on drop and restored exactly once on pickup.
assert(I.drop_item(s,it.uid,{from=1,x=0,y=0}))
local C=require 'game.map.thief.config';local id=M.artifact_stock_order[1]
assert(I.buy(s,id));M.refresh(s)
local artifact=s.inventory[#s.inventory];local stats={};for k,v in pairs(s.stats)do stats[k]=v end
assert(I.drop_item(s,artifact.uid,{from=1,x=0,y=0}));M.refresh(s)
assert(not s.artifact_names[C.artifacts[id].name])
s.hero.native_items[1]=artifact.physical;artifact.physical.owner=s.hero;M.refresh(s);M.refresh(s)
for k,v in pairs(stats)do assert(s.stats[k]==v,'Artifact stat drift: '..k)end
assert(s.artifact_names[C.artifacts[id].name]==1)
print('PASS: six purchases, ground drop frees slot, range/stale/NaN guards, repick preserves UID/level, no charge, artifact removal/restoration without duplication')

-- Eternal Diamond adds derived income: unloading must remove it before the next payout.
assert(I.drop_item(s,artifact.uid,{from=1,x=0,y=0}));M.refresh(s)
local eternal
for key,d in pairs(C.artifacts)do if d.name=='永恒钻石' then eternal=key end end
s.diamonds=1000;s.gold=0
local base_income=s.stats.income
local diamond
if artifact.id==eternal then
 diamond=artifact;s.hero.native_items[1]=diamond.physical;diamond.physical.owner=s.hero
else
 assert(I.buy(s,assert(eternal),true));diamond=s.inventory[#s.inventory]
end
M.refresh(s)
assert(s.diamond_income==66600 and s.stats.income==base_income+66600)
M.refresh(s);assert(s.stats.income==base_income+66600,'Repeated refresh cannot stack derived income')
H.advance(3000);assert(s.diamonds==1001,'Carried artifact grants its timed diamond')
M.action(H.p,'drop_item',diamond.uid,{from=1,x=0,y=0})
assert(s.diamond_income==0 and s.stats.income==base_income,'Drop must immediately remove derived gold income')
local diamonds=s.diamonds
local paid={};local notify=game.instance.event_notify
function game.instance:event_notify(name,data,...)
 if name=='小偷-被动收入飘字' then paid[#paid+1]=data.gold end
 return notify(self,name,data,...)
end
H.advance(6000)
assert(s.diamonds==diamonds and #paid>0,'Ground artifact cannot continue periodic diamond grants')
for _,gold_paid in ipairs(paid)do assert(gold_paid==base_income,'Ground artifact cannot continue gold payouts')end
s.hero.native_items[1]=diamond.physical;diamond.physical.owner=s.hero;M.refresh(s)
assert(s.stats.income==base_income+math.floor(s.diamonds/10)*666)
s.diamonds=2000;M.refresh(s);M.refresh(s)
assert(s.stats.income==base_income+133200,'Re-pick and balance changes replace the bonus, never stack it')
M.action(H.p,'drop_item',diamond.uid,{from=1,x=0,y=0})
assert(s.stats.income==base_income and s.diamond_income==0)
print('PASS: Eternal Diamond immediate income removal, six seconds of real payouts without residual gold/diamonds, pickup restoration and repeated refresh without stacking')
