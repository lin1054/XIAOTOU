-- Reference monster casts adapted to this engine. Queries are spatial, including nearby cooperators.
-- Values/damage/CD come from the checked-in reference rows, never a second balance table.
local Ref=require 'game.map.thief.monster_reference'
local F=require 'game.map.thief.formula'
local T=require 'game.map.thief.talents'
local japi=require 'jass.japi'
local S={}
S.models={
 warning=[[UI\thief\tower-range.mdx]],
 egg=[[Doodads\Terrain\Portraits\EggSack_portrait\EggSack_portrait.mdl]],
 spider=[[units\creeps\Spider\Spider.mdl]],
 lava_spider=[[units\creeps\LavaSpawn\LavaSpawn.mdl]],
 explosive_spider=[[units\creeps\Spider\Spider.mdl]],
 lava=[[Abilities\Spells\Other\Volcano\VolcanoDeath.mdl]],
 blast=[[Abilities\Spells\Other\Incinerate\FireLordDeathExplode.mdl]],
 energy=[[Abilities\Spells\Other\Monsoon\MonsoonBoltTarget.mdl]],
 hole=[[Abilities\Spells\Undead\DeathAndDecay\DeathAndDecayTarget.mdl]],
 spike=[[Abilities\Spells\Undead\Impale\ImpaleHitTarget.mdl]],
 breath=[[Abilities\Spells\Other\BreathOfFire\BreathOfFireMissile.mdl]],
 poison=[[Abilities\Weapons\PoisonSting\PoisonStingTarget.mdl]],
 charge=[[Abilities\Spells\Orc\Shockwave\ShockwaveMissile.mdl]],
 gear=[[Abilities\Spells\Orc\Bloodlust\BloodlustTarget.mdl]],
 qigong=[[Abilities\Spells\Orc\Shockwave\ShockwaveMissile.mdl]],
 meteor=[[Abilities\Spells\Demon\RainOfFire\RainOfFireTarget.mdl]],
}
local contexts=setmetatable({},{__mode='k'})
local order={'召唤蜘蛛','能量法术','无尽空洞','致命穿刺','冥火','猛撞','气功','流星雨'}
local supported={['熔岩术']=true,['自爆蜘蛛']=true,['齿轮运转']=true}
for _,name in ipairs(order)do supported[name]=true end
local function alive(u)return u and not u.removed and u:is_alive()end
local function active(c)return not c.closed and alive(c.unit) and c.state.status=='playing' and not (game.thief and game.thief.ended)end
local function point(p)return game.point(p[1],p[2],p[3]or 0)end
local function offset(p,d,a)return game.point(p[1]+math.cos(a)*d,p[2]+math.sin(a)*d,p[3]or 0)end
local function angle(p,q)return math.atan(q[2]-p[2],q[1]-p[1])end
local function distance(p,q)return math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2)end
local function building(u)return u==game.thief.base or u.is_type and u:is_type('建筑')end
local function row(name)return assert(Ref.skills[name],'Missing reference monster skill: '..name)end
local function values(c)
 local u,s=c.unit,c.state
 return {lv=c.level,lv2=c.level,['攻击力']=u:get('攻击'),['最大攻击力']=u:get('攻击'),
  ['最大生命值']=u:get('生命上限'),['护甲']=u:get('护甲'),['波数']=s.wave or 1}
end
function S.number(c,name,field,index,default)
 local trigger=row(name).TriggerSystemData or {};local data=trigger.jn1 or trigger.jl or {}
 local value=data[field]and data[field][index or 1]
 if value==nil then return default or 0 end
 return F.eval(value,values(c),c.level)
end
local function damage_type(c,name)
 local trigger=row(name).TriggerSystemData or {};local data=trigger.jn1 or trigger.jl or {}
 return data.DamType and data.DamType[1]=='物理伤害' and '物理' or '法术'
end
local function participant(c,u)
 if not alive(u)or u==c.unit then return false end
 if u==game.thief.base then return true end
 local owner=u:get_owner()
 if owner==c.state.player then return true end
 for _,s in pairs(game.thief.states or {})do
  if s.status=='playing'and s.player==owner then return true end
 end
 return false
