-- 辅助强化技能从统一 XLS 读取数值；质变以稳定技能标识处理。
local C=require('game.map.thief.config')
local T=require('game.map.thief.talents')
local A={}
function A.count(s) local n=0;for _ in pairs(s.auxiliary) do n=n+1 end;return n end
local function apply_rank(s,id,rank)
 local tuning=C.auxiliary[id].tuning
 s.auxiliary[id]=rank
 if rank==1 then
  for stat,amount in pairs(tuning.stats or {}) do s.stats[stat]=s.stats[stat]+amount end
 end
 for stat,amount in pairs(tuning.per_rank or {}) do s.stats[stat]=s.stats[stat]+amount end
 if tuning.area then s.skill_area_bonus=tuning.area*rank end
 if tuning.flat_cd then s.skill_flat_cooldown=tuning.flat_cd*rank end
 if id=='rage' and rank>1 then
  for _ in pairs(s.rage_thresholds or {}) do s.stats.final=s.stats.final+tuning.damage_step end
 end
end
function A.learn(s,id)
 if not C.auxiliary[id] or s.auxiliary[id] or A.count(s)>=s.auxiliary_limit then return false end
 apply_rank(s,id,1)
 return true
end
function A.multishot(s) return 1+(s.stats.multishot_bonus or 0) end
function A.scale_cooldown(cd,haste)
 local speed=1+haste/200
 if speed<=0 then speed=.01 end
 return cd/speed
end
function A.interval(s,base)
 local haste=s.equipment and s.equipment.haste or s.stats.haste
 local artifact_cd=s.artifact_names and s.artifact_names['葫芦法器'] and 1 or 0
 -- 参考项目控制台数据.lua：仅非正冷却回退0.01秒，再计算极速；无减CD百分比上限。
 local cd=base+(s.stats.flat_cd or 0)-(s.skill_flat_cooldown or 0)-artifact_cd
 if cd<=0 then cd=.01 end
 return A.scale_cooldown(cd,haste)
end
function A.area(s,radius) return radius*(1+((s.skill_area_bonus or 0)+(s.stats.area or 0))/100) end
local function heal_multiplier(s)
 local h=s.hero
 local recovery=C.auxiliary.recovery.tuning
 if s.auxiliary.recovery and h:get('生命')<h:get('生命上限')*recovery.heal_threshold then return 1+recovery.heal_bonus end
 return 1
end
function A.heal(s,amount)
 local h=s.hero
 if amount<=0 or not h:is_alive() then return end
 amount=amount*heal_multiplier(s)
 local before=h:get('生命')
 h:set('生命',math.min(h:get('生命上限'),before+amount))
 local gained=h:get('生命')-before
 if gained>0 then
  if game.thief and game.thief.combat and game.thief.combat.healed then game.thief.combat.healed(s,gained) end
  game.instance:event_notify('UI飘字',{type='治疗',atr='生命',num=gained,point=h:get_point(),target=h,player1=s.player,player2=s.player})
 end
end
local function has_breakthrough(s,id)
 return s.hexes and s.hexes['质变['..C.auxiliary[id].legacy_name..']']
end
function A.tick(s)
 if s.auxiliary.attributes then
  local tuning=C.auxiliary.attributes.tuning
  s.stats.attributes=s.stats.attributes+(has_breakthrough(s,'attributes') and tuning.breakthrough_per_second or tuning.per_second)
 end
 local rank=s.auxiliary.rage
 if rank then
  local tuning=C.auxiliary.rage.tuning
  s.rage_thresholds=s.rage_thresholds or {}
  for i,speed in ipairs(tuning.thresholds) do
   if not s.rage_thresholds[i] and s.hero:get('攻击速度')>=speed-(rank-1)*tuning.threshold_step then
    s.rage_thresholds[i]=true;s.stats.final=s.stats.final+tuning.damage+(rank-1)*tuning.damage_step
   end
  end
 end
end
function A.convert_attributes(s)
 if not s.auxiliary.attributes then return end
 s.attribute_conversion=s.attribute_conversion or {}
 for _,key in ipairs({'力量','敏捷','智力'}) do
  local old=s.attribute_conversion[key] or 0
  local wanted=(s.hero:get(key)-old)*C.auxiliary.attributes.tuning.conversion
  if math.abs(wanted-old)>1e-8 then s.hero:add('额外'..key,wanted-old) end
  s.attribute_conversion[key]=wanted
 end
end
function A.steal(s,amount,target)
 local tuning=C.auxiliary.alchemy.tuning
 if s.auxiliary.alchemy and T.random(s,100)<=tuning.chance then
  return amount*tuning.multiplier,target and target.thief_wave~=nil and not target.thief_elite and not target.thief_boss
 end
 return amount,false
end
function A.combo(s,is_multishot)
 if is_multishot and (not s.auxiliary.frenzy or T.random(s,100)>C.auxiliary.frenzy.tuning.multishot_check) then return false end
 return T.random(s,100)<=(s.stats.combo or 0)
end
function A.upgrade(s,name)
 local id=C.auxiliary_names[name]
 if id and s.auxiliary[id]==1 then apply_rank(s,id,2) end
end
function A.bind(s,refresh)
 local h=s.hero
 local reach=C.auxiliary.reach.tuning
 local recovery=C.auxiliary.recovery.tuning
 local holy_armor=C.auxiliary.holy_armor.tuning
 h:event_path('thief-aux-outgoing')('单位-即将造成伤害')(function(_,event,data)
  if s.status~='playing' or s.support_mode then return end
  local bonus=s.stats.final
  if s.auxiliary.arrows then bonus=bonus+A.multishot(s)*C.auxiliary.arrows.tuning.damage_per_arrow end
  if s.auxiliary.reach and event.target then bonus=bonus+(h:get_point():distance(event.target:get_point())//reach.distance_step)*reach.distance_damage end
  data['最终增伤']=data['最终增伤']+bonus/100
  if s.auxiliary.recovery and data['类型']=='物理' and h:get('生命')>h:get('生命上限')*recovery.damage_threshold then
   data['物理增幅']=data['物理增幅']+recovery.physical_bonus
  end
 end)
 h:event_path('thief-aux-evasion')('单位-触发闪避')(function()
  if s.status=='playing' and s.auxiliary.evasion then A.heal(s,h:get('生命上限')*C.auxiliary.evasion.tuning.heal*s.auxiliary.evasion) end
 end)
 h:event_path('thief-aux-heal')('单位-即将受到治疗')(function(_,args)
  if s.status=='playing' and s.auxiliary.recovery then args.heal=args.heal*heal_multiplier(s) end
 end)
 game.instance:event_path('thief-aux-crit-defence')('单位-触发暴击')(function(_,event,data)
  local rank=s.auxiliary.holy_armor
  if s.status=='playing' and event.target==h and rank then
   local armor=has_breakthrough(s,'holy_armor') and holy_armor.breakthrough_armor or holy_armor.armor+(rank-1)*holy_armor.armor_step
   data['最终暴击伤害']=1;s.stats.armor=s.stats.armor+armor;refresh(s)
  end
 end)
end
return A
