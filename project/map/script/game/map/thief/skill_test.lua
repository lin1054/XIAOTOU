-- 所有测试变更从同步的 M.action 进入；本地UI仅负责展示和发送操作。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local S=require 'game.map.thief.combat'
local Cut=require 'game.map.thief.cut'
local T={}
local RESOURCE_LIMITS={gold=800000,lumber=100000000,kills=100000000,diamonds=100000000}
local function copy(t) local out={};for k,v in pairs(t or {}) do out[k]=v end;return out end
local function alive(u) return u and not u.removed and u:is_alive() end
local function set_skills(s,skills,levels)
 S.clear_learning(s)
 if s.skills.cut and not skills.cut then S.clear_cut(s) end
 -- 与正常学习的初始奖励保持一致，切换时只增减技能自带的部分。
 for id,row in pairs({critical={'crit',5},fire={'combo',15}}) do
  s.stats[row[1]]=s.stats[row[1]]+((skills[id] and 1 or 0)-(s.skills[id] and 1 or 0))*row[2]
 end
 if s.skills.nature and not skills.nature then
  for _,u in ipairs(s.summons or {}) do if not u.removed then u:remove() end end;s.summons={}
 end
 s.skills=copy(skills);s.skill_levels=copy(levels);s.cooldowns={};s.missile_until=nil
 for _,id in ipairs(C.skill_order) do s.vars[C.skills[id].name..'等级']=s.skill_levels[id] end
end
function T.cleanup(s)
 local test=s.skill_test;if not test then return end
 if test.timer then test.timer:remove();test.timer=nil end
 for _,u in ipairs(test.targets) do if not u.removed then u:remove() end end
 test.targets={}
end
local function session(s)
 if s.skill_test then return s.skill_test end
 local test={skills=copy(s.skills),levels=copy(s.skill_levels),vars=copy(s.vars),targets={},hits=0,total=0,last=0,started=game.clock()}
 s.skill_test=test
 if not s.skill_test_bound then
  s.skill_test_bound=true
  s.hero:event_path('thief-skill-test-stat')('造成伤害结束-统计')(function(_,damage)
   local current=s.skill_test;local target=damage.target
   if not current or not R.active(s) or damage.source~=s.hero or not target or target.removed or target.thief_test_dummy~=s.id then return end
   local n=math.max(0,damage.final_damage or 0)
   if n>0 then
    if current.hits==0 then current.started=game.clock() end
    current.hits=current.hits+1;current.total=current.total+n;current.last=n
   end
  end)
 end
 return test
