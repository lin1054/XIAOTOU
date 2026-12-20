-- 2026-11-23 九技能；任务继承同一次施法标记并随死亡/移除/结算清理。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local E=require 'game.map.thief.effects'
local A=require 'game.map.thief.auxiliary'
local T=require 'game.map.thief.talents'
local FLAME_TICK_MS=30
local STARFALL_LAND_MS=900
local L={models={
 starfall_hit=[[Abilities\Spells\NightElf\Starfall\StarfallTarget.mdl]],
 starfall_meteor=[[Abilities\Spells\Other\Volcano\VolcanoMissile.mdl]],
 chain=[[Abilities\Weapons\Bolt\BoltImpact.mdl]],
 swarm=[[Abilities\Spells\Other\BreathOfFire\BreathOfFireMissile.mdl]],
 moon=[[Abilities\Weapons\SentinelMissile\SentinelMissile.mdl]],
 fire=[[Abilities\Weapons\SearingArrow\SearingArrowMissile.mdl]],
 burn=[[Abilities\Spells\Other\BreathOfFire\BreathOfFireDamage.mdl]],
 thorns_aura=[[Abilities\Spells\NightElf\ThornsAura\ThornsAura.mdl]],
 thorns_hit=[[Abilities\Spells\NightElf\ThornsAura\ThornsAuraDamage.mdl]],
 light=[[Abilities\Spells\Human\Resurrect\ResurrectTarget.mdl]],
 holy_heal=[[67.mdx]],
 blast=[[Abilities\Spells\Other\Incinerate\FireLordDeathExplode.mdl]],
 wolf=[[units\orc\SpiritWolf\SpiritWolf.mdl]],
 wolf_birth=[[Abilities\Spells\Orc\FeralSpirit\feralspirittarget.mdl]],
 wolf_expire=[[Abilities\Spells\Orc\FeralSpirit\feralspiritdone.mdl]],
 vines=[[Abilities\Spells\NightElf\EntanglingRoots\EntanglingRootsTarget.mdl]],
}}
local function v(s,k)return s.vars[k] or 0 end
local function alive(u)return u and not u.removed and u:is_alive()end
local function active(s,id)return R.active(s) and not s.cleared and not s.support_mode and alive(s.hero) and (not id or s.skills[id])end
local function state(s)s.learning=s.learning or {tasks={},extra_trees={},burns={}};return s.learning end
local function point(p)return game.point(p[1],p[2],p[3] or 0)end
local function offset(p,d,a)return game.point(p[1]+math.cos(a)*d,p[2]+math.sin(a)*d)end
local function angle(p,q)return math.atan(q[2]-p[2],q[1]-p[1])end
local function roll(s,n)return n>0 and T.random(s,10000)<=n*100 end
local function context(s,token,fn,...)
 local old=s.cast_context;s.cast_context=token;local r=table.pack(pcall(fn,...));s.cast_context=old
 if not r[1]then error(r[2],0)end;return table.unpack(r,2,r.n)
end
local function cancel(s,t)
 if t.closed then return end;t.closed=true;if t.timer then t.timer:remove()end;if t.cleanup then t.cleanup()end;state(s).tasks[t]=nil
end
local function later(s,id,ms,fn,cleanup)
 local t={id=id,cleanup=cleanup,token=s.cast_context};state(s).tasks[t]=true
 t.timer=game.wait(math.max(1,ms),function()if not t.closed and active(s,id)then context(s,t.token,fn)end;cancel(s,t)end);return t
end
function L.radius(s,id,n)
 local name=C.skills[id].name
 return A.area(s,n)*(1+v(s,name..'范围')/100+v(s,name..'技能范围')/100)*(s.hexes['范围卷轴['..name..']'] and 1.3 or 1)
end
function L.number(s,id,field,index,default)
 local data=C.skills[id].raw.TriggerSystemData.jn1[field];return data and data[index or 1] and E.eval(s,data[index or 1]) or default or 0
end
function L.effect(s,id,key,p,size,duration)
 local e=game.effect_ex{thief_cosmetic=true,model=L.models[key] or key,point=point(p),size=size or 1,time=false,immediate_remove=true}
 later(s,id,duration or 700,function()end,function()e:remove()end);return e
