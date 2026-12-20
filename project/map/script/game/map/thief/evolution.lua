-- 对照用户参考“进化技能.lua”；只使用本工程 XLS 和战斗接口，不依赖参考工程运行时。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local E=require 'game.map.thief.effects'
local A=require 'game.map.thief.auxiliary'
local storm=require 'jass.storm'
local V={}
local function context(s,token,fn,...)
 local old=s.cast_context;s.cast_context=token;local result=table.pack(pcall(fn,...));s.cast_context=old
 if not result[1]then error(result[2],0)end;return table.unpack(result,2,result.n)
end
local aura_units=setmetatable({},{__mode='k'})
V.models={punch=[[Abilities\Weapons\Axe\AxeMissile.mdl]],hand=[[Objects\InventoryItems\PotofGold\PotofGold.mdl]],
 star=[[Abilities\Spells\NightElf\Starfall\StarfallTarget.mdl]],shadow=[[Abilities\Spells\NightElf\Blink\BlinkTarget.mdl]],
 dragon=[[units\undead\FrostWyrm\FrostWyrm.mdl]],frost=[[Abilities\Spells\Other\FrostDamage\FrostDamage.mdl]],
 wave=[[Abilities\Spells\Orc\Shockwave\ShockwaveMissile.mdl]],fire=[[Abilities\Weapons\LordofFlameMissile\LordofFlameMissile.mdl]],
 tranquil=[[Abilities\Spells\NightElf\Tranquility\Tranquility.mdl]],aura=[[Abilities\Spells\Human\DevotionAura\DevotionAura.mdl]],
 brilliance=[[Abilities\Spells\Human\Brilliance\Brilliance.mdl]],rocket=[[Abilities\Spells\Other\TinkerRocket\TinkerRocketMissile.mdl]],
 blast=[[Abilities\Spells\Other\Incinerate\FireLordDeathExplode.mdl]],burn=[[Abilities\Spells\Other\BreathOfFire\BreathOfFireDamage.mdl]]}
for key,path in pairs({punch='3ce1c87c35d8d0c2.mdx',hand='ac7cd336130bb500b6ac8c913be68baa.mdx',star='TX-bhlx11.mdx',dragon='block_2306_FrostWyrm.mdx',shadow='0 (353).mdx'}) do
 if storm.load(path) then V.models[key]=path end
end
local function alive(u)return u and not u.removed and u:is_alive()end
local function active(s,id)return R.active(s) and not s.support_mode and alive(s.hero) and (not id or s.heroes[id])end
local function state(s)s.evolution=s.evolution or {tasks={},visuals={},known={}};return s.evolution end
local function point(p)return game.point(p[1],p[2],p[3] or 0)end
local function offset(p,d,a)return game.point(p[1]+math.cos(a)*d,p[2]+math.sin(a)*d,p[3] or 0)end
local function angle(p,q)return math.atan(q[2]-p[2],q[1]-p[1])end
function V.number(s,id,field,index,group,default)
 local raw=C.heroes[id].raw.TriggerSystemData[group or 'jn1']
 local values=raw and raw[field];local n=values and values[index or 1]
 return n~=nil and E.eval(s,n) or default or 0
end
function V.radius(s,id,n)
 local name=C.heroes[id].ability
 return A.area(s,n)*(1+((s.vars[name..'范围'] or 0)+(s.vars[name..'技能范围'] or 0))/100)
  *(s.hexes['范围卷轴['..name..']'] and 1.3 or 1)
end
local function hooks(s)return assert(s.evolution_hooks,'Evolution hooks missing')end
local function targets(s,p,r,n)return hooks(s).targets(s,p,r,n or 2048)end
local function cancel(s,task)
 if task.closed then return end;task.closed=true
 if task.timer then task.timer:remove()end
 if task.cleanup then task.cleanup()end
 state(s).tasks[task]=nil
end
local function later(s,id,ms,fn,cleanup)
 local task={id=id,cleanup=cleanup,token=s.cast_context};state(s).tasks[task]=true
 task.timer=game.wait(math.max(1,ms),function()if not task.closed and active(s,id) then context(s,task.token,fn)end;cancel(s,task)end)
 return task
