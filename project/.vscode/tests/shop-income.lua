package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local s=M.states[1]
local paid={};local notify=game.instance.event_notify
function game.instance:event_notify(name,data,...)
 if name=='小偷-被动收入飘字' then paid[#paid+1]=data end
 return notify(self,name,data,...)
end
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
s.stats.lumber_income=1.25;H.advance(1000)
assert(#paid==1 and paid[1].player==H.p and paid[1].shop==s.tech_shop)
assert(paid[1].gold==10 and paid[1].lumber==1.25,'Payload contains paid passive currencies at the technology shop')
s.income_period=350;s.income_accumulator=0;H.advance(350);assert(#paid==2 and paid[2].gold==10 and paid[2].lumber==1.25)
s.lumber_overdraft=true;local wood=s.lumber;H.advance(350)
assert(#paid==3 and paid[3].gold==10 and paid[3].lumber==0 and s.lumber==wood,'Converted wood is never displayed as received wood')
M.finish(true,'test');local count=#paid;H.advance(1000);assert(#paid==count,'Settlement stops income notifications')

local handler,labels,animations,expiries=nil,{},{},{}
local owner={thief={status='playing'}}
game={player={self=owner},float_font_parent={},instance={}}
function game.instance:event_path()return function(name)assert(name=='小偷-被动收入飘字');return function(fn)handler=fn end end end
class={text={}}
function class.text:builder(config)
 local label={_id=#labels+1,config=config}
 function label:bind_unit_overhead(unit,anchor)self.unit,self.anchor=unit,anchor end
 function label:update_world_position()self.updates=(self.updates or 0)+1 end
 function label:set_alpha(value)self.alpha=value end
 function label:unbind_world()self.unit=nil;self.unbound=true end
 function label:destroy()assert(self._id);self._id=nil;self.destroyed=true end
 labels[#labels+1]=label;return label
end
ui={loop=function(interval,fn)local t={interval=interval,fn=fn,remove=function(self)self.removed=true end};animations[#animations+1]=t;return t end,
 wait=function(interval,fn)local t={interval=interval,fn=fn,remove=function(self)self.removed=true end};expiries[#expiries+1]=t;return t end}
dofile('map/script/界面/预置/被动收入.lua')
local shop={is_alive=function()return true end}
handler(nil,{player={},shop=shop,gold=10,lumber=1});assert(#labels==0)
handler(nil,{player=owner,shop=shop,gold=0,lumber=0});assert(#labels==0)
handler(nil,{player=owner,shop=shop,gold=10,lumber=1.25})
local label=labels[1];assert(label.unit==shop and label.anchor=='top' and label.config.font_path==[[resource\fonts.ttf]])
assert(label.config.text=='|cffffd878+10 金币|r|n|cff7feb89+1.25 木材|r')
local t=animations[1];t.interval=750;t.fn(t);assert(label.offect_y==-56 and label.alpha==1)
expiries[1].fn();assert(label.destroyed and label.unbound and t.removed and expiries[1].removed)
expiries[1].fn()
handler(nil,{player=owner,shop=shop,gold=25,lumber=0});owner.thief.status='victory';animations[2].fn(animations[2]);assert(labels[2].destroyed)
print('PASS: actual passive income/350ms payments, conversion and settlement guards, local technology-shop gold/wood float, upward fade and complete cleanup')