end
local function targets(s,count)
 local test=session(s);T.cleanup(s)
 local center=s.hero:get_point()
 for i=1,count do
  local angle=(i-1)*360/count;local radius=s.skills.cut and Cut.profile(s).range*.75 or (count==1 and 250 or 300)
  local pos=game.point(center[1]+math.cos(angle)*radius,center[2]+math.sin(angle)*radius)
  local u=assert(game.player[6]:create_unit('小偷初版怪物',pos,180))
  u.thief_test_dummy=s.id;u.thief_owner=s.id;u.show_name='技能测试木桩 '..i;u.XLS_data={name=u.show_name,art=''}
  u:set('单位生命',1e8);u:set('生命',u:get('生命上限'));u:set('单位攻击',1);u:set('单位护甲',0)
  u:set('移动速度',0);u:set('攻击距离',100);u:set('索敌范围',0);u:set_attack_type('物理')
  u:add_restriction('定身');u:add_restriction('缴械');u:add_restriction('免死');u:issue_order('stop');u:UI_add_hp_bar()
  if u.set_pathing then u:set_pathing(false) end
  test.targets[#test.targets+1]=u
 end
 test.hits=0;test.total=0;test.last=0;test.started=game.clock()
 test.timer=game.loop(100,function()
  if not R.active(s) or s.support_mode or s.hero.removed then T.cleanup(s);return end
  for _,u in ipairs(test.targets) do if alive(u) then u:set('生命',u:get('生命上限')) end end
 end)
 return test.targets[1]
end
local function target(s)
 for _,u in ipairs(session(s).targets) do if alive(u) then return u end end
 return targets(s,1)
end
local function valid_skill(id) return type(id)=='string' and C.skills[id]~=nil end
function T.action(s,op,arg)
 if not C.can_test(s) then return false,'技能测试仅供单机离线调试' end
 if not R.active(s) or not s.talent or s.support_mode or not alive(s.hero) then return false,'请使用已选择天赋的存活英雄测试技能' end
 if op=='solo' or op=='learn' or op=='level_up' or op=='level_down' or op=='cast' then
  if not valid_skill(arg) then return false,'无效的测试技能' end
 elseif op=='targets' then
  if arg~=1 and arg~=5 then return false,'木桩数量只支持1或5' end
 elseif op~='restore' and op~='clear_targets' and op~='heal' and op~='cooldown' and op~='stop' and op~='attack'
  and op~='cut_blades_up' and op~='cut_blades_down' and op~='cut_tracks_up' and op~='cut_tracks_down' and op~='reset_stats' and op~='full_resources' then
  return false,'无效的测试操作'
 end
 if op=='full_resources' then
  local delta={}
  for _,key in ipairs({'gold','lumber','kills','diamonds'}) do delta[key]=math.max(0,RESOURCE_LIMITS[key]-s[key]) end
  local ok,msg=R.transact(s,delta,'测试面板：资源拉满',{raw_resources=true})
  return ok,ok and '黄金已补至80万，木材、杀敌、钻石已补至1亿，更高余额保留' or msg
 end
 if op=='restore' then
  local test=s.skill_test;if not test then return false,'尚未开始技能测试' end
  T.cleanup(s);s.hero:issue_order('stop');set_skills(s,test.skills,test.levels)
  for _,key in ipairs({'守护剑刃刀片数量','守护剑刃轨道数量'}) do s.vars[key]=test.vars[key] end
  for _,id in ipairs(C.skill_order) do local key=C.skills[id].name..'等级';s.vars[key]=test.vars[key] end
  s.skill_test=nil;return true,'已恢复测试前的普通技能、等级和守护剑刃配置，并清理木桩'
 end
 local test=session(s)
 if op=='solo' or op=='learn' then
  if op=='learn' and not s.skills[arg] and R.count(s.skills)>=3 then return false,'普通技能已满3个，请使用“仅测此技能”' end
  local skills=op=='solo' and {} or copy(s.skills);skills[arg]=true
  local levels=copy(s.skill_levels)
  levels[arg]=math.max(1,levels[arg] or 1)
  set_skills(s,skills,levels)
  return true,(op=='solo' and '仅测试：' or '已学习：')..C.skills[arg].name
 elseif op=='level_up' or op=='level_down' then
  if not s.skills[arg] then return false,'请先学习所选技能' end
  local lv=math.max(1,math.min(100,(s.skill_levels[arg] or 1)+(op=='level_up' and 1 or -1)))
  s.skill_levels[arg]=lv;s.vars[C.skills[arg].name..'等级']=lv;s.cooldowns[arg]=0
  return true,C.skills[arg].name..' 等级 '..lv
 elseif op=='cast' then
  if not s.skills[arg] then return false,'请先学习所选技能' end
  local u=target(s)
  if C.skills[arg].raw.TriggerSystemData.jn1.CD then S.begin_cooldown(s,arg) end
  if arg=='spikes' then
   s.hero:damage({source=u,damage=1,damage_type='物理',skill=false,common_attack=true,attack=true})
  elseif arg=='critical' or arg=='missile' then
   if arg=='missile' then S.empower_missile(s) end
   u:damage({source=s.hero,damage=s.hero:get('攻击'),damage_type='物理',skill=false,common_attack=true,attack=true})
  else S.cast(s,arg,u) end
  return true,arg=='critical' and '已发起普攻，暴击按当前概率判定；可持续攻击木桩' or '已触发：'..C.skills[arg].name
 elseif op=='targets' then targets(s,arg);return true,'已在英雄周围生成'..arg..'个木桩（0护甲、自动回满生命）'
 elseif op=='clear_targets' then T.cleanup(s);return true,'已清理测试木桩'
 elseif op=='heal' then s.hero:set('生命',s.hero:get('生命上限'));s.hero:set('魔法',s.hero:get('魔法上限'));return true,'生命与魔法已回满'
 elseif op=='cooldown' then s.cooldowns={};return true,'普通技能冷却已重置'
 elseif op=='attack' then s.hero:issue_order('attack',target(s));return true,'英雄开始持续攻击测试木桩'
 elseif op=='stop' then s.hero:issue_order('stop');return true,'已停止普攻（已学习的自动技能仍会触发）'
 elseif op=='reset_stats' then test.hits=0;test.total=0;test.last=0;test.started=game.clock();return true,'伤害统计已重置'
 else
  local tracks=op=='cut_tracks_up' or op=='cut_tracks_down';local up=op=='cut_blades_up' or op=='cut_tracks_up'
  local key=tracks and '守护剑刃轨道数量' or '守护剑刃刀片数量';local cap=tracks and 3 or 10
  s.vars[key]=math.max(0,math.min(cap,(s.vars[key] or 0)+(up and 1 or -1)))
  return true,key..'额外 +'..s.vars[key]
 end
end
return T