end
local function effect(s,id,key,p,size,ms)
 local e=game.effect_ex{thief_cosmetic=true,point=point(p),model=V.models[key] or key,size=size or 1,time=false,immediate_remove=true}
 later(s,id,ms or 700,function()end,function()e:remove()end);return e
end
local function hit(s,id,u,tag,n,kind)
 if not active(s,id) or not alive(u) or u:has_restriction('无敌') then return end
 hooks(s).hit(s,u,n or V.number(s,id,'Hurt'),kind or '物理',tag,true)
end
-- DamType is a text field, not a numeric expression.
local function damage(s,id,u,tag,n)
 local data=C.heroes[id].raw.TriggerSystemData
 local group=data.jn1;local kind=group.DamType and group.DamType[1]=='法术伤害' and '法术' or '物理'
 hit(s,id,u,tag,n or V.number(s,id,'Hurt',1,id=='AB01' and 'jn2' or nil),kind)
end
local function segment(p,a,b,r)
 local dx,dy=b[1]-a[1],b[2]-a[2];local length=dx*dx+dy*dy
 local t=length>0 and math.max(0,math.min(1,((p[1]-a[1])*dx+(p[2]-a[2])*dy)/length))or 0
 return (p[1]-a[1]-dx*t)^2+(p[2]-a[2]-dy*t)^2<=r*r,t
