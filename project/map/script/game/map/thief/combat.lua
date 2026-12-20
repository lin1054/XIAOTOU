local C=require('game.map.thief.config')
local R=require('game.map.thief.rules')
local E=require('game.map.thief.effects')
local A=require('game.map.thief.auxiliary')
local T=require('game.map.thief.talents')
local Cut=require('game.map.thief.cut')
local Projectiles=require('game.map.thief.projectiles')
local Learning=require('game.map.thief.learning')
local Evolution=require('game.map.thief.evolution')
local FixedDamage=require('game.map.thief.fixed_damage')
local S={}
local fx={spell=[[Abilities\Spells\Human\HolyBolt\HolyBoltSpecialArt.mdl]],fire=[[Abilities\Spells\Other\Incinerate\FireLordDeathExplode.mdl]],ice=[[Abilities\Spells\Human\Blizzard\BlizzardTarget.mdl]],root=[[Abilities\Spells\NightElf\EntanglingRoots\EntanglingRootsTarget.mdl]],arrow=[[Abilities\Weapons\Arrow\ArrowMissile.mdl]],lightning=[[Abilities\Spells\Other\Monsoon\MonsoonBoltTarget.mdl]]}
local function roll(s,n) return T.random(s,10000)<=n*100 end
local function v(s,key) return s.vars[key] or 0 end
local function level(s,id) return s.skill_levels[id] or 0 end
local function art(point,name) game.effect_ex({point=point,model=fx[name] or fx.spell,size=.7,time=.4}) end
S.clear_cut=Cut.clear
function S.targets(s,point,radius,limit,except)
 local out={};if limit<=0 then return out end
 for _,u in game.selector():in_range(point,radius):is_enemy(s.hero):sort_nearest(point):ipairs() do
  if u~=except and u:is_alive() and not u:has_restriction('无敌') and (not u.thief_owner or u.thief_owner==s.id) then out[#out+1]=u;if #out>=limit then break end end
 end;return out
end
function S.allies(s,point,radius)
 local out={};local selector=game.selector():in_range(point,radius)
 selector.is_allow_god=true
 selector:add_filter(function(u)
  local p=u:get_owner();local state=p and p.thief
  return u:is_ally(s.hero) and not (state and state.hero==u)
 end)
 for _,u in selector:ipairs()do if u:is_alive()then out[#out+1]=u end end
 return out
end
function S.steal(s,target,x,float_style)
 if s.cleared or target and target.thief_test_dummy then return 0 end
 if s.support_mode and not (s.support_target and R.active(s.support_target)) then return 0 end
 local amount=R.steal_base(s,x)
 if s.support_mode then local principal=s.support_target;amount=R.steal_base(principal,C.flow.support.steal*(x or 1)/math.max(1,R.equipment_stats(principal).steal)) end
 if s.night and s.hexes['奖励关卡'] then amount=amount*2 end
 local execute;amount,execute=A.steal(s,amount,target)
 local crit=false
 if roll(s,v(s,'偷钱暴击概率')) then amount=amount*(2+v(s,'偷钱暴击系数')/100);crit=true end
 local gold_crit;amount,gold_crit=R.gold_income(s,amount);crit=crit or gold_crit
 if s.support_target and R.active(s.support_target) then R.transact(s.support_target,{gold=amount},'辅助输送偷钱',{gold_resolved=true}) else R.transact(s,{gold=amount},'命中偷钱',{gold_resolved=true}) end
 if amount>0 then game.instance:event_notify('小偷-偷钱飘字',{player=s.player,unit=float_style=='attack' and s.hero or target or s.hero,amount=amount,crit=crit,skill=float_style~='attack'}) end
 if execute and target and target:is_alive() then target:kill(s.hero) end
 return amount
end
function S.hit(s,u,amount,kind,tag,secondary,captured,cast_token)
 if not R.active(s) or not u or u.removed or not u:is_alive() then return end
 if secondary and tag~='multi' then
  local now=game.clock();s.bonus_hits=s.bonus_hits or {}
  while s.bonus_hits[1] and now-s.bonus_hits[1]>=1000 do table.remove(s.bonus_hits,1)end
  if #s.bonus_hits>=C.flow.skill_defaults.bonus_hit_cap then return end
  s.bonus_hits[#s.bonus_hits+1]=now
 end
 u.thief_last_skill=tag
 u:damage({source=s.hero,damage=amount,damage_type=kind,skill=false,aoe=true,common_attack=false,thief_tag=tag,thief_cast=cast_token or s.cast_context,thief_secondary=secondary,thief_skill_captured=captured,disallow_crit=tag=='critical',
  thief_ignore_armor=tag=='immolation' and v(s,'紫色冥火')>0 and roll(s,15)})
end
local function amount(s,id,index)
 local d=C.skills[id].raw.TriggerSystemData.jn1
 return E.eval(s,d.Hurt[index or 1])
end
local function apply_final_cooldown_floor(id,cd)
 local skill=C.skills[id]
 local minimum=skill and skill.raw.thief_final_min_cd
 return minimum and math.max(minimum,cd) or cd
end
function S.cooldown(s,id)
 local trigger=C.skills[id].raw.TriggerSystemData.jn1
 local cd=trigger.CD and E.eval(s,trigger.CD[1]) or 1
 return apply_final_cooldown_floor(id,A.interval(s,math.max(C.cooldown_min[id] or 0,cd)))
end
function S.begin_cooldown(s,id,duration,field)
 local cd=duration and apply_final_cooldown_floor(id,duration) or S.cooldown(s,id)
 local now=game.clock()/1000;local deadline=now+cd
 s.cooldown_started=s.cooldown_started or {};s.cooldown_started[id]=now
 if field then s[field]=deadline else s.cooldowns[id]=deadline end
 s.cooldown_durations=s.cooldown_durations or {};s.cooldown_durations[id]=cd
 return cd
end
local function nearby(s,r,n) return S.targets(s,s.hero:get_point(),r,n or 45) end
local function aoe(s,point,r,n,kind,tag,secondary)
 for _,u in ipairs(S.targets(s,point,r,45)) do S.hit(s,u,n,kind,tag,secondary) end
end
local cut_hooks={targets=S.targets,amount=function(s) return amount(s,'cut') end,
 hit=function(s,u,n,cast_token)
  -- Capture skill steal before lethal damage; skip the generic post-hit steal for cut.
  u.thief_last_skill='cut'
  local steal=v(s,'守护剑刃伤害偷钱效果')+v(s,'守护剑刃伤害偷钱')
  if steal>0 then S.steal(s,u,steal) end
  if not R.active(s) then return end
  S.hit(s,u,n,'物理','cut',nil,nil,cast_token);if not R.active(s) then return end
  s.stats.strength=s.stats.strength+v(s,'守护剑刃伤害增加力量')
  if u:is_alive() then
   if v(s,'守护剑刃伤害减甲')>0 and u:get('护甲')>0 and roll(s,15) then u:add('单位护甲',-v(s,'守护剑刃伤害减甲')) end
  else A.heal(s,s.hero:get('生命上限')*v(s,'守护剑刃血色回血')/100) end
 end}
function S.cast(s,id,target)
 if id=='cut' then Cut.pulse(s,cut_hooks);Evolution.cast(s,id) else Learning.cast(s,id,target) end
end
function S.on_cast(s,id)Evolution.cast(s,id)end
function S.empower_missile(s) Learning.empower(s) end
function S.tick(s)
 Cut.ensure(s,cut_hooks);Learning.sync(s,S);Evolution.sync(s,S)
 if not R.active(s) or not s.talent or not s.hero:is_alive() or s.support_mode then return end
 local now=game.clock()/1000
 for _,id in ipairs({'immolation','nature'}) do
  if s.skills[id] and now>=(s.cooldowns[id] or 0) then S.begin_cooldown(s,id);S.cast(s,id) end
 end
 Learning.cycle(s)
 Evolution.tick(s)
end
function S.slow(s,u)
 if u.thief_slow then return end;u.thief_slow=true;u:add('移动速度',-40)
 game.wait(2000,function() if not u.removed then u:add('移动速度',40);u.thief_slow=nil end end)
end
function S.attack(s,target,is_multi,from_moon,captured_steal)
 local h=s.hero;local now=game.clock()/1000
 if not is_multi and not s.support_mode then A.heal(s,h:get('敏捷')) end
 if not captured_steal then S.steal(s,target,1,'attack') end
 if s.support_mode then
  if s.support_target and R.active(s.support_target) and roll(s,5) then
   local rewards={'木材+1\n杀敌+1\n全属性+1','全属性+5','偷钱效率+0.5%','攻击加成+1%','生命加成+1%','护甲加成+1%','回血加成+1%','全属性加成+1%','杀敌+20'};R.apply(s.support_target,rewards[T.random(s,#rewards)])
  end;return
 end
 if s.hexes['红苹果'] then local n=math.min(5,math.floor(h:get('单位力量')/30000));if n>0 then local taken=math.min(n,math.max(0,target:get('生命上限')-1));target:add('单位生命',-taken);s.stats.hp=s.stats.hp+taken end end
 if v(s,'穿刺破甲')>0 and target:is_alive() and roll(s,15) then target:add('单位护甲',-v(s,'穿刺破甲')) end
 Learning.attack(s,target,is_multi,from_moon)
 if is_multi then
  if s.skills.missile and game.clock()/1000<(s.missile_until or 0) then Learning.missile_blast(s,target,amount(s,'missile'),true) end
  return
 end
 s.attacks=(s.attacks or 0)+1
 if s.core==1 and s.attacks%C.flow.coop.cores[1].every==0 then S.steal(s,target,1,'attack') end
 if s.skills.critical and v(s,'攻击叠加暴击几率')>0 then local n=v(s,'攻击叠加暴击几率');s.stats.crit=s.stats.crit+n;s.critical_chance_stack=(s.critical_chance_stack or 0)+n;h:add('暴击几率',n) end
 local missile=s.skills.missile and now<(s.missile_until or 0)
 if missile then Learning.missile_blast(s,target,amount(s,'missile'),true) end
 Evolution.attack(s,target,false,false)
 if s.auxiliary.recovery then A.heal(s,C.auxiliary.recovery.tuning.attack_heal) end
 if s.artifact_names['吸血面具'] then A.heal(s,h:get('生命上限')*.004) end
 if s.artifact_names['迅疾手套'] and s.attacks%50==0 then for _,u in ipairs(nearby(s,800)) do S.hit(s,u,u:get('生命')*.02,'真实','artifact',true) end end
 local multi=A.multishot(s)+(missile and v(s,'魔法飞弹多重') or 0)
 if s.artifact_names['幻影箭袋'] and s.attacks>1 and s.attacks%10==1 then multi=45 end
 if s.heroes.AB03 then multi=0 end
 local combo_repeats=math.max(1,s.stats.combo_count)
 for _,u in ipairs(S.targets(s,target:get_point(),A.area(s,800+(missile and v(s,'魔法飞弹攻击范围') or 0)),multi,target)) do
  local n=h:get('攻击')*(1+s.stats.multishot_damage/100)
  local damage,kind=missile and amount(s,'missile') or n,missile and '法术' or '物理'
  local combo=A.combo(s,true) and combo_repeats or 0
  -- 副箭继承发射时的英雄弹道；偷钱、弹射和副箭连击在命中后触发。
  if s.skills.fire and roll(s,v(s,'多重变成急速射击概率')) then Learning.arrow(s,u) else Projectiles.launch(s,u,function(hit)
   S.hit(s,hit,damage,kind,'multi',true);if not R.active(s) then return end
   S.attack(s,hit,true)
   if combo>0 then
    game.instance:event_notify('UI飘字',{type='上浮文本',text=combo>1 and ('x'..combo..'连击!') or '连击!',point=hit:get_point(),target=hit,player=s.player,color='orange',size=10,duration=1300})
    for _=1,combo do
     if not hit:is_alive() then break end
     S.hit(s,hit,n,'物理','combo',true)
    end
   end
  end) end
 end
 if A.combo(s,false) then
  local repeats=combo_repeats
  if s.hexes['连击圣杯'] and s.stats.combo>=50 and roll(s,30) then repeats=repeats*2 end
  game.instance:event_notify('UI飘字',{type='上浮文本',text=repeats>1 and ('x'..repeats..'连击!') or '连击!',point=target:get_point(),target=target,player=s.player,color='orange',size=10,duration=1300})
  for _=1,repeats do if not target:is_alive() then break end;S.hit(s,target,h:get('攻击'),'物理','combo',true);s.attacks=s.attacks+1
   Learning.combo(s,target)
   Evolution.attack(s,target,false,true)
  end
 end
end
function S.kill(s,u)
 s.actual_kills=s.actual_kills+1
 local marked=s.artifact_names['讨伐印记'] or (v(s,'讨伐印记')>0)
 S.steal(s,nil,.35*(marked and 1.2 or 1))
 for _,key in ipairs({'strength','agility','intelligence'}) do s.stats[key]=s.stats[key]+s.stats[key..'_kill'] end
 Evolution.kill(s,u)
 if s.talents.accumulate then R.transact(s,{gold=s.kill_gold_bonus},'日积月累') end
 local tag=u.thief_last_skill;local name=C.skills[tag] and C.skills[tag].name
 if name then
  s.stats.intelligence=s.stats.intelligence+v(s,name..'杀敌增加智力');s.stats.agility=s.stats.agility+v(s,name..'杀敌增加敏捷')
 end
 if u.thief_elite then s.stats.armor=s.stats.armor+v(s,'击杀精英怪增加护甲');s.stats.crit_damage=s.stats.crit_damage+v(s,'击杀精英怪加暴击伤害') end
 if u.thief_boss then s.stats.armor=s.stats.armor+v(s,'击杀boss增加护甲') end
 if s.skills.spikes and v(s,'荆棘光环荆棘之王')>0 then s.stats.armor=s.stats.armor+(u.thief_boss and 50 or u.thief_elite and 5 or 0) end
 if tag=='cut' and s.skills.cut and v(s,'守护剑刃绞肉')>0 and not s.cut_exploding then
  s.cut_exploding=true
  aoe(s,u:get_point(),C.flow.skill_defaults.cut_explosion_radius,amount(s,'cut')*C.flow.skill_defaults.cut_explosion_damage,'物理','cut_explosion',true)
  s.cut_exploding=false
 end
 if s.artifact_names['杀人刀'] and s.actual_kills%10==0 then s.stats.attack=s.stats.attack+40;s.stats.attack_percent=s.stats.attack_percent+.02 end
 if s.artifact_names['极品金币'] and roll(s,5) then s.stats.steal=s.stats.steal+1 end
 if s.artifact_names['小红盾'] then s.stats.armor=s.stats.armor+1.5;if roll(s,2) then s.stats.armor_percent=s.stats.armor_percent+1 end end
 s.hero:addXp((1+s.stats.kill_xp+(s.kill_xp_bonus or 0))*(1+s.stats.xp_percent/100))
end
function S.bind(s,refresh)
 s.cooldowns={};s.artifact_names=s.artifact_names or {};local h=s.hero
 A.bind(s,refresh)
 h:event_path('thief-v1-out')('单位-即将造成伤害')(function(_,event,data)
  if not R.active(s) then return end
  event.target.thief_last_skill=event.thief_tag or 'attack'
  local tag=event.thief_tag
  if tag and C.skills[tag] then
   local bonus=(s.mutations[tag]==1 and C.flow.coop.mutation.burst or 0)+(s.awakened and s.awakened[tag] or 0)
   data['基础伤害']=data['基础伤害']*(1+bonus/100)
  end
  if s.conversion then data['类型']=s.conversion end
  if s.heroes.AB03 and event:is_common_attack() and not event.thief_punch_primary then
   Evolution.punch(s,event.target);data['基础伤害']=0;data['暴击']=0;event.thief_punch_suppressed=true;return
  end
  if s.hexes['穿心'] then data['最终增伤']=data['最终增伤']+s.stats.penetration/100;if event:is_common_attack() and not s.conversion then data['类型']='真实' end end
  if event:is_common_attack() and s.skills.missile and game.clock()/1000<(s.missile_until or 0) then data['基础伤害']=amount(s,'missile');data['类型']=s.conversion or '法术';event.thief_missile_primary=true end
  Evolution.outgoing(s,event,data)
  if s.artifact_names['黄金刀'] and data['类型']=='法术' and roll(s,math.min(100,math.max(0,5*(1+math.min(300,s.equipment.haste)/120)))) then
   event.thief_goldknife=true
   if not s.conversion then data['基础伤害']=data['基础伤害']*(1+s.stats.spell/100)*(1+s.stats.spell_ex/100);data['类型']='真实' end
  end
  event.damage_type=data['类型']
  FixedDamage.apply(h,event,data,s.support_mode)
  -- Replace the old linear armor with the documented rational curve, locally for this mode.
  local r=R.armor_reduction(event.target:get('护甲'),s.hexes['穿心'] and 0 or (s.stats.penetration+h:get('护甲穿透')))
  data['护甲']=r;data['护甲穿透']=0;data['魔抗']=r;data['法术穿透']=0
  if event.thief_ignore_armor then data['护甲']=0;data['魔抗']=0 end
  data['物理增幅']=data['物理增幅']+s.stats.physical/100;data['法术增幅']=data['法术增幅']+s.stats.spell/100
  local ex=data['类型']=='物理' and s.stats.physical_ex or data['类型']=='法术' and s.stats.spell_ex or 0;data['基础伤害']=data['基础伤害']*(1+ex/100)
  if s.stand then data['最终增伤']=data['最终增伤']+.15 end
  if s.artifact_names['机能制造器'] and (event:is_common_attack() or event.thief_tag=='multi') then data['基础伤害']=data['基础伤害']+h:get('敏捷')*10 end
  if s.support_mode then data['基础伤害']=1;data['物理增幅']=0;data['法术增幅']=0;data['最终增伤']=0 end
 end)
 h:event_path('thief-v1-evolution-final')('单位-造成伤害')(function(_,event,data)Evolution.final_damage(s,event,data)end)
 h:event_path('thief-v1-mana-shield')('单位-伤害最终结算')(function(_,event,data)Evolution.absorb(s,event,data)end)
 h:event_path('thief-v1-in')('单位-即将受到伤害')(function(_,event,data)
  if not R.active(s) then return end
  local r=R.armor_reduction(h:get('护甲'),event.source:get('护甲穿透'));data['护甲']=r;data['护甲穿透']=0;data['魔抗']=r;data['法术穿透']=0
  if s.core==3 and not s.support_mode then
   local d=C.flow.coop.cores[3]
   s.defense_hits=(s.defense_hits or 0)+1
   if s.defense_hits%d.every==0 then A.heal(s,h:get('生命上限')*d.heal) end
  end
  if s.stand then data['额外承伤']=(data['额外承伤'] or 0)+.25 end
  if s.hexes['治疗之神'] and roll(s,10) then A.heal(s,data['基础伤害']);data['基础伤害']=0 end
  Learning.incoming(s,event)
  Evolution.incoming(s,event)
  if s.artifact_names['影子风衣'] and event.source.thief_wave then data['闪避']=data['闪避']+20 end
 end)
 h:event_path('thief-v1-dodge')('单位-触发闪避')(function(_,event)
  if not R.active(s) then return end
  Evolution.dodge(s,event)
  if s.artifact_names['影子风衣'] then s.stats.attributes=s.stats.attributes+10 end
 end)
 h:event_path('thief-v1-crit')('单位-触发暴击')(function(_,event,data)
  if not R.active(s) or s.support_mode then return end
  data['最终暴击伤害']=T.critical(s,data['类型'],data['最终暴击伤害'],h:get('暴击伤害')/100)
  if event.thief_tag=='spikes' and v(s,'尖刺暴击增伤')>0 then data['最终暴击伤害']=data['最终暴击伤害']*v(s,'尖刺暴击增伤') end
  if s.artifact_names['暴击令牌'] and roll(s,10) then data['最终暴击伤害']=data['最终暴击伤害']*2 end
  if s.artifact_names['最后轻语'] and roll(s,35) then data['防御']=1 end
  if s.hexes['暴力抢劫'] then S.steal(s,event.target,1) end
  Learning.critical(s,event,data)
 end)
 h:event_path('thief-v1-post')('造成伤害结束-统计')(function(_,damage)
  if not R.active(s) or damage.source~=h or (damage.final_damage or 0)<=0 then return end
  local school=damage.damage_type or '其他'
  if not damage.target.thief_test_dummy then
   s.damage_total=s.damage_total+damage.final_damage
   s.damage_by_type[school]=(s.damage_by_type[school] or 0)+damage.final_damage
  end
  if s.core==2 and not s.cleared and not s.support_mode and C.skills[damage.thief_tag] and not damage.target.thief_test_dummy then
   s.arcane_hits=(s.arcane_hits or 0)+1
   if s.arcane_hits%C.flow.coop.cores[2].every==0 then R.transact(s,{lumber=1},'奥术核心') end
  end
  if s.mutations[damage.thief_tag]==2 and game.clock()>=(s.drain_ready or 0) then
   s.drain_ready=game.clock()+C.flow.coop.mutation.delay*1000
   A.heal(s,h:get('生命上限')*C.flow.coop.mutation.drain/100)
  end
  if damage:is_common_attack() and not damage.thief_spin then S.attack(s,damage.target,false,nil,damage.thief_punch_steal) end
  if s.support_mode then return end
  local tag=damage.thief_tag;local name=C.skills[tag] and C.skills[tag].name
  if name then
   local x=v(s,name..'伤害偷钱效果')+v(s,name..'伤害偷钱');if x>0 and tag~='cut' and not damage.thief_skill_captured then S.steal(s,damage.target,x) end
   if tag=='fire' then s.stats.attack=s.stats.attack+v(s,'急速射击伤害增加攻击') end
  end
  Evolution.post(s,damage)
  if s.artifact_names['魔法疗伤杖'] and damage.damage_type=='法术' then A.heal(s,h:get('生命上限')*.0005) end
  if damage.thief_goldknife then
   s.stats.attack=s.stats.attack+2;local target=damage.target;local n=damage.final_damage
   local function repeat_lightning(left)
    if left<=0 then return end
    game.wait(800,function() if not R.active(s) or not target:is_alive() or not roll(s,15) then return end
     art(target:get_point(),'lightning');if target:get('生命')<=n then target:kill(h) else target:add('生命',-n) end;repeat_lightning(left-1)
    end)
   end;repeat_lightning(3)
  end
  for _,entry in ipairs({{'力量之境','strength'},{'敏捷之境','agility'},{'智力之境','intelligence'}}) do if s.artifact_names[entry[1]] and not damage:is_common_attack() and roll(s,15) then s.stats[entry[2]]=s.stats[entry[2]]+2 end end
  if s.artifact_names['全能之境'] and not damage:is_common_attack() and roll(s,66) then s.stats.attributes=s.stats.attributes+.6 end
 end)
end
S.roll=roll;S.aoe=aoe;S.learning=Learning
S.evolution=Evolution
function S.sync_learning(s) Learning.sync(s,S);Evolution.sync(s,S) end
function S.clear_evolution(s)Evolution.clear(s)end
function S.clear_learning(s) Learning.clear(s) end
function S.healed(s,n) Learning.healed(s,n) end
return S
