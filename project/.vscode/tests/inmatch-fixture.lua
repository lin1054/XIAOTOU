package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local now,timers,units=0,{},{}
local native_gold,native_lumber=0,0
local messages,skill_uuid,fail_spawn={},0,false
local worker_fail=false
local native_math={Sin=math.sin,Cos=math.cos,Tan=math.tan,Asin=math.asin,Acos=math.acos,Atan2=math.atan}
local function noop() end
local effects,projectiles={},{}
local function effect(data)
 local e={data=data,point=data.point,facing=data.angle,high=data.high,size=data.size,speed=data.speed}
 function e:set_point(p,_,high) assert(not self.removed);self.point=p;self.high=high;self.moves=(self.moves or 0)+1 end
 function e:set_facing(facing) assert(not self.removed);self.facing=facing end
 function e:set_rotate_world(x,y,z) assert(not self.removed);self.rotation={x,y,z};self.facing=z end
 function e:set_animation(name) assert(not self.removed);self.animation=name end
 function e:set_size(size) assert(not self.removed);self.size=size end
 function e:set_speed(speed) assert(not self.removed);self.speed=speed end
 function e:setColor(r,g,b,a) assert(not self.removed);self.color={r,g,b,a} end
 function e:remove() self.removed=true end
 effects[#effects+1]=e;return e
end
local function point(x,y,z)
 return setmetatable({x,y,z or 0},{__index={get=function(p) return p[1],p[2],p[3] end,
 distance=function(p,q) return ((p[1]-q[1])^2+(p[2]-q[2])^2)^0.5 end}})
end
local function timer(interval,callback)
 local t={interval=interval,callback=callback,next=now+interval,remove=function(self) self.removed=true end}
 timers[#timers+1]=t;return t
end
local function events(obj)
 obj.events={}
 function obj:event_path() return function(name) return function(fn) self.events[name]=self.events[name] or {};table.insert(self.events[name],fn) end end end
 function obj:emit(name,...) if self.events[name] then for i=#self.events[name],1,-1 do self.events[name][i](nil,...) end end end
 obj.event_notify=obj.emit
 function obj:event_dispatch(name,...) self:emit(name,...);return false end
 return obj
end
local function unit(owner,name,pos)
 local u=events({owner=owner,name=name,pos=pos,handle={},alive=true,attr={},restrictions={},data={},native_items={},type='unit'})
 u.handle.unit=u
 function u:set(k,v) self.attr[k]=v end
 function u:add(k,v) self.attr[k]=self:get(k)+v end
 function u:add_weapon(...) return game.unit.__index.add_weapon(self,...) end
 function u:remove_weapon(...) return game.unit.__index.remove_weapon(self,...) end
 function u:get_weapon() return game.unit.__index.get_weapon(self) end
 function u:get(k)
  if k=='生命上限' then return self.attr['单位生命'] or 1 end
  if k=='护甲' then return self.attr['单位护甲'] or 0 end
  if k=='攻击' then return self.attr['单位攻击'] or 0 end
  if k=='生命恢复速度' then return self.attr['生命回复增量'] or 0 end
  if k=='魔法上限' then return 100 end
  if k=='力量' or k=='敏捷' or k=='智力' then return (self.attr['单位'..k] or 1)+(self.attr['额外'..k] or 0) end
  if k=='命中几率' then return 100 end
  return self.attr[k] or 0
 end
 function u:get_point() return self.pos end
 function u:get_launch_point() return self.pos end
 function u:get_real_size() return self.size or 1 end
 function u:get_owner() return self.owner end
 u.get_controller=u.get_owner
 function u:is_ally(other) return self.owner==other.owner or self.owner.id<=4 and other.owner.id<=4 end
 function u:get_level() return self.level or 1 end
 function u:is_alive() return self.alive and not self.removed end
 function u:remove() self.removed=true end
 function u:issue_order(order,target) self.order,self.target=order,target end
 function u:get_current_attack_target() return nil end
 function u:loop(i,fn) return timer(i,fn) end
 function u:remove_ability(id) self.removed_abilities=self.removed_abilities or {};self.removed_abilities[id]=true end
 function u:remove_restriction(k) self.restrictions[k]=nil end
 function u:has_buff() return false end
 function u:set_level(n) self.level=n;self:emit('单位-英雄升级') end
 function u:add_restriction(k) self.restrictions[k]=true end
 function u:has_restriction(k) return self.restrictions[k] end
 function u:set_attack_type(k) self.attack_type=k end
 function u:set_animation(name) self.animation=name end
 function u:set_facing(value) self.facing=value end
 function u:UI_add_hp_bar() end
 function u:set_size(v) self.size=v end
 function u:set_pathing(v) self.pathing=v end
 function u:remove_skill(name)
  for slot,skill in pairs(self.skills or {}) do if skill.name==name then skill.removed=true;self.skills[slot]=nil end end
 end
 function u:add_skill(name,kind,slot)
  skill_uuid=skill_uuid+1
  local prototype=game.skill[name]
  local data=game.data.skill[name]
  local skill=setmetatable({owner=self,uuid=skill_uuid,fresh=function() end},{__index=function(_,k) return prototype[k] or data[k] end})
  self.skills=self.skills or {};self.skills[slot or name]=skill
  return skill
 end
 function u:add_sell(name,slot) return self:add_skill(name,'英雄',slot) end
 function u:set_owner_player(player) self.owner_player=player end
 function u:set_point_mover2(p) self.pos=p end
 function u:addXp(amount) self.xp=(self.xp or 0)+amount end
 function u:revive(p) self.alive=true;self.pos=p;self:set('生命',self:get('生命上限')) end
 function u:kill()
  if not self:is_alive() then return end
  self.alive=false;self:emit('单位-死亡',self)
 end
 function u:damage(data)
  self.last_damage=data;self.damage_events=self.damage_events or {};table.insert(self.damage_events,data);data.target=self
  data.is_common_attack=function(d) return d.common_attack==true end
  if CalcDamage then data.final_damage=CalcDamage(data) else data.final_damage=data.damage end
  data.damage=data.final_damage
  self:set('生命',math.max(self:has_restriction('免死') and 1 or -math.huge,self:get('生命')-data.damage))
  if self:get('生命')<=0 then self:kill() end
  if data.source then data.source:emit('造成伤害结束-统计',data) end
 end
 units[#units+1]=u;return u
end
local p={id=1,handle=1,is_player=function() return true end,setCamera=noop,selectUnit=noop}
function p:create_unit(name,pos) return unit(self,name,pos) end
local enemy={id=6}
function enemy:create_unit(name,pos) return unit(self,name,pos) end
local function worker(owner)
 owner=owner or p
 local x,y=owner.id==1 and 976 or owner.id*250,owner.id==1 and -112 or 0
 return {worker=unit(owner,'worker',point(x,y)),shop=unit(owner,'shop',point(x,y)),general_shop=unit(owner,'general',point(owner.id==1 and 944 or x,owner.id==1 and 976 or 500)),
 timer=timer(100,noop),load_amount=1,phase='to_tree'}
end
local function hauling_start(owner)
 owner=owner or p
 owner.lumber_hauling=owner.lumber_hauling or worker(owner)
 return owner.lumber_hauling
end
local function create_hero(owner)
 owner=owner or p
 if not owner.hero then owner.hero=unit(owner,'hero'..owner.id,point(0,0));hauling_start(owner) end
 return owner.hero
end
local native={PLAYER_STATE_RESOURCE_GOLD=0,PLAYER_STATE_RESOURCE_LUMBER=1,
 SetPlayerState=function(_,key,n) if key==0 then native_gold=n else native_lumber=n end end}
for name,fn in pairs(native_math) do native[name]=fn end
native.UnitItemInSlot=function(handle,slot) local it=handle.unit.native_items[slot+1];return it and it.handle or 0 end
native.UnitHasItem=function(handle,item) for _,it in pairs(handle.unit.native_items) do if it.handle==item then return true end end;return false end
native.UnitAddItem=function(h,handle)
 local it=handle.item
 for i=1,6 do if not h.unit.native_items[i] then h.unit.native_items[i]=it;it.owner=h.unit;it.skill.owner=h.unit;return true end end
 return false
end
native.SetItemVisible=function(handle,visible) handle.visible=visible end
native.SetItemDroppable=function(handle,allowed) handle.droppable=allowed end
package.preload['jass.common']=function() return native end
package.preload['jass.storm']=function() return {load=function(path)
 local f=io.open('resource/'..path,'rb');if not f then return nil end
 local data=f:read('a');f:close();return data
end} end
package.preload['jass.japi']=function() return {SetUnitModel=function(handle,path) handle.unit.model=path end} end
package.preload['game.map.player.lumber_resource']=function()
 return {get=function() return native_lumber+(p.lumber_fraction or 0) end}
end
package.preload['game.map.player.lumber_hauling']=function() return {start=hauling_start,add_worker=function(owner) if not worker_fail then return worker(owner) end end} end
package.preload['game.map.player.hero_init']=function()return {create=create_hero}end
package.preload['ui.client.util']=function() return {send_message=function(info) messages[#messages+1]=info end} end
local selection={}
function selection:in_range(pos,r) self.pos,self.radius=pos,r;self.filters={};self.enemy_of=nil;return self end
function selection:is_enemy(u) self.enemy_of=u;return self end
function selection:add_filter(fn)self.filters[#self.filters+1]=fn;return self end
function selection:sort_nearest() return self end
function selection:ipairs()
 local found={}
 for _,u in ipairs(units) do
  local allowed=not self.enemy_of or not u:is_ally(self.enemy_of)
  for _,filter in ipairs(self.filters)do if not filter(u)then allowed=false;break end end
  if allowed and u:is_alive() and u:get_point():distance(self.pos)<=self.radius then found[#found+1]=u end
 end
 return ipairs(found)
end
game={player={[1]=p,[6]=enemy,self=p},point=point,clock=function() return now end,loop=timer,
 effect_ex=effect,instance=events({}),selector=function() return selection end,
 wait=function(ms,fn) local t;t=timer(math.max(ms,1),function() t:remove();fn() end);return t end,
 rnd={damage=function() return 99 end},
 state={ref_timer={remove=function(self) self.removed=true end}}}
game.data={skill={},item={}}
game.mover={target=function(data)
 assert(data.skill~=nil,'Projectile must provide a skill object or explicitly use skill=false, matching the real mover contract')
 projectiles[#projectiles+1]=data
 local flight
 function data:remove() self.removed=true;if flight then flight:remove() end end
 flight=timer(math.max(1,data.start:distance(data.target:get_point())/data.speed*1000),function(t)
  t:remove();if not data.removed then data:on_finish();data:remove() end
 end)
 return data
end}
table.clone=table.clone or function(t) local out={};for k,v in pairs(t) do out[k]=v end;return out end
game.unit={__index={}};game.sound={}
require('game.map.unit.weapon')
game.skill=setmetatable({},{__index=function(t,k) local proto={};rawset(t,k,proto);return proto end})
store_class={conver=function(shop) return shop end}
game.item={new=function(name)
 local item={name=name,handle={},skill={}}
 function item:spawn(target)
  self.handle.item=self
  if target.type~='unit' then self.handle.x,self.handle.y=target:get() end
  if target.type=='unit' and not fail_spawn then
   for slot=1,6 do if not target.native_items[slot] then target.native_items[slot]=self;self.owner=target;self.skill.owner=target;break end end
  end
  return self
 end
 function item:on_add_state() self.skill.owner=self.owner end
 function item:update() self.updated=(self.updated or 0)+1 end
 function item:remove()
  if self.owner then for slot,it in pairs(self.owner.native_items) do if it==self then self.owner.native_items[slot]=nil end end end
  self.removed=true
 end
 return item
end}
local mine=unit(enemy,'mine',point(2704,432));mine:set('生命',10000)
game.undead_towers={mine}
log={info=noop,warn=noop}
-- The live game uses degree-based trig. Exercise that exact module in gameplay tests.
require 'game.util.math'

local function advance(ms,step)
 local finish=now+ms
 while now<finish do now=math.min(finish,now+(step or 100));local n=#timers;for i=1,n do local t=timers[i];while not t.removed and now>=t.next do t.next=t.next+t.interval;t.callback(t) end end end
end
local function add_player(id)
 local other={id=id,handle=id,is_player=function() return true end,setCamera=noop,selectUnit=noop}
 function other:create_unit(name,pos) return unit(self,name,pos) end
 game.player[id]=other;return other
end
local function begin(M,difficulty,mode)
 M.start()
 assert(M.select_mode(difficulty or M.config.flow.match.default_difficulty,mode or 'normal'))
 return M.states[1]
end
local function play(M,difficulty,mode,talent)
 begin(M,difficulty,mode)
 for _,s in ipairs(M.states)do
  s.opening_talent.options={talent or 'thief','bag'}
  M.action(s.player,'choose_talent',s.opening_talent.token,1)
 end
 return M.states[1]
end
return {p=p,unit=unit,point=point,advance=advance,timers=timers,units=units,effects=effects,projectiles=projectiles,enemy=enemy,worker=worker,add_player=add_player,messages=messages,create_hero=create_hero,begin=begin,play=play,set_fail=function(v) fail_spawn=v end,set_worker_fail=function(v) worker_fail=v end}
