-- Enemy passives share one spatial aura clock; ordinary wave units allocate nothing.
local C=require 'game.map.thief.config'
local F=require 'game.map.thief.formula'
local T=require 'game.map.thief.talents'
local Ref=require 'game.map.thief.monster_reference'
local Skills=require 'game.map.thief.monster_skills'
local B={chests={['小宝箱']={model='305.mdx',attack=false},['奖励宝箱']={model='491.mdx',attack=true}}}
B.models={death_warning=[[Abilities\Spells\Other\Doom\DoomDeath.mdl]],death_blast=[[Abilities\Spells\Other\Incinerate\FireLordDeathExplode.mdl]],
 blink=[[Abilities\Spells\NightElf\Blink\BlinkCaster.mdl]],shield=[[Abilities\Spells\Human\Thunderclap\ThunderClapCaster.mdl]],
 spider=[[units\creeps\Spider\Spider.mdl]],corpse=[[units\creeps\Zombie\Zombie.mdl]],volley=[[Abilities\Weapons\IllidanMissile\IllidanMissile.mdl]]}
local contexts,detached,slows={},{},{}
local aura_clock,updating
local ensure,update_auras,random_number
local function alive(u)return u and not u.removed and u:is_alive()end
local function playing(s)return s and s.status=='playing' and not s.support_mode and not(game.thief and game.thief.ended)end
local function active(c)return not c.closed and alive(c.u) and playing(c.s)end
local function distance(a,b)return a:get_point():distance(b:get_point())end
local function enemy(a,b)return a and b and a~=b and not a:is_ally(b)end
local function hero(u)local p=u and u:get_owner();return p and p.hero==u end
local function building(u)return u and (u==game.thief.base or u.is_type and u:is_type('建筑'))end
local function row(name)return Ref.skills[name] or (C.plan.types['技能类型'] or {})[name] or {}end
local function vars(c)return {lv=c.level or 1,lv2=c.level or 1,['波数']=c.s.wave or 1,['攻击力']=c.u:get('攻击'),['最大生命值']=c.u:get('生命上限'),['护甲']=c.u:get('护甲')}end
local function number(c,name,field,index,default,kind)
 local d=row(name).TriggerSystemData or {};d=d[kind or 'jn1'] or d.jl or {}
 local v=d[field or 'Value'] and d[field or 'Value'][index or 1]
 return v==nil and (default or 0) or F.eval(v,vars(c),c.level or 1)
end
local function description(name)return C.clean(row(name)['提示扩展'] or '')end
local function add(u,key,n,record)
 if n==0 then return end;u:add(key,n);record[key]=(record[key] or 0)+n
end
local function undo(u,record)
 for key,n in pairs(record)do if n~=0 and not u.removed then u:add(key,-n)end end
end
local function cancel(task)
 if task.closed then return end;task.closed=true
 if task.timer then task.timer:remove()end
 if task.cleanup then task.cleanup()end
 if task.owner then task.owner[task]=nil end
end
local function later(c,ms,fn,cleanup,after_death)
 local owner
 if after_death then detached[c.s]=detached[c.s] or {};owner=detached[c.s] else owner=c.tasks end
 local task={owner=owner,cleanup=cleanup};owner[task]=true
 task.timer=game.wait(math.max(1,ms),function()
  if not task.closed and playing(c.s) and (after_death or active(c))then fn()end
  cancel(task)
 end);return task
end
local function repeating(c,ms,fn)
 local task={owner=c.tasks};c.tasks[task]=true
 task.timer=game.loop(ms,function()
  if not active(c)then B.clear(c.u);return end
  if fn()==false then cancel(task)end
 end);return task
end
local function effect(c,model,p,size,ms,after_death)
 local e=game.effect_ex{model=model,point=p,size=size or 1,time=false,immediate_remove=true}
 later(c,ms or 800,function()end,function()if not e.removed then e:remove()end end,after_death)
 return e
