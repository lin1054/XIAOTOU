-- 开局天赋独立于成长选择队列；规则来自用户提供的参考工程。
local C=require('game.map.thief.config')
local E=require('game.map.thief.effects')
local T={}
function T.random(s,max)
 s.seed=s.seed*48271%2147483647
 return s.seed%max+1
end
local function sample(s,pool,count)
 local copy,out={},{}
 for i,v in ipairs(pool) do copy[i]=v end
 for i=1,math.min(count,#copy) do
  local j=T.random(s,#copy);out[i]=table.remove(copy,j)
 end
 return out
end
function T.offer(s)
 local options=sample(s,C.talent_order,2)
 s.opening_talent={token=s.seed,options=options}
 s.talents={};s.talent_results={}
end
local function apply(s,id,enqueue)
 if s.talents[id] then return end
 s.talents[id]=true;s.talent_results[#s.talent_results+1]=id
 if id=='thief' then
  s.stats.income=s.stats.income+10;s.stats.steal=s.stats.steal+1
  s.stats.efficiency=s.stats.efficiency+10;s.stats.speed=s.stats.speed+30
 elseif id=='bag' then s.stats.income=s.stats.income+10;s.slots=s.slots+1
 elseif id=='worker' then
  s.stats.income=s.stats.income+10;s.cargo=s.cargo+0.5;s.worker_speed_bonus=50
  s.workers=s.workers+1;s.talent_workers=(s.talent_workers or 0)+1
 elseif id=='academy' then
  s.skill_free=s.skill_free+1;enqueue(s,'auxiliary')
 elseif id=='burst' then s.stats.income=s.stats.income+10;s.stats.crit=s.stats.crit+5
 elseif id=='accumulate' then
  s.stats.income=s.stats.income+10;s.kill_gold_bonus=10;s.kill_xp_bonus=1
  s.level_reward_cursor=s.hero_level or 1
 elseif id=='gear' then
  s.stats.income=s.stats.income+25;s.income_period=350;s.income_accumulator=0
  s.investment_unlocked=true
 end
end
function T.choose(s,token,index,enqueue)
 local q=s and s.opening_talent
 if not s or s.status~='playing' or s.talent or not q or q.token~=token
  or type(index)~='number' or index%1~=0 or not q.options[index] then return false,'天赋已选择或选项无效' end
 local id=q.options[index]
 s.talent=id;s.income_accumulator=0
 if id=='rebirth' then
  local pool={}
  for _,key in ipairs(C.talent_order) do if key~='rebirth' and not s.talents[key] then pool[#pool+1]=key end end
  local count=T.random(s,100)<=35 and 2 or 1
  for _,key in ipairs(sample(s,pool,count)) do apply(s,key,enqueue) end
 else apply(s,id,enqueue) end
 local names={}
 for _,key in ipairs(s.talent_results) do names[#names+1]=C.talents[key].name end
 return true,(id=='rebirth' and '重生获得：' or '获得开局天赋：')..table.concat(names,'、')
end
function T.level_up(s,level,enqueue)
 if s.status~='playing' then return end
 local old=s.hero_level or 1
 s.hero_level=math.max(old,level)
 -- 普通强化每升一级一次；同级重复通知和降级通知不重发，跨级逐级补齐。
 for _=1,math.max(0,level-old)*C.flow.growth.level_upgrade_count do enqueue(s,'upgrade') end
 if s.talents.accumulate then
  local cursor=s.level_reward_cursor or old
  local every=C.plan.types['技能类型'].AA05.TriggerSystemData.jn1.Value[1]
  local amount=C.plan.types['技能类型'].AA05.TriggerSystemData.jn1.Value[2]
  for _=1,math.max(0,level//every-cursor//every)*amount do enqueue(s,'upgrade') end
  s.level_reward_cursor=math.max(cursor,level)
 end
 if s.heroes and level>old then
  local n=level-old
  s.stats.strength=s.stats.strength+(C.hero.attribute_per_level+(s.stats.strength_level or 0))*n
  s.stats.agility=s.stats.agility+(C.hero.attribute_per_level+(s.stats.agility_level or 0))*n
  s.stats.intelligence=s.stats.intelligence+(C.hero.attribute_per_level+(s.stats.intelligence_level or 0))*n
  s.stats.attributes=s.stats.attributes+(s.stats.attributes_level or 0)*n
    if s.heroes.AB01 then s.stats.hp_percent=s.stats.hp_percent+E.eval(s,C.heroes.AB01.raw.TriggerSystemData.jn1.Value[1])*n end
    if s.heroes.AB15 then s.stats.regen_bonus=s.stats.regen_bonus+E.eval(s,C.heroes.AB15.raw.TriggerSystemData.jn1.Value[1])*n end
  if s.hexes['老司机酒壶'] then s.stats.attributes_percent=s.stats.attributes_percent+15*n end
 end
end
function T.income(s,milliseconds,transact)
 if s.status~='playing' then return false end
 s.income_accumulator=s.income_accumulator+milliseconds
 local count=s.income_accumulator//s.income_period
 if count<=0 then return false end
 s.income_accumulator=s.income_accumulator-count*s.income_period
 local gold=s.stats.income*(1+(s.stats.income_percent or 0)/100)*count
 local wood=(s.stats.lumber_income or 0)*count
 if gold==0 and wood==0 then return false end
 return transact(s,{gold=gold,lumber=wood},s.income_period==350 and '经济齿轮0.35秒收入' or '每秒被动收入')
end
-- 参考代码是在暴击时再增加一份通用暴击伤害加成：基础200%暴击变为300%。
function T.critical(s,kind,multiplier,bonus)
 if s.talents.burst and (kind=='物理' or kind=='法术' or kind=='技能') then return multiplier+bonus end
 return multiplier
end
function T.investment_cost(level) return math.floor(500*level*level*(1+level*0.7)+0.5) end
return T