end
local function can_aim_meteor(s,u)
 return alive(u) and not u:is_ally(s.hero) and not u:has_restriction('无敌') and (not u.thief_owner or u.thief_owner==s.id)
end
local function start_meteor(s,id,cast_target,center,size)
 local target,destination=cast_target,center
 local function aim()
  local attacking=s.hero:get_current_attack_target()
  if can_aim_meteor(s,attacking) then
   target=attacking
  elseif not can_aim_meteor(s,target) then
   target=cast_target
  end
  if can_aim_meteor(s,target) then destination=point(target:get_point()) end
  return destination
 end
 local distance,height,direction=360,1050,135
 local start=offset(aim(),distance,direction)
 local meteor=game.effect_ex{model=L.models.starfall_meteor,point=start,high=height,
  angle=direction+180,size=size,time=false,immediate_remove=true}
 meteor:set_animation('Birth')
 local started=game.clock()
 local task={id=id,cleanup=function()meteor:remove()end}
 state(s).tasks[task]=true
 task.timer=game.loop(30,function()
  if not active(s,id)then cancel(s,task);return end
  local progress=math.min(1,(game.clock()-started)/STARFALL_LAND_MS)
  local goal=aim()
  local p=game.point(start[1]+(goal[1]-start[1])*progress,start[2]+(goal[2]-start[2])*progress)
  meteor:set_point(p,false,height*(1-progress*progress))
 end)
 return function()
  if task.closed then return end
  local impact=aim()
  task.timer:remove()
  meteor:set_point(impact,false,0)
  meteor:set_animation('Death')
  task.timer=game.wait(1600,function()cancel(s,task)end)
  return impact
 end
end
local function attached_effect(key,u,socket)
 return game.effect_ex{model=L.models[key],follow=u,socket=socket,time=false,immediate_remove=true}
end
local function timed_attachment(s,id,key,u,socket,duration)
 local e=attached_effect(key,u,socket)
 later(s,id,duration,function()end,function()e:remove()end)
end
function L.style_wolf(s,wolf)
 require('jass.japi').SetUnitModel(wolf.handle,L.models.wolf)
 timed_attachment(s,'nature','wolf_birth',wolf,'origin',900)
end
local function targets(s,p,r,n,except)return s.learning_hooks.targets(s,p,r,n or 10000,except)end
function L.impact(s,id,u,n,kind,secondary,no_steal)
 if not active(s,id) or not alive(u) or u:has_restriction('无敌')then return end
 local steal=v(s,C.skills[id].name..'伤害偷钱');if steal>0 and not no_steal then s.learning_hooks.steal(s,u,steal)end
 if id=='blizzard' then s.stats.intelligence=s.stats.intelligence+v(s,'流星雨命中智力') end
 s.learning_hooks.hit(s,u,n,kind or '物理',id,secondary,true)
end
local function aoe(s,id,p,r,n,kind,secondary)for _,u in ipairs(targets(s,p,r))do L.impact(s,id,u,n,kind,secondary)end end
local function line(s,id,start,a,distance,width,n,step_distance,finish)
 local p=point(start);local moved=0;local seen={};local token=s.cast_context
 local e=game.effect_ex{model=L.models.swarm,point=p,angle=a,size=1,time=false,immediate_remove=true}
 local t={id=id,cleanup=function()e:remove()end};state(s).tasks[t]=true
 t.timer=game.loop(FLAME_TICK_MS,function()
  if not active(s,id)then cancel(s,t);return end
  local step=math.min(step_distance,distance-moved);local q=offset(p,step,a);local mid=game.point((p[1]+q[1])/2,(p[2]+q[2])/2)
  context(s,token,function()for _,u in ipairs(targets(s,mid,width+step/2))do
   local up=u:get_point();local dx,dy=q[1]-p[1],q[2]-p[2];local length=dx*dx+dy*dy
   local k=length>0 and math.max(0,math.min(1,((up[1]-p[1])*dx+(up[2]-p[2])*dy)/length)) or 0
   if not seen[u] and (up[1]-p[1]-dx*k)^2+(up[2]-p[2]-dy*k)^2<=width^2 then seen[u]=true;L.impact(s,id,u,n,'法术')end
  end end)
  moved=moved+step;p=q;e:set_point(p)
  if moved>=distance then cancel(s,t);if finish then context(s,token,finish,p)end end
 end)