end
local function heal(u,n)if alive(u)then u:set('生命',math.min(u:get('生命上限'),u:get('生命')+n))end end
local function targets(u,p,r)
 local out={};local q=game.selector():in_range(p,r):is_enemy(u)
 q:add_filter(function(v)return alive(v) and enemy(u,v) and v:get_point():distance(p)<=r end)
 for _,v in q:ipairs()do out[#out+1]=v end;return out
end
local function hit(c,target,n,kind)
 if alive(target) and enemy(c.u,target)then target:damage{source=c.u,damage=n,damage_type=kind or '法术',skill=false,aoe=true,common_attack=false,thief_secondary=true,thief_tag='monster-passive'}end
end
local function stun(c,u,seconds)
 if not alive(u) or seconds<=0 then return end
 -- Native restrictions are counters; only release references this token acquired.
 local rooted=u:add_restriction('定身')~=0;local disarmed=u:add_restriction('缴械')~=0
 later(c,seconds*1000,function()end,function()
  if not u.removed then if rooted then u:remove_restriction('定身')end;if disarmed then u:remove_restriction('缴械')end end
 end)
end
local function slow_refresh(u)
 local state=slows[u];if not state then return end
 local value=0
 for c,r in pairs(state.sources)do if active(c) and r.until_at>game.clock()then value=math.max(value,r.value)else state.sources[c]=nil end end
 if not hero(u) and not u.removed then
  u:add('移动速度%',state.applied-value);u:add('攻击速度',state.applied-value)
 end
 state.applied=value
 if not next(state.sources)then slows[u]=nil end
end
local function frost(c,u,value)
 if not alive(u)then return end
 local state=slows[u] or {sources={},applied=0};slows[u]=state
 local record={value=value,until_at=game.clock()+2000};state.sources[c]=record;c.slow_targets[u]=true;slow_refresh(u)
 later(c,2000,function()end,function()
  if state.sources[c]==record then state.sources[c]=nil;slow_refresh(u)end
 end)
end
local attr={['攻击速度']='攻击速度',['暴击几率']='暴击几率',['暴击率']='暴击几率',['暴击伤害']='暴击伤害',
 ['移动速度']='移动速度',['攻击范围']='攻击距离',['攻击距离']='攻击距离',['护甲']='额外护甲',
 ['护甲加成']='护甲%',['攻击力加成']='攻击力%',['攻击加成']='攻击力%',['闪避']='闪避几率'}
local function static_attributes(c,name)
 -- Passive prefixes are authored in the same reference rows as the skill values.
 local prefix=description(name):match('^(.-)技能：') or description(name)
 for line in prefix:gmatch('[^\n]+')do
  local key,sign,value=line:match('^%s*(.-)([+-])(.+)$')
  if key then
   value=value:gsub('%%',''):gsub('「',''):gsub('」',''):gsub('“',''):gsub('”','')
   if attr[key] or key=='当前生命' or key=='当前攻击' or key=='法术减免'then
    local n=F.eval(value,vars(c),1)*(sign=='-' and -1 or 1)
    if key=='当前生命'then add(c.u,'单位生命',c.u:get('生命上限')*n/100,c.additions)
    elseif key=='当前攻击'then add(c.u,'单位攻击',c.u:get('攻击')*n/100,c.additions)
    elseif key=='法术减免'then c.magic_reduction=n
    else add(c.u,attr[key],n,c.additions)end
   end
  end
 end
end
local aura_attr={['移动速度']='移动速度',['攻击速度']='攻击速度',['护甲']='额外护甲',['护甲加成']='护甲%',
 ['攻击加成']='攻击力%',['攻击力加成']='攻击力%',['暴击几率']='暴击几率',['暴击伤害']='暴击伤害',
 ['攻击范围']='攻击距离',['最终伤害']='final',['生命恢复']='regen',['恢复生命']='regen',['每秒恢复生命']='regen',
 ['攻击恢复生命']='leech',['吸血']='leech'}
local function aura(c,name)
 local text=description(name);local body=text:match('{友军}(.-)。');if not body then return end
 local stats={};body=body:gsub('，',',')
 for key,v in body:gmatch('([^,]+)%+“(.-)”')do
  local mapped=aura_attr[key]
  -- The two healing auras use prose around their quoted percentage.
  if not mapped and key:find('恢复')then mapped='regen'end
  if not mapped and key:find('吸血')then mapped='leech'end
  if mapped then stats[mapped]=(stats[mapped]or 0)+F.eval(v,vars(c),1)end
 end
 if next(stats)then c.auras[#c.auras+1]={range=number(c,name,'Range',1,tonumber(text:match('《([%d%.]+)》'))or 0),stats=stats}end
end
local function set_aura(c,stats)
 for key,n in pairs(c.aura_stats)do if key~='final'and key~='regen'and key~='leech'then add(c.u,key,(stats[key]or 0)-n,{})end end
 for key,n in pairs(stats)do if not c.aura_stats[key]and key~='final'and key~='regen'and key~='leech'then add(c.u,key,n,{})end end
 c.aura_stats=stats
end
update_auras=function(regen)
 if updating then return end;updating=true
 local sources={};for _,c in pairs(contexts)do if active(c)and #c.auras>0 then sources[#sources+1]=c end end
 local affected={}
 for _,source in ipairs(sources)do
  -- One native enumeration per source, then share its position samples across
  -- all aura radii. Every aura still applies its own exact inclusive boundary.
  local center=source.u:get_point();local radius=0
  for _,a in ipairs(source.auras)do radius=math.max(radius,a.range)end
  local radius2=radius*radius
  local q=game.selector():in_range(center,radius)
  q:add_filter(function(u)return alive(u)and u:is_ally(source.u)end)
  for _,u in q:ipairs()do
   local p=u:get_point();local dx,dy=p[1]-center[1],p[2]-center[2];local d2=dx*dx+dy*dy
   if d2<=radius2 then
    local c=contexts[u]
    if not c then
     local state=source.s
     for _,candidate in ipairs(game.thief.states or {})do if candidate.id==u.thief_owner then state=candidate;break end end
     c=ensure(u,state,{},source.create,true)
    end
    local stats=affected[c]or {};affected[c]=stats
    for _,a in ipairs(source.auras)do
     if a.range>=0 and d2<=a.range*a.range then
      for key,n in pairs(a.stats)do stats[key]=(stats[key]or 0)+n end
     end
    end
   end
  end
 end
 for _,c in pairs(contexts)do
  if not c.closed then
   local stats=affected[c]or {};set_aura(c,stats)
   if regen and active(c)and stats.regen then heal(c.u,c.u:get('生命上限')*stats.regen/100*.5)end
  end
 end
 updating=nil
 if #sources==0 and aura_clock then aura_clock:remove();aura_clock=nil end
end
local function start_auras()
 if not aura_clock then aura_clock=game.loop(500,function()update_auras(true)end)end
 update_auras(false)
end
local function ready(c,key,seconds)
 local now=game.clock();if now<(c.cooldowns[key]or -math.huge)then return false end
 c.cooldowns[key]=now+seconds*1000;return true
end
local function common(event)return event and event.is_common_attack and event:is_common_attack()end
local function spawn(c,raw,p)
 if not c.create or not playing(c.s)then return end
 raw.thief_inherited=true;local u=c.create(c.s,raw,p)
 if u then
  -- Parent-derived numbers must remain exact even when native creation adds difficulty.
  u:set('单位生命',raw['最大生命值']);u:set('生命',u:get('生命上限'));u:set('单位攻击',raw['攻击力']);u:set('单位护甲',raw['护甲']or 0)
  u.thief_summoned=true;c.s.enemies[#c.s.enemies+1]=u
 end
 return u
end
local function offset(c,p,min,max)
 local a=T.random(c.s,360);local d=min+T.random(c.s,math.max(1,max-min))-1
 return game.point(p[1]+math.cos(a)*d,p[2]+math.sin(a)*d,p[3]or 0)
end
local function split(c)
 local n=math.floor(number(c,'精英怪-分裂小蜘蛛'));local p=c.u:get_point()
 local raw={['名字']='小蜘蛛',['最大生命值']=c.u:get('生命上限')*.1,['攻击力']=c.u:get('攻击')*.3,['护甲']=c.u:get('护甲')*.3,
  ['移动速度']=c.u:get('移动速度'),['攻击范围']=c.u:get('攻击距离')+150,['模型']=[[units\creeps\Spider\Spider.mdl]],['模型大小']=.5,['技能']=false}
 for i=1,n do later(c,i*50,function()spawn(c,raw,offset(c,p,100,350))end,nil,true)end
end
local function death(c)
 if c.closed then return end
 if playing(c.s)then
  if c.names['怪物-憎恶-自爆']then
   local p=c.u:get_point();local damage=number(c,'怪物-憎恶-自爆','Hurt')
   effect(c,[[Abilities\Spells\Other\Doom\DoomDeath.mdl]],p,2,1500,true)
   later(c,1500,function()
    effect(c,[[Abilities\Spells\Other\Incinerate\FireLordDeathExplode.mdl]],p,2,800,true)
    for _,u in ipairs(targets(c.u,p,800))do hit(c,u,damage)end
   end,nil,true)
  end
  if c.names['精英怪-分裂小蜘蛛']then split(c)end
 end
 -- Active boss skills own their death event; clearing them here could suppress self-destruction.
 B.clear(c.u,true)
end
local function incoming(c,event,data)
 if not active(c)then return end
 local source=event and event.source;local name='神殿步兵-重装盾击'
 local kind=data['类型']
 if c.names[name]and(kind=='物理'or kind=='法术')then data['伤害']=data['伤害']*(1-number(c,name,'Value',kind=='物理'and 1 or 2)/100)end
 if kind=='法术'and c.magic_reduction then data['伤害']=data['伤害']*(1-c.magic_reduction/100)end
 if c.names['精英怪-极速闪现']and common(event)and hero(source)and enemy(c.u,source)and ready(c,'blink',number(c,'精英怪-极速闪现','Cool'))then
  local p=source:get_point();c.u:set_point_mover2(offset(c,p,150,151));effect(c,[[Abilities\Spells\NightElf\Blink\BlinkCaster.mdl]],p,1,600)
  hit(c,source,number(c,'精英怪-极速闪现','Hurt'),'物理')
 end
 if c.names['精英怪-奖励怪']then
  local state=source and source:get_owner().thief
  if enemy(c.u,source)and playing(state)then
   if T.random(c.s,100)<=number(c,'精英怪-奖励怪','Odds')then
    local kind=T.random(c.s,3);local reward=kind==1 and {gold=49+T.random(c.s,451)}or kind==2 and {lumber=1}or {kills=T.random(c.s,4)}
    require('game.map.thief.rules').transact(state,reward,'奖励怪')
   end
   data['伤害']=math.min(1,data['伤害'])
  else data['伤害']=0 end
 end
 local picked=c.random or {}
 for id,damage_type in pairs({Aj35='物理',Aj36='法术'})do if picked[id]and kind==damage_type then data['伤害']=data['伤害']*(1-random_number(c,id)/100)end end
end
local function outgoing(c,event,data)
 if not active(c)then return end
 local u=c.u;local target=event and event.target;if not alive(target)or not enemy(u,target)then return end
 if common(event)then
  if c.names['精英怪-一拳超人']then data['伤害']=data['伤害']+target:get('生命')*number(c,'精英怪-一拳超人')/100 end
  if c.names['精英怪-偷家']and target==game.thief.base then data['伤害']=data['伤害']+target:get('生命上限')*number(c,'精英怪-偷家')/100 end
  local name='神殿步兵-重装盾击'
  if c.names[name]and not building(target)and data['伤害']>0 and ready(c,'shield',number(c,name,'CD'))then
   data['伤害']=data['伤害']*number(c,name,'Value',3)/100;stun(c,target,number(c,name,'Value',4))
   effect(c,[[Abilities\Spells\Human\Thunderclap\ThunderClapCaster.mdl]],u:get_point(),1,500)
  end
 end
 data['伤害']=data['伤害']*(1+(c.aura_stats.final or 0)/100)
end
local function attack(c,event)
 if not active(c)or not common(event)or not alive(event.target)or not enemy(c.u,event.target)then return end
 local target=event.target
 if c.names['怪物-冰霜巨龙-霜冻']then frost(c,target,number(c,'怪物-冰霜巨龙-霜冻'))end
 if c.names['精英怪-重击']and T.random(c.s,100)<=number(c,'精英怪-重击','Odds')then stun(c,target,1)end
 local leech=c.aura_stats.leech or 0
 if c.names['精英怪-远程吸血']then leech=leech+number(c,'精英怪-远程吸血')end
 heal(c.u,c.u:get('生命上限')*leech/100)
end
ensure=function(u,s,raw,create,force)
 if contexts[u]then return contexts[u]end
 local names={};for name in tostring(raw['技能']or ''):gmatch('[^\\]+')do names[name]=true end
 if not force and not next(names)then return end
 local c={u=u,s=s,create=create,names=names,level=1,tasks={},cooldowns={},additions={},auras={},aura_stats={},slow_targets={}}
 contexts[u]=c
 u:event_path('thief-monster-passive-in')('单位-受到伤害')(function(_,event,data)incoming(c,event,data)end)
 u:event_path('thief-monster-passive-out')('单位-造成伤害')(function(_,event,data)outgoing(c,event,data)end)
 u:event_path('thief-monster-passive-attack')('造成伤害结束-统计')(function(_,event)attack(c,event)end)
 u:event_path('thief-monster-passive-death')('单位-死亡')(function()death(c)end)
 u:event_path('thief-monster-passive-remove')('单位-移除')(function()B.clear(u)end)
 return c
end
function B.bind(u,s,raw,create)
 local c=ensure(u,s,raw,create);if not c then return end
 if c.bound then return end;c.bound=true;c.create=create;c.names={}
 for name in tostring(raw['技能']or ''):gmatch('[^\\]+')do c.names[name]=true end
 for _,name in ipairs(C.sorted(c.names))do static_attributes(c,name);aura(c,name)end
 u:set('生命',u:get('生命上限'))
 if c.names['精英怪-偷家']then
  u.thief_rush_base=true
  repeating(c,1000,function()
   for _,target in ipairs(targets(u,u:get_point(),1000))do if target~=game.thief.base and not target:has_restriction('无敌')then
    local task={owner=c.tasks};c.tasks[task]=true
    task.timer=game.mover.target{source=u,start=u:get_launch_point(),target=target,model=B.models.volley,speed=1750,skill=false,life_time=5,max_distance=5000,
     on_finish=function()
      if active(c)and alive(target)and enemy(u,target)then
       target:damage{source=u,damage=u:get('攻击'),damage_type='物理',skill=false,common_attack=true,thief_secondary=true,thief_tag='monster-passive:偷家'}
      end
      cancel(task)
     end,on_remove=function()cancel(task)end}
   end end
  end)
 end
 if c.names['精英怪-集结提升']then u.thief_assembly=true end
 if c.names['怪物-不死族巫师-召唤尸群']then
  u:event_path('thief-monster-summon')('单位-攻击抬手')(function()
   local name='怪物-不死族巫师-召唤尸群'
   if not active(c)or not ready(c,'corpses',number(c,name,'CD'))then return end
   local p=u:get_point();local n=math.floor(number(c,name));local raw_child={['名字']='丧尸',['最大生命值']=u:get('生命上限')*.075+10,
    ['攻击力']=u:get('攻击')*.25+10,['护甲']=0,['移动速度']=raw['移动速度']or 220,['模型']=[[units\creeps\Zombie\Zombie.mdl]],['技能']=false}
   for i=1,n do later(c,i*50,function()spawn(c,raw_child,offset(c,p,150,450))end)end
  end)
 end
 if #c.auras>0 then start_auras()elseif aura_clock then update_auras(false)end
 Skills.bind(u,s,raw,create)
end
local function random_row(id)return (C.plan.types['技能类型']or {})[id]or Ref.skills_by_id[id]or {}end
random_number=function(c,id,field,index,default)
 local r=random_row(id);local d=r.TriggerSystemData or {};d=d.jn1 or d.jl or {};local value=d[field or 'Value']and d[field or 'Value'][index or 1]
 return value==nil and(default or 0)or F.eval(value,vars(c),(c.random or {})[id]or 1)
end
local function random_aura(c,id)
 local text=C.clean(random_row(id)['提示扩展']or '')
 local value=text:match('“([^”]+)”')or text:match('「([^」]+)」')
 return value and F.eval(value,vars(c),c.random[id])or random_number(c,id)
end
function B.random(u,s,count)
 local c=ensure(u,s,{},nil,true)
 undo(u,c.random_additions or {});c.random_additions={};c.random={};c.preimmune=nil;c.immune_until=nil
 local pool={};for _,id in ipairs(C.sorted(C.plan.types['技能类型']))do if random_row(id)['类型']=='boss随机技能'then pool[#pool+1]=id end end
 if #pool==0 then for id,r in pairs(Ref.skills_by_id)do if r['类型']=='boss随机技能'then pool[#pool+1]=id end end;table.sort(pool)end
 for _=1,math.min(math.max(0,count or 0),#pool)do local id=table.remove(pool,T.random(s,#pool));c.random[id]=T.random(s,3)end
 u.thief_random_skills=c.random
 for _,id in ipairs(C.sorted(c.random))do
  local n=random_number(c,id)
  if id=='Aj37'then add(u,'单位护甲',u:get('护甲')*n/100,c.random_additions)
  elseif id=='Aj38'then add(u,'单位生命',u:get('生命上限')*n/100,c.random_additions);u:set('生命',u:get('生命上限'))
  elseif id=='Aj39'then add(u,'攻击速度',n,c.random_additions)
  elseif id=='Aj40'then add(u,'攻击距离',n,c.random_additions)end
 end
 u:set('生命',math.min(u:get('生命'),u:get('生命上限')))
 if not c.random_bound then
  c.random_bound=true
  u:event_path('thief-boss-random-in')('单位-即将受到伤害')(function(_,event,data)
   if not active(c)then return end
   local source=event and event.source;local d=source and distance(u,source)
   for id,near in pairs({Aj28=true,Aj29=false})do
    local range=random_number(c,id,'Range',1,near and 1200 or 600)
    if c.random[id]and hero(source)and enemy(u,source)and (near and d<=range or not near and d>range)then data['基础伤害']=data['基础伤害']*(1-random_number(c,id)/100)end
   end
   if c.random.Aj34 and source and enemy(u,source)and not c.preimmune then c.preimmune=true;c.immune_until=game.clock()+random_number(c,'Aj34')*1000 end
   if game.clock()<(c.immune_until or 0)then data['基础伤害']=0 end
  end)
  u:event_path('thief-boss-random-kill')('单位-杀死单位')(function(_,killer,victim)
   if not active(c)or not c.random.Aj32 or not hero(victim)or not enemy(u,victim)then return end
   local state=victim:get_owner().thief
   if playing(state)then local n=random_number(c,'Aj32');state.extra_revive=(state.extra_revive or 0)+n;if state.revive_left then state.revive_left=state.revive_left+n end end
  end)
 end
 if c.random_clock then cancel(c.random_clock);c.random_clock=nil end
 local elapsed=0
 if c.random.Aj30 or c.random.Aj31 or c.random.Aj33 then c.random_clock=repeating(c,1000,function()
  elapsed=elapsed+1
  for _,id in ipairs({'Aj30','Aj31','Aj33'})do
   if c.random[id]then
    local cd=random_number(c,id,'CD',1,id=='Aj33'and 15 or 30)
    if elapsed%cd==0 then
     local value=random_number(c,id)
     if id=='Aj30'then c.immune_until=game.clock()+value*1000
     elseif id=='Aj31'then for _,v in ipairs(targets(u,u:get_point(),random_number(c,id,'Range',1,1500)))do if hero(v)then stun(c,v,value)end end
     else heal(u,u:get('生命上限')*value/100)end
    end
   end
  end
 end)end
end
function B.debuffs(h)
 local out={speed=0,attack=0,armor=0,hp=0,move=0,regen=0}
 for u,c in pairs(contexts)do
  if active(c)and c.random and alive(h)and enemy(u,h)then
   local d=distance(u,h)
   for id,key in pairs({Aj24='speed',Aj25='attack',Aj26='armor',Aj27='hp'})do
    if c.random[id]and d<=random_number(c,id,'Range',1,1200)then out[key]=math.max(out[key],random_aura(c,id))end
   end
  end
 end
 local slow=slows[h]
 if slow then slow_refresh(h);slow=slows[h];if slow then out.move=slow.applied;out.speed=out.speed+slow.applied end end
 return out
end
function B.clear(u,passive_only)
 local c=contexts[u]
 if c and not c.closed then
  c.closed=true;contexts[u]=nil
  local tasks={};for task in pairs(c.tasks)do tasks[#tasks+1]=task end;for _,task in ipairs(tasks)do cancel(task)end
  for target in pairs(c.slow_targets)do local state=slows[target];if state then state.sources[c]=nil;slow_refresh(target)end end
  set_aura(c,{});undo(u,c.random_additions or {});undo(u,c.additions)
  if not u.removed then u:set('生命',math.min(u:get('生命'),u:get('生命上限')))end
  u.thief_random_skills=nil;u.thief_rush_base=nil;u.thief_assembly=nil
  update_auras(false)
 end
 if not passive_only then Skills.clear(u)end
end
function B.clear_state(s)
 local units={};for u,c in pairs(contexts)do if c.s==s then units[#units+1]=u end end
 for _,u in ipairs(units)do B.clear(u)end
 local tasks={};for task in pairs(detached[s]or {})do tasks[#tasks+1]=task end;for _,task in ipairs(tasks)do cancel(task)end;detached[s]=nil
 Skills.clear_state(s);update_auras(false)
end
function B.purge_one(u)
 if u.each_buff then for buff in u:each_buff()do if not buff.debuff and buff.remove then buff:remove();return true end end end
 if u:get('护盾')>0 then u:set('护盾',0);return true end
 local c=contexts[u]
 if c then for _,key in ipairs(C.sorted(c.additions))do local n=c.additions[key]
  if n>0 then u:add(key,-n);c.additions[key]=nil;return true end
 end end
 return false
end
return B
