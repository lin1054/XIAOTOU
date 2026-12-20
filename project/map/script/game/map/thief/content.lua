local D=require('game.map.thief.plan_data')
local EnemyReference=require('game.map.thief.monster_reference')
local function sorted(t) local a={};for k in pairs(t) do a[#a+1]=k end;table.sort(a);return a end
local function clean(t) return (t or ''):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('|n','\n') end
return function(C)
 C.version='合作防守 RPG';C.plan=D;C.sorted=sorted;C.clean=clean
 for id,raw in pairs(D.units['怪物']) do local unit=D.units['单位类型'][raw.thief_reference_id or id] or {};for _,key in ipairs({'模型','图标','投射物','投射物速率','投射物弧度','武器类型','技能'}) do if raw[key]==nil then raw[key]=unit[key] end end;raw['模型大小']=raw['模型大小'] or unit['模型缩放'] end
 -- Import only enemy appearance/abilities; current HP, rewards and flow remain
 -- authoritative. The runtime never reads the external reference directory.
 for id,raw in pairs(D.units['怪物']) do
  local template=raw.thief_reference_id or id
  local reference=EnemyReference.units[template]
  if reference then
   raw.thief_reference_id=template
   for _,key in ipairs({'模型','模型大小','图标','投射物','投射物速率','投射物弧度','武器类型','技能','高度','飞行高度','动画-行走速度','攻击动作'}) do
    if reference[key]~=nil then raw[key]=reference[key] end
   end
  end
 end
 for id,reference in pairs(EnemyReference.skills_by_id) do D.types['技能类型'][id]=reference end
 local F=require('game.map.thief.flow')(D.xlsx);C.flow=F
 C.initial_gold=F.initial.gold;C.initial_kills=F.initial.kills;C.revive_seconds=F.match.revive_seconds;C.lives=math.huge
 C.hero=F.hero;C.exchange_gold=F.shops.exchange_gold
 C.difficulties=D.difficulties['难度数据'];C.difficulty_count=#sorted(C.difficulties)
 C.preparation=math.max(F.match.preparation_base-F.match.default_difficulty,F.match.preparation_min)
 C.spawn_interval=F.spawn.interval;C.max_enemies=F.spawn.max_cap
 C.waves={};C.boss_waves={};C.resource_challenges={}
 for n,row in ipairs(F.waves) do C.waves[n]=D.units['怪物'][row.unit] end
 for _,row in ipairs(F.bosses) do C.boss_waves[row.wave]=row end
 for _,row in ipairs(F.resources) do C.resource_challenges[row.id]=row end
 C.wave_count=#C.waves;C.main={}
 local plan=F.coop
 local source=D.main['主线挑战']
 -- 原始表保留为导入来源，按完整阶段抽取。短表可直接用于单独调试。
 if #source==15*plan.source_stage_size then
  for offset=0,#source-1,plan.source_stage_size do
   for _,i in ipairs(plan.main_rows) do C.main[#C.main+1]=source[offset+i] end
  end
 else C.main=source end
 C.main_count=#C.main
 C.main_stages=math.ceil(C.main_count/F.challenges.main_stage_size)
 C.challenge=F.challenges;C.hex_cost=F.challenges.hex_cost;C.hex_scale=F.challenges.hex_scale
 C.quests=F.quests;C.buildings=F.buildings;C.building_ids={}
 for _,d in ipairs(C.buildings) do C.building_ids[d.id]=true end
 C.skill_order={'blizzard','chain','swarm','moon','fire','spikes','light','cut','nature'}
 C.skills={};C.skill_names={};C.enhancements={};C.cooldown_min={AB01=3,AB09=3.5,AB14=.24}
 C.auxiliary={};C.auxiliary_order={};C.auxiliary_names={}
 for name,d in pairs(D.learning['学习技能']) do
  if d.thief_id then
   C.skills[d.thief_id]={name=name,text=clean(d['效果']),raw=d,art=d['图标'],code=d.thief_code}
   C.skill_names[name]=d.thief_id;C.cooldown_min[d.thief_id]=d.thief_min_cd
  elseif d.thief_auxiliary then
   local entry=d.thief_auxiliary
   C.auxiliary[entry.id]={name=name,text=clean(d['效果']),art=d['图标'],weight=d['出现权重'],
    legacy_name=entry.legacy_name,tuning=entry.tuning}
   C.auxiliary_order[entry.index]=entry.id
   C.auxiliary_names[name]=entry.id
   C.auxiliary_names[entry.legacy_name]=entry.id
  elseif d['强化技能'] then
   C.enhancements[name]={name=name:gsub('_强化效果','·强化'),text=clean(d['效果']),effect=d['强化技能'],owner=d['所属'],
    cap=d['最多选择次数'],quality=d['品质'],requires_enhancement=d.thief_requires_enhancement,slot=d.thief_slot}
  end
 end
 C.heroes={};C.hero_order={}
 for i=1,20 do local id=string.format('AB%02d',i);local d=D.types['技能类型'][id]
  C.hero_order[i]=id;C.heroes[id]={name=d['英雄名字'],ability=d['名字'],text=clean(d['提示扩展']),raw=d,model=d.thief_model,art=d['英雄图标'],excludes=d.thief_excludes,quality=4}
 end
 C.hexes={};for _,key in ipairs(plan.runes) do local d=D.rewards['海克斯'][key];C.hexes[key]={name=key,text=clean(d['效果']),requires=d['要求学习技能'],raw=d} end
 C.chests={};for key,d in pairs(D.rewards['伐木宝箱']) do C.chests[key]={name=key,text=clean(d['奖励']),effect=d['奖励'],raw=d,min=d['最低品质'] or 1,max=d['最高品质'] or 4} end
 C.reward_chests={};for key,d in pairs(F.reward_chest.rewards) do C.reward_chests[key]={name=d.name,text=clean(d.effect),effect=d.effect,skill_level=d.skill_level} end
 C.upgrades={};C.rare={}
 for _,row in ipairs({{'强化选择',C.upgrades},{'超稀有属性',C.rare}}) do
  for _,key in ipairs(sorted(D.rewards[row[1]])) do local d=D.rewards[row[1]][key]
   if not d['默认不开放'] then row[2][#row[2]+1]={name=key,text=clean(d['奖励']),effect=d['奖励'],raw=d} end
  end
 end
 C.equipment_order={'gem','gloves','staff','wand'};C.equipment={}
 local prefixes={gem='IA0',gloves='IB0',staff='ID0',wand='IE0'}
 local effects={gem={'steal',{5,15,60,250,900,2800,10000}},gloves={'speed',{100,150,200,250,300,350}},staff={'haste',{30,50,80,110,140,170}},wand={'regen',{.005,.01,.015,.02,.025,.03}}}
 for _,id in ipairs(C.equipment_order) do
  local spec=effects[id];local first=D.items['物品类型'][prefixes[id]..'1']
  local d={name=first['名字']:gsub(' Lv1',''),price=first['模拟黄金'],levels={},upgrade={},cap=#spec[2]};d[spec[1]]=spec[2]
  for i=1,d.cap do local raw=D.items['物品类型'][prefixes[id]..i];d.levels[i]={gold=raw['模拟黄金'] or 0,diamonds=raw['模拟钻石'] or 0};if i<d.cap then d.upgrade[i]=true end end
  C.equipment[id]=d
 end
 for _,rank in ipairs(plan.gem_ranks) do
  local g=C.equipment.gem;g.upgrade[g.cap]=true;g.cap=g.cap+1
  g.levels[g.cap]={diamonds=rank.diamonds,gold=0};g.steal[g.cap]=rank.steal
 end
 C.equipment.gloves.name='塑形手套'
 C.loot_order={}
 for i,row in ipairs(plan.chest.pool) do
  local id='loot'..i;C.loot_order[i]=id
  local d={name=row.name,loot=true,stat=row.stat,label=row.label,cap=plan.chest.cap,levels={},[row.stat]={}}
  for n,m in ipairs(plan.chest.multiplier) do
   d[row.stat][n]=row.value*m
   d.levels[n]={gold=plan.chest.cost*.4*2^(n-1),diamonds=0}
  end
  C.equipment[id]=d
 end
 C.tech={};C.tech_order={};C.kill_shop={};C.artifacts={};C.artifact_order={}
 for _,id in ipairs(sorted(D.types['技能类型'])) do local d=D.types['技能类型'][id]
  if d['类型']=='科技' and d['最高等级'] then
   C.tech[id]={name=d['名字'],text=clean(d['提示扩展']),cap=d['最高等级'],raw=d};if id~='KA03' then C.tech_order[#C.tech_order+1]=id end -- 招募随从单列
  elseif d['类型']=='杀敌兑换' then C.kill_shop[id]={name=d['名字']:gsub('杀敌兑换%-',''),text=clean(d['提示扩展']),raw=d} end
 end
 for _,id in ipairs(sorted(D.items['物品类型'])) do local d=D.items['物品类型'][id]
  if d['类型']=='神器' or d['类型']=='神器-不卖' then C.artifacts[id]={name=d['名字'],text=clean(d['提示扩展']),raw=d,price=d['模拟钻石'] or 1000}; end
 end
 C.artifact_order=plan.artifacts
 return C
end