end
local function dot(s,id,u,n,seconds,stacking)
 if not alive(u)then return end
 local d=state(s);local key=id=='fire' and id or {};d.burns[key]=d.burns[key] or {};local old=d.burns[key][u]
 if old then old.expires=game.clock()+seconds*1000;old.layers=math.min(stacking and 5 or 1,old.layers+1);old.n=n;return end
 local row={layers=1,n=n,expires=game.clock()+seconds*1000,token=s.cast_context};d.burns[key][u]=row
 local e=game.effect_ex{model=L.models.burn,point=u:get_point(),time=false,immediate_remove=true}
 local t={id=id,cleanup=function()e:remove();d.burns[key][u]=nil;if not next(d.burns[key])then d.burns[key]=nil end end};d.tasks[t]=true
 t.timer=game.loop(C.flow.skill_defaults.dot_interval*1000,function()
  if not active(s,id) or not alive(u)then cancel(s,t);return end
  e:set_point(u:get_point());context(s,row.token,function()L.impact(s,id,u,row.n*row.layers*C.flow.skill_defaults.dot_damage,id=='fire' and '物理' or '法术',true)end)
  if game.clock()>=row.expires then cancel(s,t)end
 end)
end
local function flight(s,id,u,start,model,fn)
 if not alive(u)then return end
 local token=s.cast_context;local t={id=id};state(s).tasks[t]=true
 t.cleanup=function()if t.mover and not t.mover.removed then t.mover:remove()end end
 t.mover=game.mover.target{source=s.hero,start=point(start),target=u,skill=false,model=L.models[model],speed=1700,path=true,life_time=5,max_distance=8000,
  on_finish=function()if not t.closed and active(s,id) and alive(u)then context(s,token,fn,u)end;cancel(s,t)end,on_remove=function()cancel(s,t)end}
end
local function bounce(s,id,u,start,count,n,decay,seen,split,fork_on_hit)
 if not alive(u) or count<=0 then return end
 local function hit()
  local hit_point=u:get_point()
  seen[u]=true;L.effect(s,id,id=='chain' and 'chain' or 'moon',hit_point);L.impact(s,id,u,n,id=='chain' and '法术' or '物理',split)
  if id=='moon' and not split and roll(s,v(s,'多重射击冲锋概率'))then
   local list=targets(s,u:get_point(),L.radius(s,id,1000))
   if #list>0 then for i=1,6 do bounce(s,id,list[(i-1)%#list+1],u:get_point(),1,n,0,{},true)end end
  end
  local left=count-1
  if left<=0 and not fork_on_hit then return end
  local next_target,branch_target
  for _,other in ipairs(targets(s,u:get_point(),L.radius(s,id,1000)))do
   if not seen[other]then
    if next_target then branch_target=other;break end
    next_target=other
    if not fork_on_hit then break end
   end
  end
  if left>0 and next_target then
   later(s,id,100,function()bounce(s,id,next_target,u:get_point(),left,n*(1-decay),decay,seen)end)
  elseif left>0 and v(s,id=='chain' and '叉状闪电收束' or '多重射击贯穿')>0 then
   local total=0;for k=1,left do total=total+n*(1-decay)^k end
   L.effect(s,id,id=='chain' and 'chain' or 'blast',u:get_point(),id=='chain' and 1.5 or 1)
   L.impact(s,id,u,total,id=='chain' and '法术' or '物理',true)
  end
  if fork_on_hit and active(s,id)then
   branch_target=branch_target or next_target
   bounce(s,id,branch_target or u,branch_target and hit_point or start,count,n,decay,{})
  end
 end
 if id=='chain'then
  if game.lightning then local b=game.lightning('FORK',start,u:get_point(),60,60);if b then later(s,id,300,function()end,function()b:remove()end)end end;hit()
 else flight(s,id,u,start,'moon',hit)end