end
-- 扫描运动线段而非只检测终点，避免高速投射物漏判；每枚每个目标只命中一次。
local function line(s,id,start,a,distance,speed,width,key,on_hit,stop,size)
 local p=point(start);local moved=0;local seen={};local token=s.cast_context or {}
 local e=game.effect_ex{point=p,model=V.models[key] or key,size=size or 1,high=50,angle=a,time=false,immediate_remove=true}
 local task={id=id,cleanup=function()e:remove()end};state(s).tasks[task]=true
 task.timer=game.loop(30,function()
  if not active(s,id)then cancel(s,task);return end
  local step=math.min(distance-moved,speed*.03);local q=offset(p,step,a);local center=game.point((p[1]+q[1])/2,(p[2]+q[2])/2)
  local collisions={}
  for _,u in ipairs(targets(s,center,width+step*.5))do
   local inside,t=segment(u:get_point(),p,q,width)
   if not seen[u] and inside then collisions[#collisions+1]={unit=u,t=t}end
  end
  table.sort(collisions,function(x,y)return x.t<y.t end)
  for _,collision in ipairs(collisions)do
   local u=collision.unit;seen[u]=true;context(s,token,on_hit,u)
   if stop and not u.thief_test_dummy then cancel(s,task);return end
  end
  moved=moved+step;p=q;e:set_point(p,false,50)
  if moved>=distance then cancel(s,task)end
 end)
 return task
end
-- 固定时间曲线：火球追踪目标，火箭追踪已捕获的落点。
local function arc(s,id,destination,key,duration,a,on_finish,size)
 local token=s.cast_context;local start=point(s.hero:get_point());local elapsed=0
 local target=destination.get_point and destination or nil
 local finish=target and point(target:get_point())or point(destination)
 local bend=offset(start,200,a or angle(start,finish))
 local e=game.effect_ex{point=start,model=V.models[key],high=75,size=size or 1,time=false,immediate_remove=true}
 local task={id=id,cleanup=function()e:remove()end};state(s).tasks[task]=true
 task.timer=game.loop(20,function()
  if not active(s,id)or target and not alive(target)then cancel(s,task);return end
  if target then finish=point(target:get_point())end
  elapsed=elapsed+20;local t=math.min(1,elapsed/(duration*1000));local k=1-t
  local p=game.point(k*k*start[1]+2*k*t*bend[1]+t*t*finish[1],k*k*start[2]+2*k*t*bend[2]+t*t*finish[2])
  local z=k*75+4*t*k*(key=='rocket' and 300 or 150)
  e:set_facing(angle(e.point or start,p));e:set_point(p,false,z)
  if t>=1 then cancel(s,task);if active(s,id)then context(s,token,on_finish,target,finish)end end
 end)
 return task
end
function V.punch(s,target)
 if not active(s,'AB03')or not alive(target)then return false end
 local h=s.hero;local count=math.max(1,math.floor(require('game.map.thief.auxiliary').multishot(s)))
 local radius=V.number(s,'AB03','Range');local n=h:get('攻击')*V.number(s,'AB03','Value')
 local duration=math.max(.06,h:get('攻击间隔')/(1+math.max(-90,h:get('攻击速度'))/100))
 local elapsed=0;local blades={};local seen={};local token={}
 for i=1,count do blades[i]=game.effect_ex{point=h:get_point(),model='947.mdx',size=.5,time=false,immediate_remove=true};seen[i]={}end
 local task={id='AB03',cleanup=function()for _,e in ipairs(blades)do e:remove()end end};state(s).tasks[task]=true
 hooks(s).attack(s,target,false,nil,true)
 task.timer=game.loop(30,function()
  if not active(s,'AB03')then cancel(s,task);return end
  local previous=elapsed/duration*360;elapsed=math.min(duration,elapsed+.03);local phase=elapsed/duration*360
  for i,e in ipairs(blades)do local a=phase+(i-1)*360/count;e:set_point(offset(h:get_point(),radius,a));e:set_facing(a+90)
   for _,u in ipairs(targets(s,h:get_point(),radius))do
    local bearing=(angle(h:get_point(),u:get_point())-(previous+(i-1)*360/count))%360
    if not seen[i][u] and bearing<=phase-previous then seen[i][u]=true;hooks(s).steal(s,u,1,'attack')
     u:damage{source=h,damage=n,damage_type=s.conversion or '物理',skill=false,common_attack=true,thief_tag='hero_spin',thief_spin=true,thief_punch_primary=true,thief_cast=token}
    end
   end
  end
  if elapsed>=duration then cancel(s,task)end
 end);return true
end
local function slow(s,u)
 if not alive(u)then return end
 local data=state(s);data.slows=data.slows or {}
 local old=data.slows[u]
 if old then old.expires=game.clock()+C.flow.skill_defaults.frost_slow_seconds*1000;return end
 local row={move=math.max(0,u:get('移动速度'))*.42,speed=0,expires=game.clock()+C.flow.skill_defaults.frost_slow_seconds*1000}
 data.slows[u]=row;u:add('移动速度',-row.move);u:add('攻击速度',-row.speed)
 local e=game.effect_ex{point=u:get_point(),model=V.models.frost,time=false,immediate_remove=true}
 local task={id='AB09'};data.tasks[task]=true
 task.cleanup=function()
  if not u.removed then u:add('移动速度',row.move);u:add('攻击速度',row.speed)end
  e:remove();data.slows[u]=nil
 end
 task.timer=game.loop(100,function()
  if not active(s,'AB09')or not alive(u)or game.clock()>=row.expires then cancel(s,task)
  else e:set_point(u:get_point())end
 end)
end
function V.dragon(s,target)
 if not active(s,'AB09')or not alive(target)then return end
 if hooks(s).roll(s,V.number(s,'AB09','Odds',1,'jn2'))then
  local n=V.number(s,'AB09','Hurt');line(s,'AB09',s.hero:get_point(),angle(s.hero:get_point(),target:get_point()),1500,2400,230,'dragon',function(u)damage(s,'AB09',u,'hero_ice',n);slow(s,u)end,false,.54)
 end
end
function V.incoming(s,event)
 if not active(s,'AB10')or not event:is_common_attack()or not alive(event.source)or not hooks(s).roll(s,V.number(s,'AB10','Odds'))then return end
 local n=V.number(s,'AB10','Hurt');local count=hooks(s).roll(s,V.number(s,'AB10','Split'))and V.number(s,'AB10','Split',2) or 1
 local a=angle(s.hero:get_point(),event.source:get_point())
 for i=1,count do line(s,'AB10',s.hero:get_point(),a+(i-1)*360/count,V.radius(s,'AB10',1500),2500,256,'wave',function(u)
  damage(s,'AB10',u,'hero_wave',n)
 end,false,1.5)end
end
function V.dodge(s,event)
 if active(s,'AB08')then
  for _,u in ipairs(targets(s,s.hero:get_point(),V.number(s,'AB08','Range')))do effect(s,'AB08','shadow',u:get_point());damage(s,'AB08',u,'hero_dodge')end
 end
end
function V.cast(s,id)
 if id=='AB14'or not active(s,'AB14')then return end
 local now=game.clock()/1000;if now<(s.fireball_at or 0)then return end
 hooks(s).begin_cooldown(s,'AB14',math.max(C.cooldown_min.AB14,A.interval(s,V.number(s,'AB14','Cool'))),'fireball_at')
 local list=targets(s,s.hero:get_point(),V.radius(s,'AB14',1000),6)
 if #list==0 then return end
 local n=V.number(s,'AB14','Hurt')
 local token={};for i=1,6 do local u=list[(i-1)%#list+1];context(s,token,arc,s,'AB14',u,'fire',.5,(i-1)*60,function(target)damage(s,'AB14',target,'hero_fire',n)end)end
end
local function rockets(s,target)
 local required=math.max(1,math.floor(V.number(s,'AB17','Value')))
 s.rocket_count=(s.rocket_count or 0)+1;if s.rocket_count<required then return end;s.rocket_count=0
 local list=targets(s,s.hero:get_point(),V.radius(s,'AB17',s.hero:get('攻击距离')+500));local points={};local present={}
 for _,u in ipairs(list)do points[#points+1]=point(u:get_point());present[u]=true end
 if alive(target)and not target:has_restriction('无敌')and not present[target]then points[#points+1]=point(target:get_point())end
 if #points==0 then return end
 local count=math.max(4,#points);local n=V.number(s,'AB17','Hurt')
 for i=1,count*2 do local p=points[(i-1)%count%#points+1]
  later(s,'AB17',i*30,function()arc(s,'AB17',p,'rocket',.6,nil,function(_,landing)
   local radius=V.radius(s,'AB17',250);effect(s,'AB17','blast',landing,radius/250)
   for _,u in ipairs(targets(s,landing,radius))do damage(s,'AB17',u,'hero_rocket',n)end
  end)end)
 end
 V.cast(s,'AB17')
end
function V.attack(s,target,is_multi,combo)
 if not active(s)then return end
 if not is_multi and not combo then
  if s.heroes.AB09 then V.dragon(s,target)end
 end
 if s.heroes.AB17 and not is_multi then context(s,{},rockets,s,target)end
 if s.heroes.AB18 and not is_multi and not combo then
  s.fan_count=(s.fan_count or 0)+1
  if s.fan_count>=9 then s.fan_count=0;local token={}
   context(s,token,function()
    local seen={};local origin=point(s.hero:get_point())
    for i=1,14 do line(s,'AB18',origin,(i-1)*360/14,520,1700,84,[[Abilities\Weapons\WardenMissile\WardenMissile.mdl]],function(u)
     if not seen[u] and u:get_point():distance(origin)<=520 then seen[u]=true;damage(s,'AB18',u,'hero_fan')end
    end,false,.7)end
   end);V.cast(s,'AB18')
  end
 end
end
-- Debuffs have source-owned expiry; armor/slow restore once on refresh, death or clear.
local function debuff(s,id,u)
 if not alive(u)then return end
 local d=state(s);d.debuffs=d.debuffs or {};d.debuffs[u]=d.debuffs[u] or {}
 local old=d.debuffs[u][id]
 if old then old.expires=game.clock()+V.number(s,id,'Time')*1000;return end
 local row={expires=game.clock()+V.number(s,id,'Time')*1000};d.debuffs[u][id]=row
 u.thief_evolution_debuffs=u.thief_evolution_debuffs or {};u.thief_evolution_debuffs[row]={kind=id=='AB06' and '法术' or '物理',bonus=V.number(s,id,'Value',id=='AB06' and 1 or 2)}
 row.armor=id=='AB07' and math.max(0,u:get('护甲'))*V.number(s,id,'Value')/100 or 0
 row.move=id=='AB06' and math.max(0,u:get('移动速度'))*.32 or 0
 u:add('单位护甲',-row.armor);u:add('移动速度',-row.move)
 local t={id=id,cleanup=function()
  if not u.removed then u:add('单位护甲',row.armor);u:add('移动速度',row.move)end
  u.thief_evolution_debuffs[row]=nil;d.debuffs[u][id]=nil;if not next(d.debuffs[u])then d.debuffs[u]=nil end
 end};d.tasks[t]=true
 t.timer=game.loop(100,function()if not active(s,id)or not alive(u)or game.clock()>=row.expires then cancel(s,t)end end)
end
function V.outgoing(s,event,data)
 if not active(s)then return end
 if s.heroes.AB06 and C.flow.skill_defaults.banish_on_hit then debuff(s,'AB06',event.target)elseif s.heroes.AB07 and C.flow.skill_defaults.clap_on_hit then debuff(s,'AB07',event.target)end
 local bonus=0;for _,row in pairs(event.target.thief_evolution_debuffs or {})do if row.kind==data['类型']then bonus=math.max(bonus,row.bonus)end end
 data['额外承伤']=(data['额外承伤'] or 0)+bonus/100
end
local function allowance(s,id)
 local d=state(s);local now=game.clock();d.hits=d.hits or {};d.total_hits=d.total_hits or {}
 local list=d.hits[id]or {};d.hits[id]=list
 for _,q in ipairs({list,d.total_hits})do while q[1]and now-q[1]>=1000 do table.remove(q,1)end end
 if #list>=6 or #d.total_hits>=C.flow.skill_defaults.bonus_hit_cap then return false end
 list[#list+1]=now;d.total_hits[#d.total_hits+1]=now;return true
end
local forbidden={hero_panda=true,hero_curse=true}
function V.post(s,event)
 if not active(s)or (event.final_damage or 0)<=0 then return end
 if s.heroes.AB19 then
  local rate=V.number(s,'AB19','Value')/100;if s.hero:get('生命')<s.hero:get('生命上限')*.32 then rate=rate*2 end
  A.heal(s,event.final_damage*rate)
 end
 if forbidden[event.thief_tag]then return end
 local u=event.target;if not alive(u)then return end
 local token=event.thief_cast or event
 if s.heroes.AB05 and event.thief_tag~='hero_star' and event.damage_type=='法术' and not token.star_checked then
  token.star_checked=true
  if hooks(s).roll(s,V.number(s,'AB05','Odds'))then local n=V.number(s,'AB05','Hurt');effect(s,'AB05','star',u:get_point(),1,700);later(s,'AB05',500,function()damage(s,'AB05',u,'hero_star',n)end)end
 end
 if s.heroes.AB12 and allowance(s,'AB12')then damage(s,'AB12',u,'hero_panda')end
 if s.heroes.AB16 and allowance(s,'AB16')then
  damage(s,'AB16',u,'hero_curse')
  if alive(u)and hooks(s).roll(s,12)then
   u:add_restriction('定身');u:add_restriction('缴械');later(s,'AB16',600,function()end,function()if not u.removed then u:remove_restriction('定身');u:remove_restriction('缴械')end end)
  end
 end
end
function V.absorb(s,event,data)
 if not active(s,'AB20')or data['伤害']<=0 then return end
 local mana=s.hero:get('魔法');local maximum=s.hero:get('魔法上限')
 if maximum<=0 or mana<maximum*V.number(s,'AB20','Threshold')/100 then return end
 local ratio=V.number(s,'AB20','Value');local absorbed=math.min(data['伤害'],mana*ratio)
 s.hero:set('魔法',math.max(0,mana-absorbed/ratio));data['伤害']=data['伤害']-absorbed
end
function V.final_damage(s,event,data)
 if not active(s,'AB13')or data['类型']~='法术'or data['伤害']<=0 then return end
 local required=math.max(4,math.ceil(V.number(s,'AB13','Value')))
 s.magic_count=(s.magic_count or 0)+1
 if s.magic_count>=required then s.magic_count=0;data['伤害']=data['伤害']*V.number(s,'AB13','Value',2)end
end
function V.kill(s,u)
 if not active(s)then return end
 if s.heroes.AB02 then local n=V.number(s,'AB02','Value');s.stats.attack=s.stats.attack+n;s.vars['腐尸甲虫累积攻击力']=(s.vars['腐尸甲虫累积攻击力']or 0)+n
  local origin=point(u:get_point());later(s,'AB02',1,function()
   local beetle=s.player:create_unit('搬运农民',origin,0);if not beetle then return end
   require('jass.japi').SetUnitModel(beetle.handle,[[units\undead\Scarab\Scarab.mdl]]);beetle.XLS_data={name='腐尸甲虫'};beetle:add_restriction('无敌');beetle:add_restriction('缴械')
   local left=C.flow.skill_defaults.beetle_seconds;local t={id='AB02',cleanup=function()beetle:remove()end};state(s).tasks[t]=true
   t.timer=game.loop(1000,function()
    if not active(s,'AB02')then cancel(s,t);return end
    local target=targets(s,beetle:get_point(),1200,1)[1]
    if target then beetle:set_point_mover2(target:get_point());hit(s,'AB02',target,'hero_beetle',s.hero:get('攻击')*C.flow.skill_defaults.beetle_damage)end
    left=left-1;if left<=0 then cancel(s,t)end
   end)
  end) end
 if s.heroes.AB15 and game.clock()/1000<(s.tranquil_until or 0)then
  A.heal(s,s.hero:get('生命上限')*math.min(100,V.number(s,'AB15','Value',1,'jn2'))/100)
  s.stats.regen=s.stats.regen+V.number(s,'AB15','Value',2,'jn2')
 end
end
local function visual(s,id,key)
 local data=state(s);local e=data.visuals[key]
 if not e then e=game.effect_ex{point=s.hero:get_point(),model=V.models[key],time=false,immediate_remove=true};data.visuals[key]=e end
 e:set_point(s.hero:get_point());return e
end
local function aura_target(s,u,enabled)
 local row=aura_units[u]
 if enabled and not row then row={sources={},bonus=0};aura_units[u]=row end
 if not row then return end
 if enabled then row.sources[s]=true else row.sources[s]=nil end
 local count=0;for _ in pairs(row.sources)do count=count+1 end
 if not u.removed then
  local base=u:get('单位护甲')-row.bonus
  local bonus=count>0 and (base+320)*1.16-base or 0
  u:add('单位护甲',bonus-row.bonus);row.bonus=bonus
 end
 if count==0 then aura_units[u]=nil end
end
local function clear_aura(s)
 local data=s.evolution
 for u in pairs(data and data.aura_targets or {})do aura_target(s,u,false)end
 if data then data.aura_targets=nil end
end
local function allied_aura(s)
 local data=state(s);local now=game.clock()
 if data.aura_at and now<data.aura_at then return end;data.aura_at=now+1000
 local current={}
 for _,u in ipairs(hooks(s).allies(s,s.hero:get_point(),V.number(s,'AB11','Range')))do
  current[u]=true;aura_target(s,u,true)
 end
 for u in pairs(data.aura_targets or {})do if not current[u]then aura_target(s,u,false)end end
 data.aura_targets=current
end
function V.clear(s)
 local data=s.evolution;if not data then return end
 local tasks={};for task in pairs(data.tasks)do tasks[#tasks+1]=task end;for _,task in ipairs(tasks)do cancel(s,task)end
 for key,e in pairs(data.visuals)do e:remove();data.visuals[key]=nil end
 clear_aura(s);data.aura_at=nil
 s.tranquil_until=nil
 if data.special and s.hero.SpecialAttack==data.special then s.hero.SpecialAttack=data.original_special end
 data.special=nil
end
function V.sync(s,combat)
 s.evolution_hooks=combat or s.evolution_hooks
 if not active(s)then V.clear(s);return end
 local data=state(s);local discard={}
 for task in pairs(data.tasks)do if not active(s,task.id)then discard[#discard+1]=task end end
 for _,task in ipairs(discard)do cancel(s,task)end
 for _,id in ipairs(C.hero_order)do
  if s.heroes[id]and not data.known[id]then
   if id=='AB15'then s.tranquil_at=game.clock()/1000+1 end
   if id=='AB17'then s.rocket_count=0 end
   if id=='AB13'then s.magic_count=0 end
  end
  data.known[id]=s.heroes[id]or nil
 end
 if s.heroes.AB03 then
  if not data.special then
   data.original_special=s.hero.SpecialAttack
   data.special=function(h,event)
    if active(s,'AB03')then V.punch(s,event.target)
    elseif data.original_special then data.original_special(h,event)
    elseif h:isMelee()then h:melee_attack_start(event)else h:range_attack_start(event)end
   end
   s.hero.SpecialAttack=data.special
  end
 elseif data.special then
  if s.hero.SpecialAttack==data.special then s.hero.SpecialAttack=data.original_special end;data.special=nil
 end
 if s.heroes.AB11 then visual(s,'AB11','aura');visual(s,'AB11','brilliance')end
 if not s.heroes.AB11 then
  clear_aura(s);data.aura_at=nil
  for _,key in ipairs({'aura','brilliance'})do if data.visuals[key]then data.visuals[key]:remove();data.visuals[key]=nil end end
 end
 if not s.heroes.AB15 or game.clock()/1000>=(s.tranquil_until or 0)then
  if data.visuals.tranquil then data.visuals.tranquil:remove();data.visuals.tranquil=nil end
 end
end
function V.tick(s)
 V.sync(s);if not active(s)then return end
 local now=game.clock()/1000
 if s.heroes.AB11 then allied_aura(s)end
 if s.heroes.AB01 and now>=(s.rain_at or 0)then
  hooks(s).begin_cooldown(s,'AB01',math.max(3,V.number(s,'AB01','CD',1,'jn2')),'rain_at')
  local token={};local center=point(s.hero:get_point());local n=V.number(s,'AB01','Hurt',1,'jn2')
  context(s,token,function()for i=1,4 do later(s,'AB01',i*1000,function()
   effect(s,'AB01',[[Abilities\Spells\Demon\RainOfFire\RainOfFireTarget.mdl]],center,2)
   for _,u in ipairs(targets(s,center,800))do damage(s,'AB01',u,'hero_rain',n)end
  end)end end);V.cast(s,'AB01')
 end
 if s.heroes.AB09 and now>=(s.dragon_at or 0)then
  hooks(s).begin_cooldown(s,'AB09',math.max(3.5,A.interval(s,V.number(s,'AB09','Cool'))),'dragon_at')
  context(s,{},function()for _,u in ipairs(targets(s,s.hero:get_point(),420))do damage(s,'AB09',u,'hero_nova');slow(s,u)end end);V.cast(s,'AB09')
 end
 if s.heroes.AB04 and now>=(s.hand_at or 0)then
  hooks(s).begin_cooldown(s,'AB04',V.number(s,'AB04','CD'),'hand_at')
  local n=V.number(s,'AB04','Hurt');local low,high=V.number(s,'AB04','Value'),V.number(s,'AB04','Value',2)
  for _,u in ipairs(targets(s,s.hero:get_point(),V.radius(s,'AB04',4000)))do if not u.thief_building then
   local origin=point(u:get_point());local duration=math.max(.03,origin:distance(s.hero:get_point())/2400)
   local e=game.effect_ex{point=origin,model=V.models.hand,high=50,time=false,immediate_remove=true}
   local task={id='AB04',cleanup=function()e:remove()end};state(s).tasks[task]=true;local elapsed=0
   task.timer=game.loop(30,function()
    if not active(s,'AB04')or u.removed then cancel(s,task);return end
    elapsed=elapsed+.03;local t=math.min(1,elapsed/duration);local dest=s.hero:get_point()
    e:set_point(game.point(origin[1]+(dest[1]-origin[1])*t,origin[2]+(dest[2]-origin[2])*t),false,50)
    if t>=1 then
     cancel(s,task);local scale=low+(high-low)*(require('game.map.thief.talents').random(s,10001)-1)/10000
     hooks(s).steal(s,u,scale);damage(s,'AB04',u,'hero_hand',n)
    end
   end)
  end end
  V.cast(s,'AB04')
 end
 if s.heroes.AB15 and now>=(s.tranquil_at or now+1)then
  hooks(s).begin_cooldown(s,'AB15',16,'tranquil_at');s.tranquil_until=now+V.number(s,'AB15','Time',1,'jn2',5)
  visual(s,'AB15','tranquil');V.cast(s,'AB15')
 end
end
function V.aura(s)
 local count=0
 for _,other in ipairs(game.thief and game.thief.states or {})do
  if active(other,'AB11')and s.hero:get_point():distance(other.hero:get_point())<=V.number(other,'AB11','Range')then count=count+1 end
 end
 return count>0 and 1 or 0
end
function V.progress(s,id)
 if id=='AB18'then return math.max(1,9-(s.fan_count or 0))end
 if id=='AB17'then return math.max(1,V.number(s,id,'Value')-(s.rocket_count or 0))end
 if id=='AB13'then return math.max(1,V.number(s,id,'Value')-(s.magic_count or 0))end
end
return V
