local C=require('game.map.thief.config')
local T=require('game.map.thief.talents')
local A=require('game.map.thief.auxiliary')
local E=require('game.map.thief.effects')
local F=C.flow
local plan=F.coop
local R={talents=T,auxiliary=A,effects=E}
local currencies={'gold','lumber','kills','diamonds','shards'}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
function R.active(s) return s and s.status=='playing' end
function R.gold_income(s,amount)
 local chance=s.vars and s.vars['黄金暴击概率'] or 0
 local crit=chance>0 and T.random(s,10000)<=chance*100
 if crit then amount=amount*(1+(s.vars['黄金暴击加成'] or 0)/100) end
 return math.floor(amount),crit
end
function R.transact(s,delta,reason,options)
 if not R.active(s) or s.cleared then return false,'本局资源已结算' end
 for k,n in pairs(delta) do local allowed=false;for _,id in ipairs(currencies) do if k==id then allowed=true end end;if not allowed or not finite(n) or s[k]+n< -1e-8 then return false,'资源不足' end end
 if s.lumber_overdraft and (delta.lumber or 0)>0 and not (type(options)=='table' and options.raw_resources) then local copy={};for k,n in pairs(delta) do copy[k]=n end;copy.kills=(copy.kills or 0)+copy.lumber*10;copy.lumber=0;delta=copy end
 for _,k in ipairs(currencies) do local n=delta[k];if n and n~=0 then
  if k=='gold' and n>0 and not (type(options)=='table' and (options.gold_resolved or options.raw_resources)) then n=R.gold_income(s,n) end
  local previous=s[k]
  s[k]=math.max(0,previous+n)
  if n>0 and k=='lumber' then s[k]=math.max(previous,math.min(s[k],F.initial.resource_cap)) end
  n=s[k]-previous;local t=s.totals[k] or {earned=0,spent=0};s.totals[k]=t
  if n>0 then t.earned=t.earned+n else t.spent=t.spent-n end
  local last=s.ledger[#s.ledger]
  if last and last.key==k and last.reason==reason and last.time==s.elapsed then last.amount,last.balance=last.amount+n,s[k]
  else s.ledger[#s.ledger+1]={key=k,amount=n,balance=s[k],reason=reason,time=s.elapsed};if #s.ledger>120 then table.remove(s.ledger,1) end end
 end end
 -- 大额单次收入也保留全部余数。常规收入仍由每秒时钟整批兑换。
 if (delta.gold or 0)>0 and s.gold>=F.initial.resource_cap and not (type(options)=='table' and options.raw_resources) then
  R.exchange(s)
 end
 return true
end
-- 黄金价格仍以黄金显示。短缺部分由钻石补足，找零不触发收入暴击。
function R.payment(s,delta)
 local short=-(delta.gold or 0)-s.gold
 local rate=R.exchange_rate(s)
 if short<=0 then
  local need=-(delta.diamonds or 0)-s.diamonds
  if need<=0 or -short<need*rate then return delta end
  local cost={};for k,v in pairs(delta) do cost[k]=v end
  cost.gold=(cost.gold or 0)-need*rate;cost.diamonds=cost.diamonds+need
  return cost,nil,need
 end
 local n=math.ceil(short/rate)
 local cost={};for k,v in pairs(delta) do cost[k]=v end
 cost.gold=cost.gold+n*rate;cost.diamonds=(cost.diamonds or 0)-n
 return cost,n
end
function R.pay(s,delta,reason)
 local cost=R.payment(s,delta)
 return R.transact(s,cost,reason,{gold_resolved=true})
end
function R.progress(s,id,n) local q=s.quests[id];if R.active(s) and q and not q.claimed then q.progress=q.progress+(n or 1) end end
local function random(s,n) return T.random(s,n) end
local function shuffle(s,pool,limit) local result={};while #pool>0 and #result<(limit or F.growth.options) do result[#result+1]=table.remove(pool,random(s,#pool)) end;return result end
local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end;R.count=count
function R.has(s,name)
 local id=C.skill_names[name];if id then return s.skills[id] end
 local auxiliary=C.auxiliary_names[name];if auxiliary and s.auxiliary[auxiliary] then return true end
 for _,key in ipairs(s.evolutions) do if C.heroes[key].ability==name or C.heroes[key].name==name then return true end end;return false
end
local function requirement(s,req) if not req then return true end;if type(req)=='string' then return R.has(s,req) end;for _,name in pairs(req) do if R.has(s,name) then return true end end;return false end
function R.reward_skills(s)
 local pool={};for _,id in ipairs(C.skill_order) do
  -- 参考学习技能模版未配置最高等级时采用其原有的9999999上限。
  local cap=C.plan.types['技能类型'].A011['最高等级'] or 9999999
  if s.skills[id] and (s.skill_levels[id] or 0)<cap then pool[#pool+1]=id end
 end;return pool
end
function R.skill_options(s) return math.min(4,F.growth.options+(E.get(s,'博学之书')>0 and 1 or 0)) end
function R.pool(s,kind)
 local pool={}
 if kind=='skill' then
  if count(s.skills)<F.growth.skill_limit then for _,id in ipairs(C.skill_order) do if not s.skills[id] and (id~='critical' or s.difficulty>1) then pool[#pool+1]=id end end end
  if count(s.skills)>0 then for _,id in ipairs(R.pool(s,'auxiliary')) do pool[#pool+1]='&'..id end end
  for _,id in ipairs(R.pool(s,'enhancement')) do pool[#pool+1]='@'..id end
 elseif kind=='auxiliary' then if count(s.auxiliary)<s.auxiliary_limit then for _,id in ipairs(C.auxiliary_order) do if not s.auxiliary[id] then pool[#pool+1]=id end end end
 elseif kind=='evolution' then for _,id in ipairs(C.hero_order) do if not s.heroes[id] and not (C.heroes[id].excludes and s.heroes[C.heroes[id].excludes]) then pool[#pool+1]=id end end
 elseif kind=='enhancement' then for _,id in ipairs(C.sorted(C.enhancements)) do local d=C.enhancements[id];local unlocked=true
  if d.unlock then local key,n=d.unlock:match('^(.-)，(%d+)');if key then unlocked=(s.vars[key] or 0)>=tonumber(n) end end
  if d.requires_enhancement then unlocked=unlocked and (s.enhancement_counts[d.requires_enhancement] or 0)>0 end
  if unlocked and (R.has(s,d.owner) or d.owner=='通用' and count(s.skills)>=F.growth.skill_limit and count(s.auxiliary)>=s.auxiliary_limit) and (s.enhancement_counts[id] or 0)<d.cap and requirement(s,d.requires) then pool[#pool+1]=id end end
 elseif kind=='hex' then for _,id in ipairs(C.sorted(C.hexes)) do local d=C.hexes[id];if not s.hexes[id] and requirement(s,d.requires) and (id~='奖励关卡' or s.wave<=15) and (id~='一克拉宝袋' or s.wave<=10) and (id~='神器传送门' or s.hex_completed>=2) and (id~='超前沙漏' or count(s.skills)>0) then pool[#pool+1]=id end end
 elseif kind=='chest' then pool=C.sorted(C.chests)
 elseif kind=='reward_chest' then
  for _,id in ipairs(C.sorted(C.reward_chests)) do if not C.reward_chests[id].skill_level or #R.reward_skills(s)>0 then pool[#pool+1]=id end end
 else local data=kind=='rare' and C.rare or C.upgrades;for i=1,#data do pool[#pool+1]=i end end;return pool
end
function R.enqueue(s,kind)
 if not R.active(s) or kind=='talent' then return end;local pool=R.pool(s,kind)
 if #pool==0 then if kind=='skill' or kind=='auxiliary' then return R.enqueue(s,'enhancement') end;if kind=='enhancement' then return R.enqueue(s,'upgrade') end;return false end
 local options
 if kind=='auxiliary' then options={};while #options<F.growth.options and #pool>0 do local total=0;for _,id in ipairs(pool) do total=total+(C.auxiliary[id].weight or 100) end;local roll=random(s,total);for i,id in ipairs(pool) do roll=roll-(C.auxiliary[id].weight or 100);if roll<=0 then options[#options+1]=table.remove(pool,i);break end end end
 elseif kind=='skill' or kind=='enhancement' then
  local fresh,enh,common={},{},{}
  local limit=kind=='skill' and R.skill_options(s) or F.growth.options
  for _,key in ipairs(pool) do
   local is_enh=kind=='enhancement' or key:sub(1,1)=='@';local id=kind=='enhancement' and key or key:sub(2)
   if is_enh then if C.enhancements[id].owner=='通用' then common[#common+1]=key else enh[#enh+1]=key end else fresh[#fresh+1]=key end
  end
  local only_common=#enh==0
  for _,key in ipairs(common) do if only_common or random(s,100)<=F.growth.common_chance then enh[#enh+1]=key end end
  options={}
  if s.difficulty==1 and s.first_skill_guarantee then
   for i,key in ipairs(enh) do local id=kind=='enhancement' and key or key:sub(2);local d=C.enhancements[id];if d.owner==s.first_skill_guarantee and d.quality==3 then options[#options+1]=table.remove(enh,i);break end end
  end
  while #options<limit and (#fresh>0 or #enh>0) do
   local source=(#enh>0 and (#fresh==0 or random(s,2)==1)) and enh or fresh
   local weights,total={},0
   local tiers={};local tier_total=0
   if source==enh then
    for _,key in ipairs(source) do local id=kind=='enhancement' and key or key:sub(2);tiers[C.enhancements[id].quality]=true end
    for tier=1,3 do if tiers[tier] then tier_total=tier_total+F.growth.enhancement_weights[tier] end end
    if tier_total>0 then local roll=random(s,tier_total);for tier=1,3 do if tiers[tier] then roll=roll-F.growth.enhancement_weights[tier];if roll<=0 then tiers.selected=tier;break end end end end
   end
   for i,key in ipairs(source) do
    local weight=100
    if source==enh then local id=kind=='enhancement' and key or key:sub(2);weight=(not tiers.selected or C.enhancements[id].quality==tiers.selected) and 1 or 0
    elseif key:sub(1,1)=='&' then weight=C.auxiliary[key:sub(2)].weight or 100
    else weight=C.skills[key].raw['出现权重'] or 100 end
    weights[i]=weight;total=total+weight
   end
   if total==0 then for i=1,#source do weights[i]=1 end;total=#source end
   local draw=random(s,total)
   for i=1,#source do draw=draw-weights[i];if draw<=0 then options[#options+1]=table.remove(source,i);break end end
  end
 else options=shuffle(s,pool,kind=='evolution' and math.min(5,F.growth.options+(s.vars['英雄进化选项'] or 0)) or kind=='reward_chest' and F.reward_chest.options or F.growth.options) end
 if kind=='upgrade' and s.difficulty==1 and not s.first_upgrade_offered then
  s.first_upgrade_offered=true;local target;for i,d in ipairs(C.upgrades) do if d.name=='强化-多重数量' then target=i end end
  if target then for i=2,#options do if options[i]==target then options[i]=options[1] end end;options[1]=target end
 end
 if #options==0 then return R.enqueue(s,'upgrade') end
 local q={kind=kind,options=options}
 if kind=='reward_chest' then
  for _,id in ipairs(options) do if C.reward_chests[id].skill_level then local skills=R.reward_skills(s);q.skill_id=skills[random(s,#skills)];break end end
 end
 s.next_choice=s.next_choice+1;q.id=s.next_choice;s.choices[#s.choices+1]=q;return true
end
function R.new(id,seed)
 local stats={};for _,key in pairs(E.map) do stats[key]=0 end
 local s={id=id,shards=0,expedition=0,mutations={},resonance={},buffs={},damage_total=0,damage_by_type={},artifact_progress={},status='playing',gold=0,lumber=0,kills=0,diamonds=0,totals={},ledger={},inventory={},slots=F.initial.slots,next_item=0,
 workers=F.initial.workers,cargo=F.initial.cargo,cargo_level=0,multishot=1,book=0,investment=0,stats=stats,vars={['黄金暴击加成']=100},skills={},skill_levels={},skill_free=F.growth.initial_skill_free,skill_selection_level=1,auxiliary={},auxiliary_limit=F.initial.auxiliary_limit,income_period=1000,income_accumulator=0,
 quests={},choices={},next_choice=0,seed=seed or id*7919,lives=C.lives,deaths=0,actual_kills=0,wave=0,remaining=C.preparation,elapsed=0,difficulty=F.match.default_difficulty,mode='normal',mode_selected=false,mode_left=F.match.mode_seconds,
 challenge='locked',challenge_id=0,main_completed=0,main_stage=0,evolutions={},heroes={},evolution_unlocked=0,hex_completed=0,hexes={},swallowed=0,challenge_units={},tech={},enhancement_counts={},reward_counts={},
 artifacts={},kill_counts={},kill_shop_total=0,kill_refreshes=F.shops.kill_refreshes,kill_refresh_left=F.shops.kill_refresh_seconds,auto=false,stand=false,evolved=false,building_kills={},chest_xp=0,chest_need=F.growth.chest_need,chest_total=0,evolution_refreshes=F.growth.evolution_refreshes,hex_refreshes=F.growth.hex_refreshes,blind_bought=0,blind_drawn={}}
 for _,q in ipairs(C.quests) do s.quests[q.id]={progress=0,claimed=false} end
 R.transact(s,{gold=F.initial.gold,lumber=F.initial.lumber,kills=F.initial.kills,diamonds=F.initial.diamonds},'开局资源');T.offer(s);return s
end
function R.grant_skill(s,n) if not R.active(s) then return false end;s.skill_free=(s.skill_free or 0)+(n or 1);return true end
local function reward_choice(s,kind) if kind=='skill' then return R.grant_skill(s) end;return R.enqueue(s,kind) end
function R.apply(s,text,extra,multiplier) return E.apply(s,text,extra,multiplier,R.transact,reward_choice) end
function R.description(s,kind,id)
 if kind=='skill' and type(id)=='string' and id:sub(1,1)=='@' then return C.enhancements[id:sub(2)] end
 if kind=='skill' and type(id)=='string' and id:sub(1,1)=='&' then return C.auxiliary[id:sub(2)] end
 local pools={skill=C.skills,auxiliary=C.auxiliary,evolution=C.heroes,enhancement=C.enhancements,hex=C.hexes,rare=C.rare,upgrade=C.upgrades,chest=C.chests,reward_chest=C.reward_chests};return pools[kind] and pools[kind][id]
end
local function first_offer(s,upgrade)
 for i,q in ipairs(s and s.choices or {}) do if (q.kind=='upgrade')==upgrade then return q,i end end
end
function R.growth_offer(s)
 for i,q in ipairs(s and s.choices or {}) do if q.kind=='reward_chest' then return q,i end end
 for i,q in ipairs(s and s.choices or {}) do if q.skill_session then return q,i end end
 return first_offer(s,false)
end
function R.skill_offer(s) for i,q in ipairs(s and s.choices or {}) do if q.skill_session then return q,i end end end
function R.upgrade_offer(s) return first_offer(s,true) end
function R.kind_offer(s,kind)
 for i,q in ipairs(s and s.choices or {}) do if q.kind==kind then return q,i end end
end
function R.chest_offer(s)
 for i,q in ipairs(s and s.choices or {}) do if q.kind=='reward_chest' or q.kind=='chest' then return q,i end end
end
function R.growth_count(s) local n=0;for _,q in ipairs(s.choices) do if q.kind~='upgrade' then n=n+1 end end;return n end
local function choose_at(s,token,index,position)
 local q=s and s.choices[position];if not R.active(s) or not s.talent or not q or q.id~=token or not finite(index) or index%1~=0 or not q.options[index] then return false,'该选择已结算或选项无效' end
 local id=q.options[index];local valid=false;for _,key in ipairs(R.pool(s,q.kind)) do if key==id then valid=true end end
 if valid and q.kind=='reward_chest' and C.reward_chests[id].skill_level then
  valid=false;for _,key in ipairs(R.reward_skills(s)) do if key==q.skill_id then valid=true end end
 end
 if not valid then
  local kind=q.kind;table.remove(s.choices,position)
  if q.skill_session and #R.pool(s,'skill')==0 then
   if q.skill_free_used then R.grant_skill(s) else R.transact(s,{lumber=q.skill_cost or 0},'失效技能选择退款',{raw_resources=true}) end
   return false,'候选已失效，已退还本次消耗'
  end
  R.enqueue(s,kind)
  if q.skill_session then local next=s.choices[#s.choices];if next then next.skill_session=true;next.skill_cost=q.skill_cost;next.skill_free_used=q.skill_free_used end end
  return false,'候选已更新，请重新打开成长选择'
 end
 if q.kind=='auxiliary' and count(s.skills)==0 then return false,'先学习至少一个普通技能' end
 if q.kind=='skill' and type(id)=='string' and id:sub(1,1)=='@' then q.kind='enhancement';id=id:sub(2) end
 if q.kind=='skill' and type(id)=='string' and id:sub(1,1)=='&' then q.kind='auxiliary';id=id:sub(2) end
 table.remove(s.choices,position)
 if q.kind=='skill' then s.skills[id]=true;s.skill_levels[id]=1;s.vars[C.skills[id].name..'等级']=1;if not s.first_skill_learned then s.first_skill_learned=id;s.first_skill_guarantee=C.skills[id].name end;if id=='critical' then s.stats.crit=s.stats.crit+5 elseif id=='fire' then s.stats.combo=s.stats.combo+15 end
  R.resonate(s)
 elseif q.kind=='auxiliary' then A.learn(s,id)
 elseif q.kind=='evolution' then s.heroes[id]=true;s.evolutions[#s.evolutions+1]=id;s.evolved=true;s.evolution_pending=false
  if #s.evolutions==2 then s.class_title=C.heroes[s.evolutions[1]].name..' · '..C.heroes[id].name end
  local bonus=({AB06='spell',AB07='physical',AB08='evasion',AB17='combo'})[id]
  if bonus then s.stats[bonus]=s.stats[bonus]+E.eval(s,C.heroes[id].raw.TriggerSystemData.jl.Value[1])end
  if id=='AB06'then s.conversion='法术'elseif id=='AB07'then s.conversion='物理'end
 elseif q.kind=='hex' then R.apply_hex(s,id);s.hex_pending=false
 elseif q.kind=='chest' then R.apply_chest(s,id,q.qualities and q.qualities[index] or q.quality or 1)
 elseif q.kind=='reward_chest' then
  local d=C.reward_chests[id]
  if d.skill_level then local key=q.skill_id;s.skill_levels[key]=(s.skill_levels[key] or 0)+1;s.vars[C.skills[key].name..'等级']=s.skill_levels[key]
  else R.apply(s,d.effect) end
 elseif q.kind=='enhancement' then
  local enhancement=C.enhancements[id]
  s.enhancement_counts[id]=(s.enhancement_counts[id] or 0)+1
  R.apply(s,enhancement.effect)
  if enhancement.owner==s.first_skill_guarantee and enhancement.quality==3 then s.first_skill_guarantee=nil end
  for key,skill in pairs(C.skills) do
   if s.skills[key] then
    local level_key=skill.name..'等级'
    local level=math.max(1,s.vars[level_key] or s.skill_levels[key] or 1)
    s.skill_levels[key]=level
    s.vars[level_key]=level
   end
  end
 else local d=R.description(s,q.kind,id);s.reward_counts[d.name]=(s.reward_counts[d.name] or 0)+1;local multiplier=1
  if q.kind=='upgrade' and (s.blind_box or 0)>0 and index==1 then multiplier=4;s.blind_box=s.blind_box-1 end
  if d.name=='超稀有-基地满血' then s.base_heal=true;s.stats.attributes=s.stats.attributes+3000 else R.apply(s,d.effect,{lv=s.reward_counts[d.name],lv2=s.reward_counts[d.name],pz=q.quality or 1},multiplier) end
 end
 if q.skill_session then s.skill_selection_level=(s.skill_selection_level or 1)+1 end
 return true,'已选择：'..R.description(s,q.kind,id).name
end
function R.choose(s,token,index)
 local q,position=R.growth_offer(s)
 local skill,skill_position=R.skill_offer(s);if skill and skill.id==token then return choose_at(s,token,index,skill_position) end
 -- 保留旧调用选择队首奖励的兼容性；新成长UI跳过独立普通强化。
 return choose_at(s,token,index,q and q.id==token and position or 1)
end
function R.choose_upgrade(s,token,index)
 local q,position=R.upgrade_offer(s)
 if not q or q.id~=token then return false,'该强化选择已结算或过期' end
 return choose_at(s,token,index,position)
end
function R.choose_evolution(s,token,index)
 local q,position=R.kind_offer(s,'evolution')
 if not q or q.id~=token then return false,'进化选择已结算或过期' end
 return choose_at(s,token,index,position)
end
function R.choose_hex(s,token,index)
 local q,position=R.kind_offer(s,'hex')
 if not q or q.id~=token then return false,'海克斯选择已结算或过期' end
 return choose_at(s,token,index,position)
end
function R.choose_chest(s,token,index)
 local q,position=R.chest_offer(s)
 if not q or q.id~=token then return false,'宝箱选择已结算或过期' end
 return choose_at(s,token,index,position)
end
function R.choose_talent(s,token,index) return T.choose(s,token,index,R.enqueue) end
function R.claim(s)
 if not R.active(s) then return false end;local n=0;for _,d in ipairs(C.quests) do local q=s.quests[d.id];if q.progress>=d.goal and not q.claimed then q.claimed=true;R.transact(s,{gold=d.gold or 0,kills=d.kills or 0},'任务：'..d.name);s.stats.attributes=s.stats.attributes+(d.attributes or 0);if d.choice then reward_choice(s,d.choice) end;n=n+1 end end
 return n>0,n>0 and ('已领取'..n..'项任务奖励') or '暂无可领取奖励',n
end
function R.inventory_count(s)
 local n=0;for _,entry in ipairs(s.inventory) do if entry.carried~=false then n=n+1 end end;return n
end

R.unique_equipment={gem=true,gloves=true,staff=true,wand=true}
function R.has_equipment(s,id,except_uid)
 if id=='gem' and s.swallowed>0 then return true end
 if not R.unique_equipment[id] then return false end
 for _,entry in ipairs(s.inventory) do
  if entry.id==id and entry.uid~=except_uid and entry.carried~=false then return true end
 end
 return false
end
function R.buy(s,id,drop_level)
 local d=C.equipment[id];if not R.active(s) or not d or d.loot and (not drop_level or not d.levels[drop_level]) then return false,'无效商品' end
 if R.has_equipment(s,id) then return false,'背包已有'..d.name..'，每种只能携带一个，未扣款' end
 if R.inventory_count(s)>=s.slots then return false,'装备栏已满' end;if not d.loot and not R.pay(s,{gold=-d.price},'购买'..d.name) then return false,'黄金不足' end
 s.next_item=s.next_item+1;s.inventory[#s.inventory+1]={id=id,level=drop_level or 1,uid=s.next_item,shape=id=='gloves' and 1 or nil};R.progress(s,id);return true,'已获得'..d.name
end
function R.item(s,uid) for i,it in ipairs(s.inventory) do if it.uid==uid then return it,i end end end
function R.upgrade_cost(s,it) local d=C.equipment[it.id];if d.loot or it.level>=d.cap then return end;local old,new=d.levels[it.level],d.levels[it.level+1];return {gold=old.gold-new.gold,diamonds=old.diamonds-new.diamonds} end
function R.upgrade(s,uid)
 local it=R.item(s,uid);if not it then return false,'装备已变更' end;local delta=R.upgrade_cost(s,it);if not delta then return false,'装备已达最高等级' end;if not R.pay(s,delta,'升级'..C.equipment[it.id].name) then return false,'升级资源不足' end;it.level=it.level+1;return true,'装备升级成功'
end
function R.sell(s,uid) if not R.active(s) then return false end;local it,i=R.item(s,uid);if not it or not C.equipment[it.id] then return false,'神器不在此处出售' end;local d=C.equipment[it.id].levels[it.level];table.remove(s.inventory,i);R.transact(s,{gold=d.gold*.5,diamonds=d.diamonds*.5},'出售装备',{gold_resolved=true});return true,'返还当前装备成本50%' end
local aliases={investment='KA01',multishot='KA02',worker='KA03',cargo='KA13',book='KA10'};R.tech_aliases=aliases
-- XLS 的满级替换同样定义研究路径（如暴击几率→暴击伤害）；流程表可显式补充或覆盖。
R.tech_requires={}
local tech_names={};for id,d in pairs(C.tech) do tech_names[d.name]=id end
for id,d in pairs(C.tech) do
 local next_id=tech_names[d.raw['满级自动删除']]
 if next_id then R.tech_requires[next_id]=id end
end
for id,prev in pairs(F.shops.tech_requires) do R.tech_requires[id]=prev end
function R.tech_count(s)
 local n=0;for _,id in ipairs(C.tech_order) do n=n+math.min(C.tech[id].cap,math.max(0,s.tech[id] or 0)) end;return n
end
function R.tech_status(s,id)
 id=aliases[id] or id;local d=C.tech[id]
 if not d then return {available=false,reason='未知科技'} end
 local level=s.tech[id] or 0
 local result={id=id,level=level,cap=d.cap,cost=level<d.cap and E.cost(s,d.raw,level+1) or {},available=false}
 if not R.active(s) then result.reason='对局已结束'
 elseif level>=d.cap then result.reason='已满级';result.complete=true
 elseif id=='KA01' and not s.investment_unlocked then result.reason='需要经济齿轮天赋';result.locked=true
 else
  local prev=R.tech_requires[id]
  local need=tonumber((d.raw['模拟需求'] or ''):match('研究(%d+)次任意科技'))
  if prev and (s.tech[prev] or 0)<C.tech[prev].cap then result.reason='需先完成：'..C.tech[prev].name;result.locked=true
  elseif need and R.tech_count(s)<need then result.reason='累计研究 '..R.tech_count(s)..'/'..need..' 次';result.locked=true
  else
   local payment,change,forward=R.payment(s,result.cost)
   result.exchange_gold=forward
   if change and s.diamonds<change and not d.raw['模拟钻石'] then payment,change=result.cost,nil end
   result.payment=payment;result.exchange_diamonds=change
   local missing={};for _,key in ipairs(currencies) do local amount=-(payment[key] or 0);if s[key]+1e-8<amount then missing[key]=amount-s[key] end end
   result.missing=missing;result.available=next(missing)==nil;result.reason=result.available and '可研究' or '资源不足'
  end
 end
 return result
end
function R.research(s,id)
 id=aliases[id] or id;local d=C.tech[id];local status=R.tech_status(s,id)
 if not status.available then return false,status.reason end
 local lv=status.level+1
 if not R.transact(s,status.payment,'研究：'..d.name,{gold_resolved=true}) then return false,'科技资源不足' end;s.tech[id]=lv
 if id=='KA03' then s.workers=s.workers+1;R.progress(s,'worker') else R.apply(s,d.raw['提示扩展'],{lv=lv});if id=='KA02' then R.progress(s,'multishot') elseif id=='KA10' then R.progress(s,'book') end end
 s.multishot=1+s.stats.multishot_bonus;s.cargo_level=s.tech.KA13 or 0;s.book=s.tech.KA10 or 0;s.investment=s.tech.KA01 or 0;return true,'已研究 '..d.name..' '..lv..'/'..d.cap
end
function R.exchange_rate(s)
 return ((s.vars['先天多悟'] or 0)>0 or s.talents['先天多悟']) and 950000 or C.exchange_gold
end
function R.exchange(s)
 local rate=R.exchange_rate(s)
 local n=math.floor(s.gold/rate)
 if n<1 then return false,'兑换需要'..rate..'黄金' end
 return R.transact(s,{gold=-n*rate,diamonds=n},'黄金兑换钻石')
end
function R.armor_reduction(armor,penetration)
 local effective=math.max(0,armor-(penetration or 0))
 return effective/(1000+effective)
end
function R.equipment_stats(s)
 local r={steal=1+s.stats.steal,speed=C.hero.speed+s.stats.speed,regen=s.stats.regen_percent/100,haste=s.stats.haste}
 for _,it in ipairs(s.inventory) do
  local d=C.equipment[it.id]
  if d and it.carried~=false then
   if it.id=='gloves' then
    local shape=plan.shapes[it.shape or 1]
    r[shape.stat]=r[shape.stat]+d.speed[it.level]*shape.factor
   else
    for _,k in ipairs({'steal','speed','regen','haste'}) do if d[k] then r[k]=r[k]+d[k][it.level] end end
   end
  end
 end
 return r
end
function R.steal_base(s,x) local e=s.stats.efficiency;local f=e<=150 and 1+e/100 or 2.5+2.5*(e-150)/(e+100);return math.max(0,R.equipment_stats(s).steal*(x or 1)*f) end
function R.steal(s,x) return math.floor(R.steal_base(s,x)) end
function R.unlocked(s,id)
 for i,gate in ipairs(plan.gates) do
  if id==gate then return i==1 or s.building_kills[plan.gates[i-1]]==true end
 end
 return true
end
function R.building(s,id) if not R.active(s) or not C.building_ids[id] or s.building_kills[id] or not R.unlocked(s,id) then return false end;s.building_kills[id]=true;R.progress(s,id);if id=='mine' then s.challenge='ready' elseif id=='grave' then s.evolution_unlocked=math.max(s.evolution_unlocked,1) elseif id=='castle' then s.evolution_unlocked=2 end;return true end
function R.start_challenge(s,kind)
 kind=kind or 'main';if not R.active(s) or s.challenge=='running' or s.special then return false,'已有挑战进行中' end
 if kind=='expedition' and (not s.phase_two or s.difficulty<plan.expedition.difficulty or s.expedition>=plan.expedition.stages) then return false,'高难第二阶段开放远征，每局限通关一次' end
 if kind~='main' and kind~='evolution' and kind~='hex' and kind~='swallow' and kind~='expedition' then return false,'无效挑战' end
 if kind=='main' and s.challenge~='ready' then return false,s.main_completed>=C.main_count and '主线已全部完成' or '先击杀诅咒金矿；失败后'..C.challenge.retry..'秒重试' end
 if kind=='evolution' and (s.evolution_pending or #s.evolutions>=#C.challenge.evolution_units or #s.evolutions>=s.evolution_unlocked) then return false,'击杀坟场／黑色城堡解锁对应进化，先领取上一转选择' end
 if kind=='hex' and (s.hex_completed>=#C.hex_cost or s.hex_pending or #R.pool(s,'hex')<F.growth.options) then return false,'海克斯已满、待选未领取或候选不足'..F.growth.options..'个' end
 if kind=='swallow' then local found=false;for _,it in ipairs(s.inventory) do if it.id=='gem' and it.level==C.equipment.gem.cap and it.carried~=false then found=true end end;if not found or s.swallowed>=C.challenge.swallow_limit then return false,'需要持有贪婪宝石Max，最多吞噬'..C.challenge.swallow_limit..'次' end end
 local cost=kind=='hex' and C.hex_cost[s.hex_completed+1] or kind=='swallow' and C.challenge.swallow_cost*(s.swallowed+1)^2 or 0;if not R.pay(s,{diamonds=-cost},'开始'..kind..'挑战') then return false,'钻石不足' end
 s.challenge_id=s.challenge_id+1;if kind=='main' then s.challenge='running';s.challenge_left=C.challenge.seconds else s.special={kind=kind,left=C.challenge.seconds,token=s.challenge_id,cost=cost,trial=kind=='hex' and s.hex_completed+1 or nil} end;return true,'限时'..C.challenge.seconds..'秒；英雄死亡或超时失败'..(kind=='hex' and '，挑战开始后不退款' or '')
end
function R.complete_challenge(s,token)
 if not R.active(s) or token~=s.challenge_id then return false end
 if s.special then local d=s.special;s.special=nil
  if d.kind=='evolution' then s.evolution_pending=true;R.enqueue(s,'evolution') elseif d.kind=='hex' then s.hex_completed=s.hex_completed+1;s.hex_pending=true;R.progress(s,'rune');R.enqueue(s,'hex')
  elseif d.kind=='expedition' then s.expedition=s.expedition+1;R.transact(s,{shards=plan.expedition.shards},'远征通关')
  elseif d.kind=='swallow' then local it,i;for index,row in ipairs(s.inventory) do if row.id=='gem' and row.level==C.equipment.gem.cap and row.carried~=false then it,i=row,index;break end end;if not it then R.transact(s,{diamonds=d.cost},'吞噬缺少宝石退款');return false end;s.consumed_item=it;table.remove(s.inventory,i);s.swallowed=s.swallowed+1;s.stats.steal=s.stats.steal+C.equipment.gem.steal[it.level]+C.challenge.swallow_reward end
  s.challenge_id=s.challenge_id+1;return true
 end
 if s.challenge~='running' then return false end;s.main_completed=s.main_completed+1;s.main_stage=s.main_completed//C.challenge.main_stage_size;R.apply(s,C.main[s.main_completed]['奖励'])
 local chance=E.get(s,'主线强化选择奖励概率')
 if s.main_completed%C.challenge.main_stage_size==0 and chance>0 and random(s,100)<=chance then R.enqueue(s,'upgrade') end
 R.progress(s,'challenge');s.challenge=s.main_completed>=C.main_count and 'success' or 'ready';return true
end
function R.fail_challenge(s)
 if not R.active(s) then return false end;if s.special then if s.special.kind=='swallow' then R.transact(s,{diamonds=s.special.cost},'吞噬失败退款') end;s.special=nil;s.challenge_id=s.challenge_id+1;return true end
 if s.challenge~='running' then return false end;s.challenge,s.retry_left,s.auto='cooldown',C.challenge.retry,false;s.challenge_id=s.challenge_id+1;return true
end
function R.evolve(s) return R.start_challenge(s,'evolution') end
function R.skill_price(s)
 local level=s.skill_selection_level or 1
 return math.max(0,E.eval(s,F.growth.skill_cost,{lv=level},level)*(1-math.min(100,E.get(s,'技能选择折扣'))/100))
end
function R.buy_skill(s)
 if not R.active(s) or not s.talent or s.support_mode or s.hero and not s.hero:is_alive() then return false,'当前无法进行技能选择' end
 if R.skill_offer(s) then return true,'继续本次技能选择' end
 if #R.pool(s,'skill')==0 then return false,'没有可学习或强化的技能' end
 local free=(s.skill_free or 0)>0;local cost=free and 0 or R.skill_price(s)
 if cost<0 or not finite(cost) or not R.transact(s,{lumber=-cost},free and '免费技能选择' or '技能选择消耗') then return false,'需要'..cost..'木材' end
 R.enqueue(s,'skill');local q=s.choices[#s.choices];q.skill_session=true;q.skill_cost=cost;q.skill_free_used=free
 if free then s.skill_free=s.skill_free-1 else s.skill_purchases=(s.skill_purchases or 0)+1 end
 return true,free and '已消耗1次免费技能选择' or ('已消耗'..cost..'木材，选择一项技能／专属强化')
end
function R.refresh_kill(s,free)
 if not R.active(s) or s.kills<F.shops.kill_unlock and not s.kill_shop_open then return false,'杀敌资源达到'..F.shops.kill_unlock..'后开放' end;s.kill_shop_open=true
 if free~=false then if s.kill_refreshes<1 then return false,'暂无免费刷新' end;s.kill_refreshes=s.kill_refreshes-1 elseif not R.transact(s,{kills=-F.shops.kill_refresh_cost},'杀敌商店刷新') then return false,'需要'..F.shops.kill_refresh_cost..'杀敌' end
 s.kill_options=shuffle(s,C.sorted(C.kill_shop),F.shops.kill_options);s.kill_token=(s.kill_token or 0)+1;if s.difficulty==1 and s.kill_shop_total==0 then for i=2,#s.kill_options do if s.kill_options[i]=='KD09' then s.kill_options[i]=s.kill_options[1] end end;s.kill_options[1]='KD09' end;return true
end
function R.kill_price(s,id)
 return E.eval(s,F.shops.kill_cost,{P=s.kill_shop_total})+E.eval(s,C.kill_shop[id].raw['模拟杀敌'],{lv=(s.kill_counts[id] or 0)+1})
end
function R.blind_price(s) return E.eval(s,C.plan.items['物品类型'].IC00['模拟钻石'],{P=s.blind_bought}) end
function R.buy_kill(s,token,index)
 if not R.active(s) or token~=s.kill_token or not finite(index) or index%1~=0 then return false end;local id=s.kill_options and s.kill_options[index];if not id then return false end
 local n=(s.kill_counts[id] or 0)+1;local d=C.kill_shop[id];local cost=R.kill_price(s,id);if cost<0 or not R.transact(s,{kills=-cost},'杀敌兑换：'..d.name) then return false,'需要'..cost..'杀敌' end
 s.kill_shop_total=s.kill_shop_total+1;s.kill_counts[id]=n;for i=1,#s.kill_options do s.kill_options[i]=false end
 local effect=d.raw['提示扩展']
 R.apply(s,effect,{lv=n})
 if id~='KD07' then
  s.buffs[#s.buffs+1]={effect=effect,name=d.name,level=n,expires=s.elapsed+plan.kill_buff_seconds}
 end
 return true,d.name..(id=='KD07' and ' 已领取' or ' 生效 '..plan.kill_buff_seconds..' 秒')
end
function R.buy_artifact(s,id,free,cost_override)
 local d=C.artifacts[id];if not R.active(s) or not d then return false,'无效神器' end;local n=s.artifacts[id] or 0;if n>0 and d.name~='鸡太美' and (d.name~='国王之冠' or n>=10) then return false,'已拥有该神器' end
 if not free and s.artifact_stock and not s.artifact_stock[id] and not cost_override then return false,'该神器本局未上架' end
 if not free and not R.pay(s,{diamonds=-(cost_override or E.eval(s,d.price,{lv=n+1}))},'神器：'..d.name) then return false,'神器钻石不足' end
 s.artifacts[id]=n+1;s.artifact_times=s.artifact_times or {};s.artifact_times[d.name]=s.artifact_times[d.name] or {};s.artifact_times[d.name][#s.artifact_times[d.name]+1]=s.elapsed
 R.apply(s,d.raw['提示扩展'],{lv=1});R.progress(s,'artifact');return true,'已获得 '..d.name
end
function R.apply_hex(s,id)
 local d=C.hexes[id];if not d or s.hexes[id] then return false end
 s.hexes[id]=true;R.apply(s,d.raw['效果'])
 if id=='暴君' then s.armor_zero_offset=s.hero and s.hero:get('护甲') or C.hero.armor+s.stats.armor
 elseif id=='一克拉宝袋' then R.transact(s,{diamonds=10+math.floor((s.diamonds+10)*.25)},'一克拉宝袋')
 elseif id=='捣蛋盲盒' then s.blind_box=3
 elseif id=='躺平能力提升' then s.stats.kill_income=s.stats.kill_income+40
 elseif id=='武力经文' then s.stats.attack_max=s.stats.attack_max+(s.hero and s.hero:get('攻击') or C.hero.attack+s.stats.attack)*A.multishot(s)
 elseif id=='透支技能点' then R.grant_skill(s,10);s.lumber_overdraft=true
 elseif id=='超前沙漏' then local pool={};for _,key in ipairs(C.skill_order) do if s.skills[key] then pool[#pool+1]=key end end;local key=pool[random(s,#pool)];s.skill_levels[key]=s.skill_levels[key]+3;s.vars[C.skills[key].name..'等级']=s.skill_levels[key]
 elseif id=='神器传送门' then s.pending_artifacts=s.pending_artifacts or {};local pool={};for _,key in ipairs(C.artifact_order) do if not s.artifacts[key] then pool[#pool+1]=key end end;for _=1,(random(s,100)<=35 and 2 or 1) do if #pool>0 then s.pending_artifacts[#s.pending_artifacts+1]=table.remove(pool,random(s,#pool)) end end
 elseif id=='升级卷轴' then s.level_scroll=0
 elseif id:find('质变',1,true) then A.upgrade(s,id:match('%[(.-)%]')) end
end
function R.apply_chest(s,id,quality)
 local d=C.chests[id];R.apply(s,d.effect,{pz=quality})
 local odds=({['赌黄金']={30,45},['赌木材']={30,45,60},['赌杀敌']={30,45,60}})[id]
 if odds then if random(s,100)<=odds[math.min(quality,#odds)] then local key=({['赌黄金']='gold',['赌木材']='lumber',['赌杀敌']='kills'})[id];R.transact(s,{[key]=s[key]},id) end
 elseif id=='全民木材' then s.team_lumber_reward=random(s,300)
 elseif id=='维修工' then s.base_heal=true;s.stats.attributes=s.stats.attributes+400
 elseif id=='极品属性' and random(s,100)<=50 then R.enqueue(s,'rare')
 elseif id=='质量守恒' then local n=s.kills;R.transact(s,{kills=-n,lumber=n*.06},'质量守恒')
 elseif id=='招聘' then s.workers=s.workers+1
 elseif id=='盆栽移植' then s.tree_shift=(s.tree_shift or 0)+math.max(0,quality-2)
 elseif id=='打开黑洞' then s.black_hole_until=s.elapsed+120 end
end
function R.expire_buffs(s)
 for i=#s.buffs,1,-1 do
  local d=s.buffs[i]
  if s.elapsed>=d.expires then
   R.apply(s,d.effect,{lv=d.level},-1)
   table.remove(s.buffs,i)
  end
 end
end

function R.resonate(s)
 for i,school in ipairs(plan.schools) do
  local learned=0
  for _,id in ipairs(school.ids) do if s.skills[id] then learned=learned+1 end end
  local on=learned>=2
  if on~=not not s.resonance[i] then
   R.apply(s,school.effect,nil,on and 1 or -1)
   s.resonance[i]=on
  end
 end
end
function R.build(s,action,a,b)
 if not R.active(s) or s.cleared or s.support_mode then return false,'当前无法构筑' end
 if action=='core' and not s.core and plan.cores[a] then
  s.core=a;R.apply(s,plan.cores[a].effect)
  return true,'核心已选定 · '..plan.cores[a].name
 elseif action=='mutate' and s.skills[a] and (s.skill_levels[a] or 0)>=plan.mutation.level and not s.mutations[a] and (b==1 or b==2) then
  s.mutations[a]=b;R.progress(s,'mutate')
  return true,C.skills[a].name..' · '..(b==1 and '强攻' or '汲取')
 elseif action=='forge' and s.phase_two and s.expedition==plan.expedition.stages and not s.forged then
  if not R.transact(s,{shards=-plan.expedition.price},'融合神器') then return false,'远征币不足' end
  s.forged=true;R.apply(s,plan.expedition.effect)
  return true,'融合神器 · 星陨之心 '..plan.expedition.effect
 end
 return false,'条件未满足，或本局已选定'
end
function R.finish(s,won,reason) if not R.active(s) then return false end;s.status,s.result,s.auto=won and 'victory' or 'defeat',reason,false;return true end
function R.reroll(s,token)
 local q=R.growth_offer(s)
 for _,offer in ipairs(s and s.choices or {}) do if offer.id==token and (offer.kind=='evolution' or offer.kind=='hex') then q=offer;break end end
 if not R.active(s) or not q or q.id~=token then return false,'选择已过期' end
 local key=q.kind=='evolution' and 'evolution_refreshes' or q.kind=='hex' and 'hex_refreshes'
 if not key or s[key]<=0 then return false,'没有对应刷新次数' end
 local pool=R.pool(s,q.kind);if #pool<F.growth.options then return false,'候选不足' end
 s[key]=s[key]-1;s.next_choice=s.next_choice+1;q.id=s.next_choice;q.options=shuffle(s,pool,F.growth.options);return true,'候选已刷新'
end
return R