end
local function fire_arrow(s,u,n)
 flight(s,'fire',u,s.hero:get_launch_point(),'fire',function()
  L.impact(s,'fire',u,n,'物理');if v(s,'急速射击灼烧')>0 then dot(s,'fire',u,n,2,v(s,'急速射击叠加灼烧')>0)end
 end)
end
function L.arrow(s,u)return fire_arrow(s,u,L.number(s,'fire','Hurt'))end
local function wolf_damage(s,u,vines)
 if not alive(u)then return end
 if vines then L.effect(s,'nature','vines',u:get_point()) end
 L.impact(s,'nature',u,L.number(s,'nature','Hurt'),'物理')
end
local function cast(s,id,target)
 local h=s.hero;local center=target and point(target:get_point()) or point(h:get_point());local n=L.number(s,id,'Hurt');local level=s.skill_levels[id] or 1
 if s.learning_hooks.on_cast then s.learning_hooks.on_cast(s,id)end
 if id=='blizzard'then
  local waves=math.floor(L.number(s,id,'Value'));local r=L.radius(s,id,L.number(s,id,'Range'))
  for wave=1,waves do later(s,id,(wave-1)*700+1,function()
   local giant=wave==waves and v(s,'流星雨陨星')>0;local radius=r*(giant and 2 or 1);local damage=n*(giant and 3 or 1)
   local size=radius/300
   local land_meteor
   if giant then
    land_meteor=start_meteor(s,id,target,center,size)
   else
    local side_distance=radius*.55
    local side_angle=(wave-1)*60
    L.effect(s,id,'starfall_hit',center,size,1000)
    L.effect(s,id,'starfall_hit',offset(center,side_distance,side_angle),size*.7,1000)
    L.effect(s,id,'starfall_hit',offset(center,side_distance,side_angle+180),size*.7,1000)
   end
   later(s,id,STARFALL_LAND_MS,function()
    local impact=land_meteor and land_meteor() or center
    for _,u in ipairs(targets(s,impact,radius))do
     if v(s,'流星雨火焰雨')>0 then dot(s,id,u,damage,v(s,'流星雨不灭')>0 and 4 or 2)else L.impact(s,id,u,damage,'法术')end
    end
   end)
  end)end
 elseif id=='chain'then
  local list=targets(s,center,L.radius(s,id,1000))
  if #list==0 then return end
  local origin=h:get_point()
  local count,decay=L.number(s,id,'Value'),L.number(s,id,'Value',2)/100
  local fork_on_hit=v(s,'叉状闪电分裂')>0
  for i=1,2 do
   bounce(s,id,list[(i-1)%#list+1],origin,count,n,decay,{},nil,fork_on_hit)
  end
 elseif id=='swarm'then
  local count=L.number(s,id,'Value')
  local origin=point(h:get_point())
  local facing=angle(origin,center)
  local distance=L.radius(s,id,L.number(s,id,'Range'))
  local width=L.radius(s,id,300+25*level)
  local step_distance=L.number(s,id,'Speed')*FLAME_TICK_MS/1000
  for i=1,count do
   local a=facing+(count>1 and (i-1)/(count-1)*90-45 or 0)
   line(s,id,origin,a,distance,width,n,step_distance,function(p)
    if v(s,'火焰吐息往返')>0 then
     local return_damage=n*(v(s,'火焰吐息返程双倍')>0 and 2 or 1)
     line(s,id,p,a+180,distance,width,return_damage,step_distance)
    end
    for j=1,v(s,'火焰吐息终点分裂') do
     line(s,id,p,a+j*60,500,width/2,n*.5,step_distance)
    end
   end)
   if v(s,'火焰吐息燎原')>0 then
    for k=1,math.ceil(distance/200) do
     local d=math.min(distance,k*200)
     local p=offset(origin,d,a)
     local arrive_ms=math.ceil(d/step_distance)*FLAME_TICK_MS
     later(s,id,arrive_ms,function()
      L.effect(s,id,'burn',p,1,2000)
      for tick=1,2 do
       later(s,id,tick*1000,function()
        aoe(s,id,p,200,n*C.flow.skill_defaults.dot_damage,'法术',true)
       end)
      end
     end)
    end
   end
  end
 elseif id=='moon'then
  local next_target=targets(s,center,L.radius(s,id,1000),1,target)[1]
  if next_target then bounce(s,id,next_target,center,L.number(s,id,'Value'),n,L.number(s,id,'Value',2)/100,target and {[target]=true} or {})end
 elseif id=='fire'then
  local count=math.floor(L.number(s,id,'Value',2));local barrage=v(s,'急速射击弹幕')>0
  if barrage then s.barrage_until=math.max(s.barrage_until or 0,game.clock()+count*100+100);if game.thief.refresh then game.thief.refresh(s)end end
  for i=1,count do
   later(s,id,(i-1)*100+1,function()
    for _,u in ipairs(targets(s,h:get_point(),h:get('攻击距离'),math.huge)) do fire_arrow(s,u,n) end
   end)
  end
  if barrage then later(s,id,count*100+101,function()if game.thief.refresh then game.thief.refresh(s)end end)end
 elseif id=='light'then
  center=point(h:get_point());local r=L.radius(s,id,L.number(s,id,'Range'));local overflow=0;L.effect(s,id,'light',center,r/280)
  if v(s,'神圣新星友军回血')>0 then
   L.effect(s,id,'holy_heal',center,1,1000);local seen={}
   for _,other in ipairs(game.thief.states)do if alive(other.hero) and other.hero:get_point():distance(center)<=r then
    seen[other.hero]=true;local heal=other.hero:get('生命上限')*.02;overflow=overflow+math.max(0,heal-other.hero:get('生命上限')+other.hero:get('生命'));A.heal(other,heal)
   end end
   for _,u in ipairs(s.learning_hooks.allies(s,center,r))do if not seen[u]then local heal=u:get('生命上限')*.02;overflow=overflow+math.max(0,heal-u:get('生命上限')+u:get('生命'));u:set('生命',math.min(u:get('生命上限'),u:get('生命')+heal))end end
  end
  for _,u in ipairs(targets(s,center,r))do if v(s,'神圣新星圣域')>0 then require('game.map.thief.monsters').purge_one(u)end;L.impact(s,id,u,n+overflow*v(s,'神圣新星溢出转伤')/100,'法术')end
 elseif id=='nature'then
  local groups={s.summons or {}};for _,g in ipairs(state(s).extra_trees)do groups[#groups+1]=g end
  for _,g in ipairs(groups)do
   for _,wolf in ipairs(g)do
    if alive(wolf)then
     wolf:set('单位护甲',h:get('护甲')*v(s,'幽灵狼继承护甲')/100)
     local victims=targets(s,h:get_point(),L.radius(s,id,1000),L.number(s,id,'Value'))
     if #victims>0 then
      wolf:set_facing(angle(wolf:get_point(),victims[1]:get_point()),true)
      wolf:set_animation('attack')
     end
     for _,u in ipairs(victims)do wolf_damage(s,u) end
    end
   end
  end
 end
end
function L.cast(s,id,target)if active(s,id)then return context(s,{},cast,s,id,target)end end
function L.combo(s,target)
 if not active(s,'fire')then return end;s.fire_attacks=(s.fire_attacks or 0)+1
 if s.fire_attacks>=math.ceil(L.number(s,'fire','Value'))then s.fire_attacks=0;L.cast(s,'fire',target)end
end
function L.attack(s,target,is_multi,from_moon)
 if not active(s)then return end
 if s.skills.moon and not is_multi and not from_moon then L.cast(s,'moon',target)end
 if s.skills.nature and not from_moon then
  if v(s,'幽灵狼攻击藤蔓')>0 then context(s,{},wolf_damage,s,target,true)end
  if not is_multi and v(s,'幽灵狼狼群概率')>0 and roll(s,C.flow.skill_defaults.wolf_chance)then later(s,'nature',1,function()
   local wolf=s.player:create_unit('搬运农民',s.hero:get_point(),0);if not wolf then return end
   L.style_wolf(s,wolf);wolf.XLS_data={name='临时幽灵狼'};wolf:add_restriction('无敌');wolf:add_restriction('缴械')
   local group={wolf};state(s).extra_trees[#state(s).extra_trees+1]=group
   later(s,'nature',C.flow.skill_defaults.wolf_seconds*1000,function()
    if alive(wolf) then L.effect(s,'nature','wolf_expire',wolf:get_point(),1,900) end
   end,function()wolf:remove();for i,g in ipairs(state(s).extra_trees)do if g==group then table.remove(state(s).extra_trees,i);break end end end)
  end)end
 end
 if not is_multi then L.combo(s,target)end
end
function L.incoming(s,event)
 if not active(s) or not event:is_common_attack()then return end;local u=event.source
 if s.skills.nature and v(s,'幽灵狼攻击藤蔓')>0 then context(s,{},wolf_damage,s,u,true)end
 if not s.skills.spikes then return end
 context(s,{},function()
  if alive(u) and not u:has_restriction('无敌') then timed_attachment(s,'spikes','thorns_hit',u,'head',500) end
  for _=1,1+v(s,'荆棘光环反弹次数')do L.impact(s,'spikes',u,L.number(s,'spikes','Hurt'),'物理',true)end
  if v(s,'荆棘光环穿刺')>0 then local required=v(s,'荆棘光环穿刺减半')>0 and 25 or 50;s.spike_count=(s.spike_count or 0)+1
   if s.spike_count>=required then s.spike_count=0;local r=L.radius(s,'spikes',900*(1+v(s,'荆棘光环穿刺范围')/100));L.effect(s,'spikes','thorns_hit',s.hero:get_point(),2*r/900);aoe(s,'spikes',s.hero:get_point(),r,L.number(s,'spikes','Hurt'),'物理',true)end
  end
 end)
end
function L.healed(s,amount)
 if not active(s,'light') or v(s,'神圣新星治疗减冷却')<=0 or amount<=0 then return end
 local step=s.hero:get('生命上限')*.1;local total=(s.holy_healed or 0)+amount;local n=math.floor(total/step);s.holy_healed=total-n*step
 if n>0 and s.cooldowns.light then s.cooldowns.light=math.max(game.clock()/1000,s.cooldowns.light-n)end
end
function L.cycle(s)
 if not active(s)then return end;local now=game.clock()/1000
 for _,id in ipairs({'blizzard','chain','swarm','light','nature'})do if s.skills[id] and now>=(s.cooldowns[id] or 0)then
  local target=targets(s,s.hero:get_point(),L.radius(s,id,1800),1)[1]
  if target or id=='light' or id=='nature'then s.learning_hooks.begin_cooldown(s,id);L.cast(s,id,target)end
 end end
end
function L.clear(s)
 local d=s.learning;if not d then return end;local tasks={};for t in pairs(d.tasks)do tasks[#tasks+1]=t end;for _,t in ipairs(tasks)do cancel(s,t)end
 if d.thorns_aura then d.thorns_aura:remove();d.thorns_aura=nil end
 for _,u in ipairs(s.summons or {})do if not u.removed then u:remove()end end;s.summons={};d.extra_trees={};d.burns={};s.fire_attacks=0;s.spike_count=0;s.barrage_until=nil
end
function L.sync(s,hooks)
 s.learning_hooks=hooks or s.learning_hooks;if not active(s)then L.clear(s);return end
 local d=state(s)
 if s.skills.spikes then
  if not d.thorns_aura or d.thorns_aura.removed then d.thorns_aura=attached_effect('thorns_aura',s.hero,'origin') end
 elseif d.thorns_aura then d.thorns_aura:remove();d.thorns_aura=nil end
 local discard={};for t in pairs(d.tasks)do if not active(s,t.id)then discard[#discard+1]=t end end;for _,t in ipairs(discard)do cancel(s,t)end
end
function L.critical()end
function L.empower()end
function L.missile_blast()end
return L