end
local function in_lane(c,u)
 return participant(c,u)and not u:has_restriction('无敌')
end
local function targets(c,p,r)
 local out={};local q=game.selector():in_range(p,r):is_enemy(c.unit)
 q:add_filter(function(u)return in_lane(c,u) and distance(p,u:get_point())<=r end)
 for _,u in q:ipairs()do out[#out+1]=u end
 return out
end
local function hit(c,name,u,n,allow_dead)
 if (not allow_dead and not active(c))or c.state.status~='playing' or not in_lane(c,u)then return end
 u:damage{source=c.unit,damage=n or S.number(c,name,'Hurt'),damage_type=damage_type(c,name),
  skill=false,aoe=true,common_attack=false,thief_secondary=true,thief_tag='monster:'..name}
end
local function aoe(c,name,p,r,n,allow_dead)
 for _,u in ipairs(targets(c,p,r))do hit(c,name,u,n,allow_dead)end
end
local function cancel(c,task)
 if task.closed then return end;task.closed=true
 if task.timer then task.timer:remove()end
 if task.cleanup then task.cleanup()end
 c.tasks[task]=nil
end
local function later(c,ms,fn,cleanup)
 local task={cleanup=cleanup};c.tasks[task]=true
 task.timer=game.wait(math.max(1,ms),function()
  if not task.closed and active(c)then fn()end
  cancel(c,task)
 end)
 return task
end
local function loop(c,ms,fn,cleanup)
 local task={cleanup=cleanup};c.tasks[task]=true
 task.timer=game.loop(ms,function()
  if task.closed then return end
  if not active(c)then S.clear(c.unit);return end
  if fn(task)==false then cancel(c,task)end
 end)
 return task
end
local function visual(c,key,p,size,ms,follow)
 local e=game.effect_ex{model=S.models[key]or key,point=point(p),follow=follow,
  size=size or 1,high=key=='warning'and 2 or nil,time=false,static=key=='warning',immediate_remove=true}
 c.effects[e]=true
 local task=later(c,ms or 800,function()end,function()
  if not e.removed then e:remove()end;c.effects[e]=nil
 end)
 return e,task
end
local function animate(c,name)
 if c.unit.set_animation then c.unit:set_animation(name or 'spell')end
end
local function lock(c,ms)
 local u=c.unit;local deadline=game.clock()+ms
 c.busy_until=math.max(c.busy_until or 0,deadline)
 -- These APIs use reference counts; a shield/tenacity rejection returns zero.
 local rooted=u:add_restriction('定身')~=0;local disarmed=u:add_restriction('缴械')~=0
 animate(c,'spell')
 return later(c,ms,function()end,function()
  if not u.removed then
   if rooted then u:remove_restriction('定身')end
   if disarmed then u:remove_restriction('缴械')end
  end
  if c.busy_until==deadline then c.busy_until=0 end
 end)
end
local function warning(c,p,r,ms,name,finish)
 local e,task=visual(c,'warning',p,r/100,ms)
 e.thief_warning={shape='circle',radius=r,skill=name,point=point(p)}
 later(c,ms,function()cancel(c,task);finish()end)
 return e
end
-- Ground boundary markers outline the actual rectangle, not a caster-centered AOE.
local function line_warning(c,p,a,length,width,ms,name)
 local half=width/2;local count=math.max(2,math.ceil(length/500))
 for i=0,count do
  local center=offset(p,length*i/count,a)
  for _,side in ipairs({-1,1})do
   local q=offset(center,half*side,a+90)
   local e=visual(c,'warning',q,.3,ms)
   e.thief_warning={shape='line-edge',skill=name,length=length,width=width,start=point(p),angle=a}
  end
 end
end
local function rectangle(p,origin,a,length,half)
 local dx,dy=p[1]-origin[1],p[2]-origin[2]
 local along=dx*math.cos(a)+dy*math.sin(a)
 local side=-dx*math.sin(a)+dy*math.cos(a)
 return along>=0 and along<=length and math.abs(side)<=half
end
local function segment(p,a,b,r)
 local dx,dy=b[1]-a[1],b[2]-a[2];local square=dx*dx+dy*dy
 local t=square>0 and math.max(0,math.min(1,((p[1]-a[1])*dx+(p[2]-a[2])*dy)/square))or 0
 return (p[1]-a[1]-t*dx)^2+(p[2]-a[2]-t*dy)^2<=r*r
end
local function travel(c,name,start,a,length,speed,radius,key)
 local p=point(start);local moved,seen=0,{}
 local e=visual(c,key,p,1,math.ceil(length/speed*1000)+200)
 return loop(c,30,function()
  local step=math.min(length-moved,speed*.03);local q=offset(p,step,a)
  local center=game.point((p[1]+q[1])/2,(p[2]+q[2])/2)
  for _,u in ipairs(targets(c,center,radius+step/2))do
   if not seen[u]and segment(u:get_point(),p,q,radius)then seen[u]=true;hit(c,name,u)end
  end
  moved=moved+step;p=q
  if not e.removed then e:set_point(p,false,40);if e.set_facing then e:set_facing(a)end end
  return moved<length
 end,function()if not e.removed then e:remove()end end)
end
local function arc(c,destination,key,ms,finish)
 local start=point(c.unit:get_point());local target=point(destination);local elapsed=0
 local e=visual(c,key,start,1,ms+100)
 return loop(c,20,function()
  elapsed=elapsed+20;local t=math.min(1,elapsed/ms)
  local p=game.point(start[1]+(target[1]-start[1])*t,start[2]+(target[2]-start[2])*t)
  if not e.removed then e:set_point(p,false,150*(1-t)+600*4*t*(1-t))end
  if t>=1 then finish();return false end
 end,function()if not e.removed then e:remove()end end)
end
local function knock(c,u,a,n)
 if building(u)or not alive(u)then return end
 local moved=0
 loop(c,20,function()
  if not alive(u)then return false end
  local step=math.min(n-moved,50);u:set_point_mover2(offset(u:get_point(),step,a));moved=moved+step
  return moved<n
 end)
end
local function poison(c,u,n)
 local data=c.poisons[u]
 if data then data.stacks=data.stacks+1;data.until_time=game.clock()+5000;return end
 data={stacks=1,until_time=game.clock()+5000};c.poisons[u]=data
 local e=game.effect_ex{model=S.models.poison,point=u:get_point(),follow=u,time=false,immediate_remove=true}
 c.effects[e]=true
 loop(c,500,function()
  if not participant(c,u)or game.clock()>data.until_time then return false end
  hit(c,'冥火',u,n*data.stacks)
 end,function()c.poisons[u]=nil;c.effects[e]=nil;if not e.removed then e:remove()end end)
end
local casts={}
local function transform(c)
 if not active(c)or c.transformed or c.transform_pending then return end
 c.transform_pending=true
 local function begin()
  if (c.busy_until or 0)>game.clock()or c.unit.is_hard_restriction and c.unit:is_hard_restriction()then later(c,100,begin);return end
  lock(c,690);visual(c,'lava',c.unit:get_point(),2,900)
  later(c,690,function()
   c.transformed=true;c.transform_pending=false;c.unit.thief_transformed=true
   if japi.SetUnitModel then japi.SetUnitModel(c.unit.handle,S.models.lava_spider)end
   c.ready['召唤蜘蛛']=math.min(c.ready['召唤蜘蛛']or math.huge,game.clock()+1000)
  end)
 end
 begin()
end
casts['召唤蜘蛛']=function(c,target)
 local count=math.max(1,math.floor(S.number(c,'召唤蜘蛛','Value')))
 if c.transformed then count=math.floor(count*1.3)end
 lock(c,1500)
 for i=1,count do later(c,(i-1)*50+1,function()
  local p=offset(c.unit:get_point(),T.random(c.state,501)+299,T.random(c.state,360))
  local explosive=c.transformed and (T.random(c.state,100)<=30 or i%5==0)
  arc(c,p,'egg',800,function()
   later(c,200,function()
    local hp=c.unit:get('生命上限')*(.1+c.level*.02)
    local attack=c.unit:get('攻击')*(.25+c.level*.05)
    local armor=c.unit:get('护甲')*(.1+c.level*.02)
    local raw={['名字']=explosive and '自爆蜘蛛'or '小蜘蛛',['最大生命值']=hp,['攻击力']=attack,
     ['护甲']=armor,['移动速度']=explosive and 370 or 220,['模型大小']=.6,
     ['攻击范围']=150,['模型']=explosive and S.models.explosive_spider or c.transformed and S.models.lava_spider or S.models.spider,
     ['技能']=explosive and '自爆蜘蛛'or nil,['杀敌奖励']=0,['黄金奖励']=0,thief_inherited=true,thief_skill_level=c.level}
    local child=c.create(c.state,raw,p)
    if child then
     child:set('单位生命',hp);child:set('生命',hp);child:set('单位攻击',attack);child:set('单位护甲',armor)
     child.thief_summoned_by=c.unit;child.thief_skip_rewards=true
     c.summons[child]=true;c.state.enemies[#c.state.enemies+1]=child
     if alive(game.thief.base)then child:issue_order('attack',game.thief.base)end
    end
   end)
  end)
 end)end
end
casts['能量法术']=function(c,target)
 local count=math.max(1,math.floor(S.number(c,'能量法术','Value')))
 local origin=c.unit:get_point();local a=angle(origin,target:get_point())
 local p=offset(origin,290,a+29);local seed=T.random(c.state,360)
 lock(c,2100)
 for i=1,count do for j=1,5 do
  local q=offset(p,-100+j*300,i*360/count+seed)
  local radius=90+j*45;local delay=math.floor(1530*.85)+200*j
  warning(c,q,radius,delay,'能量法术',function()visual(c,'energy',q,radius/180,700);aoe(c,'能量法术',q,radius)end)
 end end
end
casts['无尽空洞']=function(c,target)
 local p=offset(c.unit:get_point(),400,angle(c.unit:get_point(),target:get_point()))
 local r=1200;local started=game.clock();local e=visual(c,'hole',p,3,10000)
 lock(c,3330)
 warning(c,p,r,10000,'无尽空洞',function()visual(c,'blast',p,4,1000);aoe(c,'无尽空洞',p,r)end)
 loop(c,50,function()
  local elapsed=game.clock()-started
  if elapsed>=10000 then return false end
  if elapsed>=500 then for _,u in ipairs(targets(c,p,r))do
   if not building(u)then local dist=distance(u:get_point(),p);u:set_point_mover2(offset(u:get_point(),math.min(18,dist),angle(u:get_point(),p)))end
  end end
 end,function()if not e.removed then e:remove()end end)
end
casts['致命穿刺']=function(c,target)
 local count=math.max(1,math.floor(S.number(c,'致命穿刺','Value')))
 local last=point(target:get_point());lock(c,1250+(count-1)*150+1000)
 for i=1,count do later(c,1250+(i-1)*150,function()
  if alive(target)then last=point(target:get_point())end
  local p=offset(last,T.random(c.state,551)+49,T.random(c.state,360))
  warning(c,p,200,1000,'致命穿刺',function()visual(c,'spike',p,1.5,700);aoe(c,'致命穿刺',p,200)end)
 end)end
end
casts['冥火']=function(c,target)
 local a=angle(c.unit:get_point(),target:get_point());local p=offset(c.unit:get_point(),240,a)
 lock(c,3470)
 for i=1,6 do for _,side in ipairs({-24,24})do visual(c,'warning',offset(p,i*500,a+side),.35,1500)end end
 for i=-24,24,8 do visual(c,'warning',offset(p,3000,a+i),.4,1500)end
 later(c,1500,function()
  local n=S.number(c,'冥火','Hurt');visual(c,'breath',p,2,900)
  for _,u in ipairs(targets(c,p,3000))do
   local delta=(angle(p,u:get_point())-a+180)%360-180
   if math.abs(delta)<=24 then hit(c,'冥火',u,n);if alive(u)then poison(c,u,n)end end
  end
 end)
end
casts['猛撞']=function(c,target)
 local origin=point(c.unit:get_point());local a=angle(origin,target:get_point())
 local count=math.max(1,math.floor(S.number(c,'猛撞','Value')));local lanes={}
 for i=1,6 do for _=1,math.ceil(count/6)do lanes[#lanes+1]=i-3 end end
 for i=1,count do
  local selected=table.remove(lanes,T.random(c.state,#lanes));local p=offset(origin,selected*350,a-90)
  later(c,(i-1)*500+1,function()
   line_warning(c,p,a,2500,700,2000,'猛撞')
   later(c,1000,function()travel(c,'猛撞',p,a,2500,1500,350,'charge')end)
  end)
 end
end
casts['气功']=function(c,target)
 local a=angle(c.unit:get_point(),target:get_point());local p=offset(c.unit:get_point(),200,a)
 lock(c,1050);line_warning(c,p,a,3250,1400,700,'气功')
 later(c,700,function()
  visual(c,'qigong',offset(p,250,a),4,800)
  local center=offset(p,1625,a)
  for _,u in ipairs(targets(c,center,1770))do
   if rectangle(u:get_point(),p,a,3250,700)then
    local push=math.min(500,distance(u:get_point(),offset(p,3300,a)))
    hit(c,'气功',u);knock(c,u,a,push)
   end
  end
 end)
end
casts['流星雨']=function(c,target)
 local count=math.max(1,math.floor(S.number(c,'流星雨','Value')));local last=point(target:get_point())
 lock(c,count*350+850)
 for i=1,count do later(c,1000+(i-1)*350,function()
  if alive(target)then last=point(target:get_point())end
  local p=offset(last,T.random(c.state,1076)+49,T.random(c.state,360))
  warning(c,p,250,1500,'流星雨',function()visual(c,'meteor',p,1.3,1000);aoe(c,'流星雨',p,250)end)
 end)end
end
local function ready(c,name)
 if game.clock()<(c.ready[name]or 0)then return false end
 -- Reference setCool(35) takes a PROC CHANCE, not a 35-second cooldown.
 if T.random(c.state,1000)>350 then return false end
 local definition=row(name);local trigger=definition.TriggerSystemData or {};local data=trigger.jn1 or {}
 local cd=definition['冷却时间']or data.CD and data.CD[1]or data.Cool and data.Cool[1]or 0
 c.ready[name]=game.clock()+math.max(0,F.eval(cd,values(c),c.level))*1000
 return true
end
local function windup(c,event)
 local target=event and event.target
 if not active(c)or not in_lane(c,target)or (c.busy_until or 0)>game.clock()then return end
 if c.unit.is_hard_restriction and c.unit:is_hard_restriction()then return end
 c.last_target=target
 if c.names['自爆蜘蛛']then c.unit:kill();return end
 -- Count every genuine windup, including one that releases another spell.
 local breath=false
 if c.names['冥火']then
  c.attacks=c.attacks+1
  if c.attacks>=math.max(1,S.number(c,'冥火','Value'))then c.attacks=0;breath=true end
 end
 if breath then
  c.cast_counts['冥火']=(c.cast_counts['冥火']or 0)+1;casts['冥火'](c,target)
 else
  for _,name in ipairs(c.order)do if name~='冥火'and ready(c,name)then
   c.cast_counts[name]=(c.cast_counts[name]or 0)+1;casts[name](c,target)
   if (c.busy_until or 0)>game.clock()then break end
  end end
 end
 if c.names['熔岩术']and c.transformed then
  local p=point(target:get_point())
  later(c,300,function()
   if alive(target)then p=point(target:get_point())end
   visual(c,'lava',p,1,700);aoe(c,'熔岩术',p,200)
  end)
 end
end
local function gear(c,event)
 if not active(c)then return end
 c.received=c.received+math.max(0,event.final_damage or event.damage or 0)
 local cap=c.unit:get('生命上限');local threshold=cap*S.number(c,'齿轮运转','Value',1)/100
 if threshold<=0 or c.received<threshold or c.unit:get('生命')<cap*.1 then return end
 c.received=0;c.gear_stacks=c.gear_stacks+1
 local speed=S.number(c,'齿轮运转','Value',2);local crit=S.number(c,'齿轮运转','Value',3)*100
 c.unit:add('攻击速度',speed);c.unit:add('暴击伤害',crit)
 visual(c,'gear',c.unit:get_point(),1,S.number(c,'齿轮运转','Time')*1000,c.unit)
 later(c,S.number(c,'齿轮运转','Time')*1000,function()end,function()
  c.gear_stacks=math.max(0,c.gear_stacks-1)
  if not c.unit.removed then c.unit:add('攻击速度',-speed);c.unit:add('暴击伤害',-crit)end
 end)
end
function S.clear(u)
 local c=contexts[u];if not c or c.closed then return end
 c.closed=true;contexts[u]=nil
 local tasks={};for task in pairs(c.tasks)do tasks[#tasks+1]=task end
 for _,task in ipairs(tasks)do cancel(c,task)end
 for e in pairs(c.effects)do if not e.removed then e:remove()end end
 for child in pairs(c.summons)do if not child.removed then child.thief_skip_rewards=true;S.clear(child);child:remove()end end
 if c.transformed and alive(u)and c.original_model and japi.SetUnitModel then japi.SetUnitModel(u.handle,c.original_model)end
 u.thief_transformed=nil;u.thief_monster_skills=nil
end
function S.clear_state(s)
 local units={};for u,c in pairs(contexts)do if c.state==s then units[#units+1]=u end end
 for _,u in ipairs(units)do S.clear(u)end
end
function S.bind(u,s,raw,create)
 S.clear(u)
 local names,cast_order={},{};local count=0
 for name in tostring(raw['技能']or ''):gmatch('[^\\]+')do if supported[name]and not names[name]then
  names[name]=true;count=count+1;if casts[name]then cast_order[#cast_order+1]=name end
 end end
 if count==0 then return end
 local c={unit=u,state=s,create=create,names=names,order=cast_order,level=math.max(1,raw.thief_skill_level or raw['技能等级']or ((s.wave or 1)>=20 and 2 or 1)),
  tasks={},effects={},summons={},poisons={},ready={},cast_counts={},attacks=0,received=0,gear_stacks=0,
  original_model=u.thief_model_resolved or u.thief_monster_model or u.thief_model_path or u.model}
 contexts[u]=c;u.thief_monster_skills=c
 u:event_path('thief-monster-skill-windup')('单位-攻击抬手')(function(_,event)windup(c,event)end)
 u:event_path('thief-monster-skill-received')('受到伤害结束-统计')(function(_,event)
  if not active(c)then return end
  if c.names['齿轮运转']then gear(c,event)end
  if c.names['熔岩术']and alive(u)and u:get('生命')<=u:get('生命上限')*.5 then transform(c)end
 end)
 u:event_path('thief-monster-skill-gear')('单位-即将造成伤害')(function(_,event,data)
  if not active(c)or not c.names['齿轮运转']or c.gear_stacks<=0 or not event:is_common_attack()then return end
  if T.random(s,1000)<=S.number(c,'齿轮运转','Odds')*10 then data['暴击']=101;event.crit_flag=true end
 end)
 u:event_path('thief-monster-skill-death')('单位-死亡')(function()
  if not c.closed and c.names['自爆蜘蛛']and s.status=='playing'then
   game.effect_ex{point=u:get_point(),model=S.models.blast,size=2,time=.8,immediate_remove=true}
   aoe(c,'自爆蜘蛛',u:get_point(),200,nil,true)
  end
  S.clear(u)
 end)
 u:event_path('thief-monster-skill-remove')('单位-移除')(function()S.clear(u)end)
 if names['熔岩术']then later(c,S.number(c,'熔岩术','Value')*1000,function()transform(c)end)end
 return c
end
return S
