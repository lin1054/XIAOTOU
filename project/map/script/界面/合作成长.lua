-- 只生成本地可读的条目。抽取、购买和奖励由 engine.action 在同步端校验。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local P=require 'game.map.thief.progression'
local plan=C.flow.coop
local Field=require 'game.map.thief.loot_field'
local V={}
local function gold(text) return '|cffffd878'..text..'|r' end
local function green(text) return '|cff7feb89'..text..'|r' end
local function card(list,name,desc,action,a,b)
 list[#list+1]={text=gold(name)..'|n'..desc,action=action,a=a,b=b}
end
local function link(list,tab,name,desc)
 card(list,name,desc)
 list[#list].link=tab
end
function V.name(it)
 local d=C.equipment[it.id]
 return d.loot and plan.chest.quality[it.level]..'·'..d.name or d.name
end
function V.bag(s,fmt)
 local list={}
 local title='装备管理 · '..R.inventory_count(s)..'/'..s.slots..' 格'
 local _,count=Field.slots(s)
 if s.swallowed>0 then title=title..' · 主装已吞噬' end
 card(list,'召唤装备宝箱',plan.chest.cost..' 金币 · 战区随机出现 1 至 5 级宝箱|n击破后装备放在草地','summon')
 link(list,'field','召箱装备区 · '..count..'/'..Field.capacity,'查看草地、取回装备或同名合成')
 local gear={}
 for _,it in ipairs(s.inventory) do
  if it.carried~=false then
   if it.artifact then
    local n=s.artifact_progress[it.id] or 0
    card(list,C.artifacts[it.id].name,'击杀成长 '..n..'/'..plan.artifact_kills*plan.artifact_cap..' · 最终伤害 +'..(n//plan.artifact_kills)*plan.artifact_bonus..'%|n'..
     (it.id=='IC04' and '点击购买下一层' or '佩戴时生效'),it.id=='IC04' and 'use_item' or nil,it.uid)
   else
    local d=C.equipment[it.id]
    local cost=R.upgrade_cost(s,it)
    if it.id=='gloves' then link(list,'shape','副装 · '..plan.shapes[it.shape or 1].name,'点击切换塑形方向，保留强化等级') end
    if d.loot then
     card(list,V.name(it),'第 '..it.level..' 阶 · '..(it.level==d.cap and green('已满阶') or '同名合成，优先用背包，再用草地'),it.level<d.cap and 'merge' or nil,it.uid)
    else
     local desc=cost and ('升级 · '..(cost.gold<0 and fmt(-cost.gold)..' 金币 ' or '')..(cost.diamonds<0 and fmt(-cost.diamonds)..' 钻石' or '')) or green('满阶')
     card(list,d.name..' '..it.level..'/'..d.cap,desc,cost and 'use_item' or nil,it.uid)
    end
    gear[#gear+1]=it
   end
  end
 end
 for _,it in ipairs(gear) do
  local row=C.equipment[it.id].levels[it.level]
  card(list,'出售 · '..V.name(it),'回收 '..fmt(row.gold*.5)..' 金币 / '..fmt(row.diamonds*.5)..' 钻石','sell',it.uid)
 end
 return title,list
end
local function field_catalog(s,fmt)
 local slots,count=Field.slots(s)
 local groups,order,list={},{},{}
 for i=1,Field.capacity do
  local it=slots[i]
  if it then
   local key=it.id..':'..it.level
   if not groups[key] then
    groups[key]={item=it,count=0}
    order[#order+1]=groups[key]
   end
   groups[key].count=groups[key].count+1
  end
 end
 for _,group in ipairs(order) do
  local it=group.item
  local d=C.equipment[it.id]
  local value=d[d.stat][it.level]
  local effect=d.label..' +'..fmt(d.stat=='regen' and value*100 or value)..(d.stat=='steal' and '' or '%')
  card(list,'取回 · '..V.name(it)..' ×'..group.count,effect..'|n点击将一件放入背包','take_loot',it.uid)
  if group.count>=2 and it.level<d.cap then
   card(list,'合成 · '..V.name(it),'消耗草地上两件同名同阶装备|n随机升一阶，成品留在草地','merge_field',it.uid)
  end
 end
 if count==0 then card(list,'草地上暂无装备','按 F7 召唤装备宝箱，在战区击破后掉落') end
 return '召箱装备区 · '..count..'/'..Field.capacity..'    背包 '..R.inventory_count(s)..'/'..s.slots,list,'bag'
end
function V.catalog(s,tab,fmt)
 local list={}
 local function get(key) return P.get(s,key) end
 local balance=' · '..get('coins')..' 养成币'
 if tab=='bag' then return V.bag(s,fmt)
 elseif tab=='field' then return field_catalog(s,fmt)
 elseif tab=='shape' then
  for _,entry in ipairs(s.inventory) do
   if entry.id=='gloves' and entry.carried~=false then
    local value=C.equipment.gloves.speed[entry.level]
    for i,d in ipairs(plan.shapes) do
     local n=value*d.factor
     card(list,d.name..(entry.shape==i and ' · 生效中' or ''),d.label..' +'..fmt(d.stat=='regen' and n*100 or n)..(d.stat=='steal' and '' or '%'),'shape',entry.uid,i)
    end
   end
  end
  return '副装塑形 · 免费切换',list,'bag'
 elseif tab=='core' then
  if not s.core then
   for i,d in ipairs(plan.cores) do card(list,d.name,d.effect..'|n'..d.hint..'|n确认后本局锁定','core',i) end
  end
  local m=plan.mutation
  for _,id in ipairs(C.skill_order) do
   if s.skills[id] then
    local skill=C.skills[id].name
    if s.mutations[id] or (s.skill_levels[id] or 0)<m.level then
     card(list,skill,s.mutations[id] and green(s.mutations[id]==1 and '已选强攻' or '已选汲取') or '技能 '..m.level..' 级解锁终极变异')
    else
     card(list,skill..' · 强攻','本技能伤害 +'..m.burst..'%','mutate',id,1)
     card(list,skill..' · 汲取','命中回复 '..m.drain..'% 生命，每 '..m.delay..' 秒一次','mutate',id,2)
    end
   end
  end
  for i,row in ipairs(plan.schools) do
   local names={};for j,id in ipairs(row.ids) do names[j]=s.skills[id] and green(C.skills[id].name) or C.skills[id].name end
   card(list,row.name..(s.resonance[i] and ' · 已共鸣' or ' · 任学两项'),table.concat(names,' / ')..'|n'..row.effect)
  end
  return '核心 · '..(s.core and plan.cores[s.core].name or '三选一')..'   每个技能的变异仅可选一次',list
 elseif tab=='expedition' then
  local e=plan.expedition
  card(list,'远征 '..s.expedition..'/'..e.stages,(s.phase_two and '每关奖励 '..e.shards..' 远征币' or '难度 '..e.difficulty..' 起击败第 10 波首领开放')..'|n点击发起下一关','expedition')
  card(list,'星陨之心',s.forged and green('已融合') or ('远征通关后消耗 '..e.price..' 远征币|n'..e.effect),'forge')
  card(list,'战利品 × '..(s.trophies or 0),'点击消耗全部，每件增加 2% 本局最终伤害|n保留至通关则每件兑换 5 养成币','reset_trophy')
  return '高难远征 · 远征币 '..s.shards,list
 elseif tab=='profile' then
  local mode=s.profile and s.profile.mode
  local source=s.sandbox and '测试局' or s.archive and s.archive.save_failed and '存档未确认' or mode=='cloud' and '云记录' or mode=='local' and '单机存档' or '等待同步'
  link(list,'nodes','天赋树','五条路线 · 45 节点 · 可重置')
  link(list,'training','基础商店','24 项永久训练')
  link(list,'weapon','主武器 · '..get('weapon')..' 阶','部件洗练 / 三件套 · 锻材 '..get('steel'))
  link(list,'awaken','技能觉醒','九个技能 · 每级提升 10% 伤害')
  link(list,'collection','怪物与装备图鉴','每收集同类四项，全属性 +10')
  link(list,'market','签到与黑市','积分 '..get('points')..' · 离线收益 +'..(s.profile and s.profile.offline or 0))
  return '局外养成'..balance..' · '..source,list
 elseif tab=='nodes' or tab=='training' then
  local is_tree=tab=='nodes';local key=is_tree and 'node' or 'shop'
  for i,d in ipairs(is_tree and P.nodes or P.shop) do
   local owned=get(key..i)>0
   local label=owned and green('已点亮') or d.price..' 养成币'
   card(list,d.name..'  +'..d.amount,label,not owned and 'meta' or nil,key,i)
  end
  if is_tree then link(list,'reset','重置所有天赋','返还全部已消耗的天赋点费用') end
  return (is_tree and '天赋树 · 沿每条路线依次点亮' or '基础商店 · 每项限购一次')..balance,list,'profile'
 elseif tab=='reset' then
  card(list,'确认重置','清空 45 节点并全额返还养成币','meta','reset')
  return '重置天赋树',list,'nodes'
 elseif tab=='weapon' then
  for i,name in ipairs(P.parts) do
   local set=P.sets[get('part'..i)]
   card(list,'星锋 · '..name..' / '..(set or '未获得'),set and (({'攻击','攻速','护甲'})[i]..' +'..get('affix'..i)..'|n'..P.price(s,'reroll',i)..' 币重新洗练套装和数值') or '击败公共首领或每爬三层获得随机部件',set and 'meta' or nil,'reroll',i)
  end
  card(list,'武器加成 · 攻击 +'..(get('weapon')*20+get('steel')*5),'三个部件同套装，最终伤害 +10%|n'..(P.weapon_set(s) and green('套装已激活') or '重复部件分解为锻材'))
  return '主武器 · '..get('weapon')..' 阶'..balance,list,'profile'
 elseif tab=='awaken' then
  for i,id in ipairs(C.skill_order) do
   local n=get('skill'..i)
   card(list,C.skills[id].name..' '..n..'/5','技能伤害 +'..10*n..'% · '..(n==5 and '满级' or P.price(s,'skill',i)..' 币觉醒'),n<5 and 'meta' or nil,'skill',i)
  end
  return '技能觉醒'..balance,list,'profile'
 elseif tab=='collection' then
  local function row(k,i,name) card(list,name,get(k..i)>0 and green('已收集') or '待收集') end
  for i,w in ipairs(C.waves) do row('monster',i,w['名字']) end
  for rank=1,plan.chest.cap do
   for j,id in ipairs(C.loot_order) do row('gear',(rank-1)*#C.loot_order+j,V.name({id=id,level=rank})) end
  end
  return '图鉴 · 怪物 '..P.collection(s,'monster')..'/'..C.wave_count..'  装备 '..P.collection(s,'gear')..'/'..#C.loot_order*plan.chest.cap,list,'profile'
 elseif tab=='market' then
  local day=s.profile and s.profile.day
  card(list,'每日签到',not day and '等待平台时间' or get('sign')>=day and green('今日已领') or '领取 '..(plan.profile.sign+(get('starter')==0 and plan.profile.newcomer or 0))..' 养成币','meta','sign')
  local target=P.milestones[get('milestone')+1]
  card(list,'成就积分 '..get('points'),target and ('达到 '..target..' 分领取 '..target..' 养成币') or '已全部领取','meta','milestone')
  for i,d in ipairs(P.market) do
   local period=day and P.period(s,i)
   local label=not day and '等待平台时间' or get('market'..i)>=period and green('本期已购') or d.price..' 养成币'
   card(list,d.name,'锻材 +'..d.amount..' · '..label,'meta','market',i)
  end
  return '黑市 · 每期限购一次'..balance,list,'profile'
 end
end
return V
