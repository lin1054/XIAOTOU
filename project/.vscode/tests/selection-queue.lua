local pending,callback={},nil
local current_unit,current_player
local selected={}
local function player(id)
 local p={id=id,handle=id}
 function p:event_notify(name,who,u,batch)
  if name=='玩家-选择单位' then
   assert(who==self and u.owner==self,'Selection leaked across players')
   selected[#selected+1]={player=self,unit=u,batch=batch}
   if self.on_selected then self.on_selected(u) end
  end
 end
 return p
end
local players={__index={}}
for i=1,16 do players[i]=player(i) end
setmetatable(players,{__call=function(_,id)return players[id] end})
local function unit(p)
 return {owner=p,get_owner=function(s)return s.owner end,event_notify=function()end}
end
local a,b,c=unit(players[1]),unit(players[2]),unit(players[1])
local jass={EVENT_PLAYER_UNIT_SELECTED=1,EVENT_PLAYER_UNIT_DESELECTED=2,
 GetTriggerUnit=function()return current_unit end,GetTriggerPlayer=function()return current_player end,
 GetTriggerEventId=function()return 1 end,TriggerRegisterPlayerUnitEvent=function()end}
package.preload['jass.common']=function()return jass end
game={player=players,unit=function(u)return u end,wait_path=function()return function(_,fn)pending[#pending+1]=fn;return {} end end}
war3={CreateTrigger=function(fn)callback=fn;return {} end};WorkAfterRequire={}
dofile('map/script/game/map/player/select.lua')
local function choose(u)current_unit=u;current_player=u.owner.id;callback() end
choose(a);choose(b);assert(#pending==2);pending[1]();pending[2]()
assert(#selected==2 and selected[1].unit==a and selected[2].unit==b)
players[1].on_selected=function(u)if u==a then choose(c) end end
choose(a);pending[3]();assert(#pending==4 and #selected==3,'Reentrant selection must queue a separate batch')
pending[4]();assert(#selected==4 and selected[4].unit==c)
choose(c);c.removed=true;pending[5]();assert(#selected==4,'Removed unit must not receive delayed selection')
players[1].on_selected=function()error('injected selection handler failure')end
choose(a);assert(not pcall(pending[6]))
players[1].on_selected=nil;choose(a);assert(#pending==7,'Failure must not leave the player queue permanently blocked');pending[7]()
print('PASS: per-player selection batches, reentrant next batch, removed-unit guard and recovery after callback failure')
