-- 定稿数据只在导出时执行，运行时读取统一 XLS。
-- 2026-11-27：普通技能的基础伤害按攻击力和技能等级线性计算。
return function(X)
 local learning={}
 local auxiliary={
  {'frenzy','鹰爪功','邪恶狂热','BTNUnholyFrenzy',
   '连击次数+2，连击概率+10%。多重攻击有20%概率进行连击判定。',
   {stats={combo=10},per_rank={combo_count=2},multishot_check=20}},
  {'rage','左右互搏','狂暴愤怒','BTNBerserkForTrolls',
   '攻击间隔−0.2秒。攻速达到300%／500%／800%时，各永久增加50%最终伤害，可叠加。',
   {stats={interval=-.2},thresholds={300,500,800},threshold_step=100,damage=50,damage_step=50}},
  {'reach','狙击术','范围打击','BTNFlare',
   '攻击范围+400，所有技能范围+50%。敌人每远离100码，所有伤害提高5%。',
   {per_rank={range=400},area=50,distance_step=100,distance_damage=5}},
  {'time','冥想','控时法术','BTNUnsummonBuilding',
   '技能极速+25%。所有技能的冷却额外减少1秒。',
   {stats={haste=25},flat_cd=1}},
  {'evasion','七进七出','闪避','BTNEvasion',
   '闪避几率+25%。每次闪避立即恢复1%最大生命。',
   {stats={evasion=25},heal=.01}},
  {'arrows','散射箭','幻箭术','BTNQuillSpray',
   '多重数量+3，多重伤害+25%。每根多重箭额外提供5%最终伤害。',
   {per_rank={multishot_bonus=3,multishot_damage=25},damage_per_arrow=5}},
  {'attributes','基础心法','属性附加','BTNStatUp',
   '全属性+1000，升级全属性+25，每秒全属性+2。额外转换10%三属性。',
   {per_rank={attributes=1000,attributes_level=25},per_second=2,conversion=.1,breakthrough_per_second=5}},
  {'alchemy','点金术','点金术','BTNTransmute',
   '每秒黄金+200，每秒黄金加成+50%，偷钱效率+50%。偷钱有1%概率变为5倍并斩杀小怪。',
   {per_rank={income=200,income_percent=50,efficiency=50},chance=1,multiplier=5}},
  {'recovery','血鬼术','恢复之源','BTNRejuvenation',
   '普攻回血50，每秒恢复1%最大生命。生命高于80%时物理增幅+50%，低于40%时治疗效果+20%。',
   {attack_heal=50,regen=.01,regen_step=.02,damage_threshold=.8,physical_bonus=.5,heal_threshold=.4,heal_bonus=.2}},
  {'holy_armor','金钟罩','神圣护甲','BTNDivineIntervention',
   '护甲+200。免疫暴击额外伤害，每次免疫暴击永久增加5点护甲。',
   {stats={armor=200},armor=5,armor_step=10,breakthrough_armor=10}},
 }
 for index,spec in ipairs(auxiliary) do
  local id,name,legacy,icon,text,tuning=table.unpack(spec)
  learning[name]={['名字']=name,['所属']='强化技能',['图标']='ReplaceableTextures\\CommandButtons\\'..icon..'.blp',
   ['效果']=text,['出现权重']=id=='alchemy' and 50 or 100,
   thief_auxiliary={id=id,index=index,legacy_name=legacy,tuning=tuning}}
 end
 local thorn_armor='50+荆棘光环等级*150+荆棘光环护甲'
 local wolf_armor='50+幽灵狼等级*100'
 local wolf_count='2+幽灵狼等级+幽灵狼数量'
 local rapid_shot_attacks='(5-急速射击攻击需求)↓1'
 local rapid_shot_arrows='(2+急速射击等级*2+急速射击箭数)↑10'
 local cut_radius_per_level=100
 local cut_band_per_level=100
 local cut_period=.5
 local specs={
  {'blizzard','流星雨','暴风雪',8,'法术',cd=8,floor=2,range=400,value='2+流星雨等级+流星雨波数'},
  {'chain','叉状闪电','闪电链',4,'法术',cd=4,floor=1,final_floor=1,value='(6+2*叉状闪电等级+叉状闪电跳跃次数)*(1+叉状闪电跳跃翻倍)'},
  {'swarm','火焰吐息','腐臭蜂群',7,'法术',cd=7,floor=2,range=800,value='3+火焰吐息道数'},
  {'moon','多重射击','月刃',.5,'物理',value='(3+多重射击等级+多重射击弹射次数)*(1+多重射击弹射翻倍)'},
  {'fire','急速射击','灼热之箭',2,'物理',value=rapid_shot_attacks},
  {'spikes','荆棘光环','尖刺外壳',.1,'物理',armor=thorn_armor},
  {'light','神圣新星','神圣之光',8,'法术',cd=4,floor=.5,range=400},
  {'cut','守护剑刃','切割',2,'物理',range=200,period=cut_period},
  {'nature','幽灵狼','自然之力',2,'物理',cd=5,floor=1,armor=wolf_armor,count=wolf_count,value='3+幽灵狼目标'},
 }
 local descriptions={
  '每轮落下〔2+流星雨等级+流星雨波数〕波流星，攻击目标周围基础半径%s码内的敌人。',
  '发射2道叉状闪电，逐目标跳跃，每跳衰减6.7%。',
  '向前喷出〔3+火焰吐息道数〕道火焰，穿透基础长度%s码的路径，多道可叠加命中。',
  '普攻弹射〔3+多重射击等级+多重射击弹射次数〕个敌人，每跳衰减10%。',
  '连击概率+15%。每攻击〔'..rapid_shot_attacks..'〕次，向攻击范围内每个敌人连发〔'..rapid_shot_arrows..'〕箭。',
  '护甲+〔'..thorn_armor..'〕。每次被普攻反弹伤害，闪避也会反击。',
  '以自身为中心释放圣光爆发，对基础半径%s码内的敌人造成法术伤害。',
  '刀刃常驻环绕，每'..cut_period..'秒对自身周围基础半径〔%s+'..cut_radius_per_level..'*守护剑刃等级〕码内的敌人造成物理伤害。',
  '护甲+〔'..wolf_armor..'〕。召唤〔'..wolf_count..'〕只狼，每只撕咬〔3+幽灵狼目标〕个敌人。',
 }
 local icons={'BTNStarfall','BTNChainLightning','BTNBreathOfFire','BTNUpgradeMoonGlaive','BTNFlamingArrows','BTNThorns','BTNHolyBolt','BTNWhirlwind','BTNSpiritWolf'}
 local additions={'智力','敏捷','智力','敏捷','敏捷','力量','力量','敏捷','力量'}
 local extras={.5,.5,.5,.3,.3,1,.5,.5,.3}
 local changes={
  {{'施法间隔',2},{'波数',1},{'火焰雨',1},{'命中智力',1},{'不灭',1},{'陨星',1}},
  {{'施法间隔',1},{'跳跃次数',2},{'不再衰减',1},{'分裂',1},{'跳跃翻倍',1},{'收束',1}},
  {{'施法间隔',2},{'道数',1},{'往返',1},{'终点分裂',6},{'返程双倍',1},{'燎原',1}},
  {{'攻击速度',15,true},{'弹射次数',1},{'不再衰减',1},{'冲锋概率',10},{'弹射翻倍',1},{'贯穿',1}},
  {{'攻击需求',2},{'箭数',2},{'灼烧',1},{'连击概率',10,true},{'叠加灼烧',1},{'弹幕',1}},
  {{'反弹次数',1},{'护甲',100},{'穿刺',1},{'穿刺范围',100},{'穿刺减半',1},{'荆棘之王',1}},
  {{'施法间隔',1},{'范围',20},{'友军回血',2},{'治疗减冷却',1},{'溢出转伤',50},{'圣域',1}},
  {{'转速',20},{'额外半径',200},{'内圈双倍',1},{'血色回血',1},{'外圈双倍',1},{'绞肉',1}},
  {{'施法间隔',.1},{'目标',2},{'数量',1},{'攻击藤蔓',1},{'继承护甲',50},{'狼群概率',12}},
 }
 local mechanic_text={
  {'落地改为持续灼烧2秒','每次命中永久+1智力','灼烧持续时间翻倍至4秒','每轮最后一波变为陨星，伤害×3、范围×2'},
  {'跳跃伤害不再衰减','每条主链首次命中时分裂出1条闪电链','跳跃次数翻倍','剩余跳跃伤害总和打在最后目标'},
  {'到达终点后返回，可重复命中','终点分裂6道小火焰','返程伤害翻倍','经过区域留下2秒火海'},
  {'弹射伤害不再衰减','弹射有10%概率分裂成6枚','弹射次数翻倍','剩余弹射伤害总和打在最后目标'},
  {'命中附加2秒灼烧','连击概率+10%','灼烧刷新并叠加，最多5层','连发期间攻击速度翻倍'},
  {'累计被攻击50次，触发范围反弹','穿刺范围翻倍','穿刺需求由50次减为25次','击杀精英永久+5护甲，BOSS+50护甲'},
  {'范围内友军（含自己）恢复2%最大生命','每恢复10%生命立即减少1秒冷却','溢出治疗量的50%加入本次伤害','净化范围敌人身上1个增益'},
  {'增加内层轨道。最近端〔'..cut_band_per_level..'*守护剑刃等级〕码内的敌人受到双倍伤害','刀片变红，刀片击杀恢复1%生命','增加外层轨道，形成三层。伤害范围边缘向内〔'..cut_band_per_level..'*守护剑刃等级〕码内的敌人受到双倍伤害，重叠区域只翻倍一次','刀片击杀引发范围爆炸'},
  {'幽灵狼数量+1','攻击和被攻击时对敌人追加藤蔓伤害','狼继承英雄50%护甲并提升伤害','普攻12%概率额外召唤1只狼，持续5秒'},
 }
 local steals={1,.7,.5,.15,.5,.4,1.25,.4,.2}
 for i,spec in ipairs(specs) do
  local id,name,old,coefficient,kind=table.unpack(spec)
  local cd,floor=spec.cd,spec.floor
  local hurt=('(攻击力*%s*%s等级+%s*%s附伤)*(1+%s伤害/100)'):format(coefficient,name,additions[i],name,name)
  if id=='nature' then hurt='('..hurt..')*(1+幽灵狼继承护甲/100)' end
  local trigger={Hurt={hurt},DamType={kind..'伤害'},Value={spec.value or 0}}
  if spec.range then trigger.Range={spec.range} end
  if spec.armor then trigger.Armor={spec.armor} end
  if spec.count then trigger.Count={spec.count} end
  if spec.period then trigger.Period={spec.period} end
  if cd then trigger.CD={('(%s-%s施法间隔)↓%s'):format(cd,name,floor)} end
  if id=='chain' then trigger.Value[2]='6.7*(1-叉状闪电不再衰减)' end
  if id=='swarm' then trigger.Speed={1000} end -- 火焰特效每秒移动的地图距离
  if id=='moon' then trigger.Value[2]='10*(1-多重射击不再衰减)' end
  if id=='fire' then trigger.Value[2]=rapid_shot_arrows end
  if id=='cut' then
   trigger.Range[2]=cut_radius_per_level
   trigger.Band={cut_band_per_level}
  end
  learning[name]={['名字']=name,['所属']=nil,['图标']='ReplaceableTextures\\CommandButtons\\'..icons[i]..'.blp',
   ['效果']=(spec.range and descriptions[i]:format(spec.range) or descriptions[i])..'\n伤害：<'..hurt..'> '..kind..'伤害'..(cd and ('\n冷却：〔'..trigger.CD[1]..'〕秒') or ''),
   ['出现权重']=100,TriggerSystemData={jn1=trigger},thief_id=id,thief_code=string.format('S%02d',i),thief_min_cd=floor,thief_final_min_cd=spec.final_floor}
  for slot=1,10 do
   local effect,text
   if slot==1 then effect=name..'等级+1';text=effect
   elseif slot==2 then effect=name..'伤害+50';text=effect..'%'
   elseif slot==5 then effect=name..'附伤+'..extras[i];text='伤害附加'..additions[i]..'×'..extras[i]
   elseif slot==10 then effect=name..'伤害偷钱+'..steals[i];text='技能伤害触发'..steals[i]..'倍偷钱'
   else
    local k=slot<=4 and slot-2 or slot-3;local change=changes[i][k]
    effect=(change[3] and '' or name)..change[1]..'+'..change[2]
    text=slot>=6 and mechanic_text[i][slot-5] or (slot==3 and ({'施法间隔−2秒','施法间隔−1秒','施法间隔−2秒','攻击速度+15%','所需攻击次数−2（最低1次）','反弹次数+1','施法间隔−1秒','转速和出伤频率+20%','施法间隔−0.1秒'})[i] or effect)
    if id=='cut' and slot==4 then text='剑刃范围+'..change[2]..'码' end
   end
   local key=name..'_强化效果'..slot
   learning[key]={['所属']=name,['效果']=text,['强化技能']=effect,['品质']=slot<=6 and 1 or slot<=9 and 2 or 3,
    ['最多选择次数']=slot<=2 and 5 or slot<=4 and 2 or 1,thief_slot=slot,
    thief_requires_enhancement=(slot==8 or slot==9 or i==6 and slot==7) and (name..'_强化效果6') or nil}
  end
 end
 for i,effect in ipairs({'多重数量+1','攻击范围+250','物理伤害+20\n物理伤害ex+0.5','法术伤害+20\n法术伤害ex+0.5'}) do
  learning['通用_强化效果'..i]={['所属']='通用',['效果']=effect,['强化技能']=effect,['品质']=2,['最多选择次数']=i<=2 and 1 or 99,thief_slot=0}
 end
 X['学习技能']=learning
 local heroes={
  {'深渊魔王','火雨','PitLord','units\\demon\\HeroPitLord\\HeroPitLord.mdl','力量',jn1={Value={24}},jn2={CD={'(11-0.53*主线阶段)↓3'},Time={4},Hurt={'最大生命值*(9+1.8*主线阶段)/100'}}},
  {'地穴领主','腐尸甲虫','HeroCryptLord','units\\undead\\HeroCryptLord\\HeroCryptLord.mdl','力量',jn1={Value={'0.6+0.12*主线阶段'}}},
  {'剑圣','剑刃风暴','HeroBlademaster','units\\orc\\HeroBladeMaster\\HeroBladeMaster.mdl','敏捷',jn1={Value={'2.6+0.12*主线阶段'},Range={'320+32*多重数量'}}},
  {'炼金术士','点金术','HeroAlchemist','units\\creeps\\HeroGoblinAlchemist\\HeroGoblinAlchemist.mdl','力量',jn1={CD={14},Value={'0.65+0.35*主线阶段','2.2+0.7*主线阶段'},Hurt={'攻击力*(16+0.35*主线阶段)'}}},
  {'月之女祭司','群星坠落','HeroMoonPriestess','units\\nightelf\\HeroMoonPriestess\\HeroMoonPriestess.mdl','敏捷',jn1={Odds={78},Hurt={'攻击力*(11+0.12*主线阶段)'},DamType={'法术伤害'}}},
  {'血法师','放逐','HeroBloodElfPrince','units\\human\\HeroBloodElf\\HeroBloodElf.mdl','智力',jn1={Time={4},Value={'22+1.8*主线阶段'},Slow={32},DamType={'法术伤害'}},jl={Value={0}}},
  {'山丘之王','雷霆一击','HeroMountainKing','units\\human\\HeroMountainKing\\HeroMountainKing.mdl','力量',jn1={Time={6},Value={'(32+3.2*主线阶段)↑80','(22+1.8*主线阶段)↑80'},DamType={'物理伤害'}},jl={Value={0}}},
  {'恶魔猎手','献祭','HeroDemonHunter','units\\nightelf\\HeroDemonHunter\\HeroDemonHunter.mdl','敏捷',jn1={Range={280},Hurt={'攻击力*(16+1.2*主线阶段)'}},jl={Value={38}}},
  {'巫妖','霜冻新星','HeroLich','units\\undead\\HeroLich\\HeroLich.mdl','智力',jn1={Cool={'(7.5-0.45*等级)↓3.5'},Range={420},Slow={42},Hurt={'攻击力*(16+0.35*主线阶段)'},DamType={'法术伤害'}},jn2={Odds={12}}},
  {'牛头人酋长','冲击波','HeroTaurenChieftain','units\\orc\\HeroTaurenChieftain\\HeroTaurenChieftain.mdl','力量',jn1={Odds={12},Split={12,9},Hurt={'护甲*(32+0.6*主线阶段)'}}},
  {'圣骑士','专注光环','HeroPaladin','units\\human\\HeroPaladin\\HeroPaladin.mdl','力量',jn1={Range={2600},Value={320,16},Growth={2,120}}},
  {'熊猫酒仙','醉拳','PandarenBrewmaster','units\\creeps\\PandarenBrewmaster\\PandarenBrewmaster.mdl','力量',jn1={Hurt={'力量*(6+1.2*主线阶段)'},Rate={6}}},
  {'破法者','控制魔法','SpellBreaker','units\\human\\BloodElfSpellThief\\BloodElfSpellThief.mdl','智力',jn1={Value={'(22-1.5*等级)↓4','2.2+0.12*主线阶段'}}},
  {'火焰领主','灵魂燃烧','HeroAvatarOfFlame','units\\creeps\\HeroFlameLord\\HeroFlameLord.mdl','智力',jn1={Cool={'(0.6-0.06*等级)↓0.24'},Count={6},Hurt={'攻击力*(16+0.35*主线阶段)'},DamType={'法术伤害'}}},
  {'丛林守护者','宁静','KeeperOfTheGrove','units\\nightelf\\HeroKeeperoftheGrove\\HeroKeeperoftheGrove.mdl','智力',jn1={Value={24}},jn2={CD={16},Time={6},Value={'(65+4.5*主线阶段)↑100','4+0.6*主线阶段+6*等级'}}},
  {'巫医','麻痹药剂','WitchDoctor','units\\orc\\WitchDoctor\\WitchDoctor.mdl','智力',jn1={Hurt={'智力*(6+0.9*主线阶段)'},Odds={12},Time={.6},Rate={6},DamType={'法术伤害'}}},
  {'修补匠','火箭群','HeroTinker','units\\creeps\\HeroTinker\\HeroTinker.mdl','智力',jn1={Value={24},Hurt={'攻击力*(16+0.24*主线阶段)'}},jl={Value={22}}},
  {'守望者','刀阵','HeroWarden','units\\nightelf\\HeroWarden\\HeroWarden.mdl','敏捷',jn1={Value={9},Count={14},Range={520},Hurt={'攻击力*(19+0.55*主线阶段)'}}},
  {'恐惧魔王','吸血光环','HeroDreadLord','units\\undead\\HeroDreadLord\\HeroDreadLord.mdl','力量',jn1={Value={'16+0.55*主线阶段'},Threshold={32}}},
  {'娜迦海巫','魔法护盾','NagaSeaWitch','units\\naga\\HeroNagaSeawitch\\HeroNagaSeawitch.mdl','智力',jn1={Value={'2.2+0.24*主线阶段'},Threshold={32}}},
 }
 for i,row in ipairs(heroes) do
  local id=string.format('AB%02d',i);local d=X['技能类型'][id] or {}
  d['英雄名字'],d['名字'],d['主属性']=row[1],row[2],row[5]
  d['类型']='进化技能';d['英雄图标']='ReplaceableTextures\\CommandButtons\\BTN'..row[3]..'.blp';d.thief_model=row[4]
  d.TriggerSystemData={jn1=row.jn1,jn2=row.jn2,jl=row.jl};d.thief_excludes=i==6 and 'AB07' or i==7 and 'AB06' or nil
  X['技能类型'][id]=d
 end
 -- 旧海克斯/奖励中对保留技能的引用跟随更名；删除技能的条件不会错误解锁。
 local function rename(text)
  for _,spec in ipairs(specs) do text=text:gsub(spec[3],spec[2]) end
  return (text:gsub('剑刃风暴','守护剑刃'))
 end
 local function migrate(t)
  local out={};for k,v in pairs(t) do out[type(k)=='string' and rename(k) or k]=type(v)=='table' and migrate(v) or type(v)=='string' and rename(v) or v end;return out
 end
 for _,key in ipairs({'海克斯','强化选择','超稀有属性','伐木宝箱'}) do X[key]=migrate(X[key]) end
end
