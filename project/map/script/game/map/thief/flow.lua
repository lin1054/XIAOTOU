-- 校验统一 XLS 中的流程数据；无运行时默认值，不读取 tools/ 或外部数据。
return function(X)
 local F=assert(X['游戏流程'],'xlsx.lua 缺少 游戏流程')
 local function check(ok,path) assert(ok,'游戏流程配置无效：'..path) end
 local function number(t,key,min,integer)
  local n=t[key];check(type(n)=='number' and n==n and math.abs(n)<math.huge and n>=min and (not integer or n%1==0),key)
 end
 local function array(t,path,empty)
  check(type(t)=='table',path);local n=0
  for k in pairs(t) do check(type(k)=='number' and k%1==0 and k>=1,path);n=n+1 end
  check(n==#t and (empty or n>0),path);return t
 end
 local function unit(id,path) check(type(id)=='string' and X['怪物'][id],path) end
 local function choice(kind,path) check(kind=='skill' or kind=='auxiliary' or kind=='upgrade' or kind=='rare',path) end
 for _,group in ipairs({'initial','hero','match','spawn','challenges','growth','shops','support','base','events'}) do check(type(F[group])=='table',group) end
 local specs={
  initial={resource_cap=1,gold=0,lumber=0,kills=0,diamonds=0,slots=1,workers=1,cargo=0,auxiliary_limit=1},
  hero={attribute=0,attribute_per_level=0,mana=0,initial_mana=0,mana_regen=0,move=0,worker_move_bonus=0,attack=0,hp=1,armor=0,regen=0,range=1,interval=.01,speed=0},
  match={wave_seconds=1,wave_gap=0,treasure_seconds=1,mode_seconds=1,default_difficulty=1,preparation_base=1,preparation_min=1,revive_seconds=1,idle_seconds=1},
  spawn={interval=.01,first_cap=1,base_cap=1,cap_per_wave=0,max_cap=1,refill_ratio=0,black_hole_bonus=0},
  challenges={seconds=1,retry=1,main_stage_size=1,hex_scale=1,swallow_scale=1,swallow_limit=1,swallow_cost=0,swallow_reward=0,auto_delay=0},
  growth={skill_limit=1,options=1,common_chance=0,evolution_refreshes=0,hex_refreshes=0,chest_need=1,chest_step=1,chest_options=1,chest_max_options=1,chest_rare_weight=1,chest_normal_weight=1},
  shops={exchange_gold=1,artifact_stock=1,blind_limit=1,kill_unlock=0,kill_refresh_cost=0,kill_refresh_seconds=1,kill_refreshes=0,kill_options=1},
  support={seconds=0,resource_bonus=0,spawn_bonus=0,steal=0},base={x=-math.huge,y=-math.huge,facing=0,hp=1,attack=0,armor=0,regen=0,range=1},
  events={special_difficulty=1,special_period=1,special_remainder=0,night_difficulty=1,night_count=1},
 }
 for group,spec in pairs(specs) do for key,min in pairs(spec) do number(F[group],key,min) end end
 for group,keys in pairs({initial={'slots','workers','auxiliary_limit'},match={'mode_seconds','default_difficulty','preparation_base','preparation_min','revive_seconds','idle_seconds'},spawn={'first_cap','base_cap','cap_per_wave','max_cap','black_hole_bonus'},challenges={'seconds','retry','main_stage_size','swallow_limit'},growth={'skill_limit','options','evolution_refreshes','hex_refreshes','chest_need','chest_step','chest_options','chest_max_options'},shops={'artifact_stock','blind_limit','kill_refresh_seconds','kill_refreshes','kill_options'}}) do
  for _,key in ipairs(keys) do number(F[group],key,0,true) end
 end
 check(F.initial.slots<=6,'initial.slots（原生背包最多6格）')
 check(F.growth.skill_limit<=3,'growth.skill_limit（当前普通技能栏最多3槽）')
 for key in pairs(specs.events) do number(F.events,key,0,true) end
 check(F.events.special_remainder<F.events.special_period,'events.special_remainder')
 if F.match.wave_reward~=false then choice(F.match.wave_reward,'match.wave_reward') end
 number(F.growth,'level_upgrade_count',0,true)
 number(F.growth,'initial_skill_free',0,true)
 local accumulate=X['技能类型'].AA05.TriggerSystemData.jn1.Value
 number(accumulate,1,1,true);number(accumulate,2,0,true)
 local chest=F.reward_chest;check(type(chest)=='table','reward_chest')
 unit(chest.unit,'reward_chest.unit');number(chest,'every',1,true);number(chest,'options',1,true)
 check(chest.options<=4,'reward_chest.options（当前界面最多4项）')
 for _,key in ipairs({'hp_base','hp_per_wave_cubed','armor_base','armor_per_wave'}) do number(chest,key,0) end
 check(type(chest.rewards)=='table' and chest.rewards.upgrade,'reward_chest.rewards')
 local reward_count=0
 for id,d in pairs(chest.rewards) do
  check(type(id)=='string' and type(d)=='table' and type(d.name)=='string' and type(d.effect)=='string','reward_chest.rewards 条目')
  reward_count=reward_count+1
 end
 check(reward_count>=chest.options,'reward_chest.rewards 数量')
 check(F.growth.options<=4 and F.growth.chest_max_options<=4 and F.growth.chest_options<=F.growth.chest_max_options,'growth 选项上限4')
 check(F.shops.kill_options<=6,'shops.kill_options（分页容量6）')
 check(F.growth.common_chance<=100,'growth.common_chance')
 check(type(F.growth.skill_cost)=='string' and type(F.shops.kill_cost)=='string','费用公式')
 local xp=F.growth.experience;check(type(xp)=='table','growth.experience');number(xp,'base',1);number(xp,'per_level',0)
 for _,step in ipairs(array(xp.steps,'experience.steps',true)) do number(step,'every',1,true);number(step,'amount',0) end
 check(X['难度数据']['难度'..F.match.default_difficulty],'match.default_difficulty')
 local difficulties=0;for _ in pairs(X['难度数据']) do difficulties=difficulties+1 end
 check(difficulties>=1 and difficulties<=12,'难度数据数量（当前界面最多12项）')
 for i=1,difficulties do local d=X['难度数据']['难度'..i];check(type(d)=='table','难度数据必须从1连续编号');number(d,'出怪间隔',1,true) end
 array(X['主线挑战'],'主线挑战')
 check(type(F.base.unit)=='string' and type(F.base.name)=='string','base.unit/name')
 for _,w in ipairs(array(F.waves,'waves')) do
  unit(w.unit,'waves.unit');if w.seconds~=nil then number(w,'seconds',1,true) end
  if w.choice then choice(w.choice,'waves.choice') end
 end
 local seen={};local styles=array(F.boss_styles,'boss_styles')
 for _,id in ipairs(styles) do unit(id,'boss_styles');check(not seen[id],'boss_styles 重复');seen[id]=true end
 seen={};local final=0
 for _,b in ipairs(array(F.bosses,'bosses')) do
  number(b,'wave',1,true);check(b.wave<=#F.waves and not seen[b.wave],'bosses.wave');seen[b.wave]=true
  unit(b.unit,'bosses.unit');number(b,'warning',1,true);number(b,'seconds',1,true);number(b,'skills',0,true)
  if b.final then check(b.wave==#F.waves,'final BOSS 必须在最后一波');final=final+1
  else if b.resume_seconds~=nil then number(b,'resume_seconds',0,true) end;number(b,'reward_count',0,true);number(b,'reward_lifetime',0);unit(b.reward_unit,'bosses.reward_unit') end
 end
 check(final==1 and #styles>=#F.bosses,'BOSS阶段/外形数量');number(F,'boss_skill_difficulty',1,true)
 for _,id in ipairs(array(F.challenges.evolution_units,'challenges.evolution_units')) do unit(id,'进化怪物') end
 check(#F.challenges.evolution_units<=2,'当前建筑解锁最多2次进化')
 unit(F.challenges.hex_unit,'海克斯怪物');unit(F.challenges.swallow_unit,'吞噬怪物')
 for _,cost in ipairs(array(F.challenges.hex_cost,'challenges.hex_cost')) do number({cost=cost},'cost',0) end
 for _,key in ipairs({'enhancement_weights','chest_weights'}) do
  local weights=array(F.growth[key],key);local sum=0
  for _,n in ipairs(weights) do number({weight=n},'weight',0,true);sum=sum+n end
  check(sum>0 and #weights==(key=='chest_weights' and 4 or 3),key)
  if key=='chest_weights' then check(weights[1]+weights[2]+weights[3]>0,'未解锁传说时宝箱前三档权重不能全零') end
 end
 local ids={}
 for _,r in ipairs(array(F.resources,'resources')) do
  check(type(r.id)=='string' and not ids[r.id] and type(r.name)=='string','resources.id/name');ids[r.id]=true
  unit(r.unit,'resources.unit');number(r,'count',1,true);number(r,'cooldown',1,true)
  check(type(r.support_extra)=='boolean','resources.support_extra');if r.cap_reward then number(r,'cap_reward',1,true) end
 end
 ids={}
 for _,q in ipairs(array(F.quests,'quests')) do
  check(type(q.id)=='string' and not ids[q.id] and type(q.name)=='string','quests.id/name');ids[q.id]=true;number(q,'goal',1)
  for _,key in ipairs({'gold','kills','attributes'}) do if q[key]~=nil then number(q,key,0) end end
  if q.choice then choice(q.choice,'quests.choice') end
 end
 local buildings={}
 for _,b in ipairs(array(F.buildings,'buildings')) do
  check((b.guard or ids[b.id]) and not buildings[b.id],'buildings.id 必须对应唯一任务');buildings[b.id]=true;unit(b.unit,'buildings.unit')
 end
 check(buildings.mine and buildings.grave and buildings.castle,'保留主线/双进化解锁建筑')
 for _,key in ipairs({'blink','gem','gloves','multishot','challenge','worker','book','artifact'}) do check(ids[key],'缺少事件任务 '..key) end
 check(type(F.shops.tech_requires)=='table','shops.tech_requires')
 for id,prev in pairs(F.shops.tech_requires) do check(X['技能类型'][id] and X['技能类型'][prev] and id~=prev,'科技前置 '..id) end
 local regions=array(F.regions,'regions');check(#regions<=4,'最多4个玩家区域')
 for _,p in ipairs(regions) do check(#array(p,'region')==2,'region 坐标');number(p,1,-math.huge);number(p,2,-math.huge) end
 local c=F.coop
 check(type(c)=='table','coop')
 local function unique(list,n,where,valid)
  check(#array(list,where)==n,where)
  local set={}
  for _,v in ipairs(list) do check(not set[v] and valid(v),where..' '..tostring(v));set[v]=true end
 end
 unique(c.runes,24,'coop.runes',function(id) local row=X['海克斯'][id];return row and not row['未开放'] end)
 unique(c.artifacts,12,'coop.artifacts',function(id) local row=X['物品类型'][id];return row and row['类型']=='神器' end)
 unique(c.gates,3,'coop.gates',function(id) return buildings[id] end)
 number(c,'source_stage_size',1,true)
 unique(c.main_rows,4,'coop.main_rows',function(i) return type(i)=='number' and i%1==0 and i>=1 and i<=c.source_stage_size end)
 number(c,'night_period',1,true);number(c,'night_offset',0,true);check(c.night_offset<c.night_period,'coop.night_offset')
 number(c,'idle_pick_seconds',1,true);number(c,'kill_buff_seconds',1,true)
 number(c,'artifact_kills',1,true);number(c,'artifact_cap',1,true);number(c,'artifact_bonus',0)
 check(#array(c.trials,'trials')==4 and #array(c.shapes,'shapes')==4 and #array(c.gem_ranks,'gem_ranks')==3,'试炼/塑形/主装')
 for _,t in ipairs(c.trials) do number(t,'count',1,true);number(t,'scale',.001) end
 local box=c.chest
 unit(box.unit,'coop.chest.unit');number(box,'cost',1,true);number(box,'cap',6,true)
 check(#array(box.weights,'chest.weights')==5 and #box.quality==box.cap and #box.multiplier==box.cap,'宝箱等级')
 for i=1,5 do number(box.weights,i,1,true) end
 for _,row in ipairs(array(box.pool,'chest.pool')) do number(row,'value',.000001);check(({steal=true,speed=true,haste=true,regen=true})[row.stat],'chest.stat') end
 local ex=c.expedition
 unit(ex.unit,'expedition.unit');number(ex,'stages',1,true);number(ex,'difficulty',1,true)
 unit(c.post.boss,'post.boss');unit(c.post.tower,'post.tower')
 number(c.post,'seconds',1,true);number(c.profile,'season_days',1,true)
 return F
end
