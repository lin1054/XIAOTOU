-- 同步战场事件。所有抽取均使用当前玩家的局内种子。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local I=require 'game.map.thief.interaction'
local T=require 'game.map.thief.talents'
local Spawn=require 'game.map.thief.spawning'
local plan=C.flow.coop
local Field=require 'game.map.thief.loot_field'
local P={}

function P.summon(M,s)
 if not Spawn.valid(s) or not s.hero:is_alive() then return false,'当前无法召唤' end
 if s.pending_loot then return false,'上件召箱装备正在放置，请稍候' end
 if not Field.free(s) then return false,'召箱装备区已满，请在装备管理中取回或合成' end
 if s.gear_chest and s.gear_chest:is_alive() then return false,'请先击破战区中的装备宝箱' end
 local box=plan.chest
 if s.gold+s.diamonds*R.exchange_rate(s)<box.cost then return false,'需要 '..box.cost..' 金币' end
 local total=0
 for _,w in ipairs(box.weights) do total=total+w end
 local roll=T.random(s,total)
 local tier=1
 while roll>box.weights[tier] do roll=roll-box.weights[tier];tier=tier+1 end
 local raw={}
 for k,v in pairs(C.plan.units['怪物'][box.unit]) do raw[k]=v end
 raw['最大生命值']=(box.hp+box.hp_per_wave*s.wave^2)*tier
 raw['黄金奖励']=0;raw['杀敌奖励']=0;raw['击杀奖励']=nil
 local title=tier..' 级装备宝箱'
 local u=M.create(s,raw,Spawn.near(s,nil,nil,true,500),1,title,'|cffffd878'..title..'|r|n击破后同阶装备落在召箱装备区')
 if not R.pay(s,{gold=-box.cost},'召唤装备宝箱') then u.thief_skip_rewards=true;u:remove();return false,'资源不足' end
 s.gear_chest=u;u.gear_tier=tier;u.thief_skip_rewards=true
 s.enemies[#s.enemies+1]=u
 u:event_path('thief-gear')('单位-死亡')(function()
  if s.gear_chest~=u or not Spawn.valid(s) or u.removed then return end
  s.gear_chest=nil
  local id=C.loot_order[T.random(s,#C.loot_order)]
  local drop={id=id,level=tier}
  s.pending_loot=drop
  R.progress(s,'summon')
  -- 离开原生死亡通知栈再生成地面装备，期间不接受下一次召箱。
  game.wait(0,function()
   if not u.removed then u:remove() end
   if Spawn.valid(s) and s.pending_loot==drop then drop.ready=true;M.refresh(s) end
  end,'thief-gear-award')
 end)
 return true,'战区已召唤 '..title
end

function P.unlock(s)
 for i,d in ipairs(C.buildings) do
  local u=s.buildings[i]
  if u and u:is_alive() and not u.gate_open and R.unlocked(s,d.id) then
   u.gate_open=true
   if u:has_restriction('无敌') then u:remove_restriction('无敌') end
   if u.gate_disarmed then u:remove_restriction('缴械');u.gate_disarmed=nil end
  end
 end
end

function P.stage(M)
 local ex=plan.expedition
 if M.difficulty<ex.difficulty then return end
 for _,s in ipairs(M.states) do
  if Spawn.valid(s) then
   s.phase_two=true
   s.notice='第二阶段 · 敌潮生命提高 '..math.floor((ex.enemy_hp-1)*100)..'%，远征已开启。'
  end
 end
end
function P.trial(s,u,index)
 local trial=plan.trials[s.special.trial]
 if s.special.trial==2 and index==1 then u:add_restriction('无敌') end
 if trial.rage then u.initial_attack=u:get('单位攻击') end
end
function P.tick(s)
 R.expire_buffs(s)
 local d=s.special
 if d and d.trial and s.boss and s.boss:is_alive() then
  local trial=plan.trials[d.trial]
  local u=s.boss
  if trial.heal then
   local max=u:get('生命上限');u:set('生命',math.min(max,u:get('生命')+max*trial.heal))
  end
  if trial.rage then u:add('单位攻击',u.initial_attack*trial.rage) end
 end
end

-- 关底死亡和通用击杀的触发顺序不同，均须在通关结算前登记战利品。
function P.boss_loot(s,u)
 if u.thief_boss and not u.trophy_paid and Spawn.valid(s) then
  u.trophy_paid=true;s.trophies=(s.trophies or 0)+1
 end
end
function P.kill(s,u)
 if u.thief_event then R.transact(s,{shards=1},'奇遇怪') end
 if u.thief_elite or u.thief_boss then
  if T.random(s,100)<=10 then R.transact(s,{diamonds=1},'精英掉落') end
 end
 P.boss_loot(s,u)
 if u.thief_wave and T.random(s,1000)<=2 then
  s.trophies=(s.trophies or 0)+1
 end
 for _,it in ipairs(s.inventory) do
  if it.artifact and it.carried~=false then
   local n=s.artifact_progress[it.id] or 0
   s.artifact_progress[it.id]=math.min(n+1,plan.artifact_kills*plan.artifact_cap)
  end
 end
end
function P.artifact_bonus(s)
 local n=0
 for _,it in ipairs(s.inventory) do
  if it.artifact and it.carried~=false then
   n=n+(s.artifact_progress[it.id] or 0)//plan.artifact_kills
  end
 end
 local bonus=n*plan.artifact_bonus
 s.stats.final=s.stats.final+bonus-(s.artifact_bonus or 0)
 s.artifact_bonus=bonus
end
return P
