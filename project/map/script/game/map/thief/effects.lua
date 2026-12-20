local C=require('game.map.thief.config')
local F=require('game.map.thief.formula')
local E={}
E.map={['攻击力']='attack',['最大攻击力']='attack_max',['最大生命值']='hp',['护甲']='armor',['攻击速度']='speed',['攻击范围']='range',['攻击间隔']='interval',['回血']='regen',
 ['力量']='strength',['敏捷']='agility',['智力']='intelligence',['全属性']='attributes',['技能极速']='haste',['偷钱']='steal',['偷钱效率']='efficiency',
 ['每秒黄金']='income',['每秒黄金加成']='income_percent',['每秒木材']='lumber_income',['每秒杀敌']='kill_income',['每秒经验']='xp_income',
 ['暴击几率']='crit',['暴击伤害']='crit_damage',['闪避']='evasion',['闪避几率']='evasion',['生命恢复']='regen_percent',['最终伤害']='final',['伤害减免']='reduction',
 ['物理伤害']='physical',['法术伤害']='spell',['物理伤害ex']='physical_ex',['法术伤害ex']='spell_ex',['护甲穿透']='penetration',
 ['力量加成']='strength_percent',['敏捷加成']='agility_percent',['智力加成']='intelligence_percent',['全属性加成']='attributes_percent',
 ['生命加成']='hp_percent',['护甲加成']='armor_percent',['护甲加成ex']='armor_ex',['回血加成']='regen_bonus',['回血加成ex']='regen_ex',['攻击加成']='attack_percent',
 ['多重数量']='multishot_bonus',['多重伤害']='multishot_damage',['所有技能范围']='area',['所有技能冷却时间']='flat_cd',['连击概率']='combo',['连击次数']='combo_count',
 ['杀敌经验']='kill_xp',['杀敌黄金']='kill_gold',['额外杀敌数']='kill_bonus',['经验加成']='xp_percent',['治疗加成']='heal_bonus',
 ['每秒力量']='strength_income',['每秒敏捷']='agility_income',['每秒智力']='intelligence_income',
 ['杀敌力量']='strength_kill',['杀敌敏捷']='agility_kill',['杀敌智力']='intelligence_kill',
 ['升级力量']='strength_level',['升级敏捷']='agility_level',['升级智力']='intelligence_level',['升级全属性']='attributes_level'}
E.map['固定物伤']='physical_flat';E.map['固定物理伤害']='physical_flat'
E.map['固定法伤']='spell_flat';E.map['固定法术伤害']='spell_flat'
for _,entry in ipairs({{'物理','physical'},{'法术','spell'}}) do
 local name,key=entry[1],entry[2]
 E.map[name..'固伤']=key..'_flat'
 E.map[name..'固伤[绿]']=key..'_flat_green';E.map['绿字'..name..'固伤']=key..'_flat_green'
 E.map[name..'固伤加成']=key..'_flat_percent'
 E.map[name..'固伤加成ex']=key..'_flat_ex';E.map['最终'..name..'固伤加成']=key..'_flat_final'
end
function E.add(s,key,n)
 local k=E.map[key]
 if k then s.stats[k]=(s.stats[k] or 0)+n
 elseif key=='农民携带木材' then s.cargo=s.cargo+n
 elseif key=='农民移动速度' then s.worker_speed_bonus=(s.worker_speed_bonus or 0)+n
 else s.vars[key]=(s.vars[key] or 0)+n end
end
function E.get(s,key) local k=E.map[key];return k and (s.stats[k] or 0) or s.vars[key] or 0 end
function E.values(s,extra)
 local v={lv=1,lv2=1,pz=1,['等级']=s.hero and s.hero.get_level and s.hero:get_level() or 1,['主线阶段']=s.main_stage,['累积攻击力']=s.vars['腐尸甲虫累积攻击力'] or 0,['波数']=s.wave,['完成主线次数']=s.main_completed,['完成主线总阶段次数']=s.main_stage}
 for k,n in pairs(s.vars) do v[k]=n end
 for k,id in pairs(E.map) do v[k]=s.stats[id] or 0 end
 if s.hero then for k,attr in pairs({['攻击力']='攻击',['最大生命值']='生命上限',['护甲']='护甲',['力量']='力量',['敏捷']='敏捷',['智力']='智力',['回血']='生命恢复速度'}) do v[k]=s.hero:get(attr) end
 else v['攻击力']=C.hero.attack+s.stats.attack;v['最大生命值']=C.hero.hp+s.stats.hp;v['护甲']=C.hero.armor+s.stats.armor end
 v['最大生命']=v['最大生命值']
 for id,d in pairs(C.skills) do v[d.name..'等级']=s.skill_levels[id] or 1 end
 v['多重数量']=1+(s.stats.multishot_bonus or 0)
 for k,n in pairs(extra or {}) do v[k]=n end;return v
end
function E.eval(s,text,extra,level) return F.eval(text,E.values(s,extra),level) end
function E.apply(s,text,extra,multiplier,transact,enqueue)
 text=C.clean(text):gsub('≤',''):gsub('≥',''):gsub(',','\n'):gsub('，','\n');local vars=E.values(s,extra);multiplier=multiplier or 1
 for line in text:gmatch('[^\n]+') do
  local name,op,expr=line:match('^%s*(.-)([+%-])「(.-)」')
  if not name then name,op,expr=line:match('^%s*(.-)([+%-])([%d%.]+)') end
  if name and name~='' and not name:find('技能：',1,true) then
   local n=F.eval(expr,vars,extra and extra.pz)*multiplier*(op=='-' and -1 or 1)
   if name:sub(1,#'当前')=='当前' then name=name:sub(#'当前'+1);n=(vars[name] or 0)*n/100 end
   local currency=({['黄金']='gold',['木材']='lumber',['杀敌']='kills',['钻石']='diamonds'})[name]
   local choice=({['技能选择']='skill',['强化选择']='upgrade',['超稀有属性']='rare'})[name]
   if currency then if transact then transact(s,{[currency]=n},'成长奖励') end
   elseif choice then if enqueue then for _=1,math.max(0,math.floor(n)) do enqueue(s,choice) end end
   else E.add(s,name,n) end
  end
 end
end
function E.cost(s,raw,level)
 local delta={};for field,key in pairs({['模拟黄金']='gold',['模拟木材']='lumber',['模拟杀敌']='kills',['模拟钻石']='diamonds'}) do
  if raw[field] then delta[key]=-math.max(0,E.eval(s,raw[field],{lv=level},level)) end
 end;return delta
end
return E
