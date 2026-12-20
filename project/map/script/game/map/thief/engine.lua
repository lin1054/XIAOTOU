local C=require('game.map.thief.config')
local R=require('game.map.thief.rules')
local E=require('game.map.thief.effects')
local T=require('game.map.thief.talents')
local A=require('game.map.thief.auxiliary')
local S=require('game.map.thief.combat')
local skill_test=require('game.map.thief.skill_test')
local monsters=require('game.map.thief.monsters')
local spawning=require('game.map.thief.spawning')
local I=require('game.map.thief.interaction')
local projectiles=require('game.map.thief.projectiles')
local monster_models=require('game.map.thief.monster_models')
local jass=require('jass.common')
local japi=require('jass.japi')
local lumber=require('game.map.player.lumber_resource')
local hauling=require('game.map.player.lumber_hauling')
local Archive=require('game.map.thief.archive')
local Treasure=require('game.map.thief.treasure')
local F=C.flow
local Campaign=require 'game.map.thief.campaign'
local plan=F.coop
local Progress=require 'game.map.thief.progression'
local FixedDamage=require('game.map.thief.fixed_damage')
local M={config=C,rules=R,interaction=I,combat=S,states={},wave=0,remaining=C.preparation,phase='mode',elapsed=0}
game.thief=M
local Field=require 'game.map.thief.loot_field'
local centers=F.regions
local function tell(s,text) if text then s.notice=text;s.notice_time=s.elapsed end end
local function sync(s)
 jass.SetPlayerState(s.player.handle,jass.PLAYER_STATE_RESOURCE_GOLD,math.floor(s.gold))
 local whole=math.floor(s.lumber+1e-9);s.player.lumber_fraction=math.max(0,s.lumber-whole)
 jass.SetPlayerState(s.player.handle,jass.PLAYER_STATE_RESOURCE_LUMBER,whole)
end
local function apply(s,key,n)
 if s.applied[key]~=n then s.hero:set(key,n);s.applied[key]=n end
end
local function artifact(s,name) return s.artifact_names and s.artifact_names[name] end
local function artifact_age(s,name) local times=s.artifact_times and s.artifact_times[name];return times and s.elapsed-times[1] or 0 end
function M.refresh(s,defer_products)
 if not s then return end
 if not s.hero then sync(s);return end
 I.sync(s)
 if s.pending_loot and s.pending_loot.ready then I.place_loot(s) end
 Campaign.artifact_bonus(s)
 s.applied=s.applied or {};s.artifact_names={}
 if R.active(s) and s.hero:is_alive() and s.pending_artifacts and #s.pending_artifacts>0 then
  local ok=I.buy(s,s.pending_artifacts[1],true);if ok then table.remove(s.pending_artifacts,1) else tell(s,'神器奖励待发放：请先清理物品栏空位') end
 end
 for id,n in pairs(s.artifacts) do s.artifact_names[C.artifacts[id].name]=n end
 for _,entry in ipairs(s.inventory) do
  if entry.artifact and entry.carried==false then
   local name=C.artifacts[entry.id].name;local n=(s.artifact_names[name] or 0)-entry.level
   s.artifact_names[name]=n>0 and n or nil
  end
 end
 -- 永恒钻石的金币产出属于装备派生属性，不能在卸下后留在永久收入中。
 local diamond_income=artifact(s,'永恒钻石') and math.floor(s.diamonds/10)*666 or 0
 s.stats.income=s.stats.income+diamond_income-(s.diamond_income or 0)
 s.diamond_income=diamond_income
 local h=s.hero;local eq=R.equipment_stats(s);local debuffs=monsters.debuffs(h)
 if s.auxiliary.recovery then
  local recovery=C.auxiliary.recovery.tuning
  eq.regen=eq.regen+recovery.regen+(s.auxiliary.recovery-1)*recovery.regen_step
 end
 s.equipment=eq
 local attrs={}
 s.white=C.hero.attribute+(math.max(1,s.hero_level or 1)-1)*C.hero.attribute_per_level
 s.green=s.green or {}
 for _,row in ipairs({{'strength','力量'},{'agility','敏捷'},{'intelligence','智力'}}) do
  local key,name=row[1],row[2]
  local n=(C.hero.attribute+s.stats[key]+s.stats.attributes)*(1+(s.stats[key..'_percent']+s.stats.attributes_percent)/100)
  if s.auxiliary.attributes then n=n*(1+C.auxiliary.attributes.tuning.conversion) end
  if artifact(s,'极品金币') then n=n+math.min(n*2,eq.steal/10) end
  apply(s,'单位'..name,s.white)
  apply(s,'额外'..name,n-s.white)
  attrs[key]=h:get(name);s.green[key]=attrs[key]-s.white
 end
 local primary=C.plan.units['单位类型'].H000['主属性']
 local form=C.heroes[s.evolutions[#s.evolutions]]
 if form and form.raw['主属性'] then primary=form.raw['主属性'] end
 local primary_value=({['力量']=attrs.strength,['敏捷']=attrs.agility,['智力']=attrs.intelligence})[primary] or 0
 local hp=(C.hero.hp+s.stats.hp+attrs.strength*100)*(1+s.stats.hp_percent/100)*(1-debuffs.hp/100)
 local attack=(C.hero.attack+s.stats.attack+attrs.intelligence+primary_value+(s.vars['主属性'] or 0)+(s.stats.attack_max or 0)*.5)*(1+s.stats.attack_percent/100)*(1-debuffs.attack/100)
 if s.hexes['超高回报'] then attack=attack+math.min(attack*3,s.stats.income/3) end
 local armor=C.hero.armor+s.stats.armor
 if s.skills.nature then armor=armor+S.learning.number(s,'nature','Armor') end
 if s.skills.spikes then armor=armor+S.learning.number(s,'spikes','Armor') end
 if artifact(s,'白甲') and artifact_age(s,'白甲')>=30 and artifact_age(s,'白甲')%30<10 then armor=armor+4000 end
 local aura=S.evolution.aura(s)
 armor=(armor+aura*320)*(1+s.stats.armor_percent/100)*(1+(s.stats.armor_ex+16*aura)/100)
 armor=armor*(1-debuffs.armor/100)
 armor=armor-(s.armor_zero_offset or 0)
 local regen=(C.hero.regen+s.stats.regen+attrs.strength*2)*(1+s.stats.regen_bonus/100)*(1+s.stats.regen_ex/100)*math.max(0,1-(debuffs.regen or 0)/100)
 apply(s,'单位生命',math.max(1,hp));apply(s,'单位攻击',math.max(0,attack));apply(s,'单位护甲',armor)
 apply(s,'固定物伤',FixedDamage.total(s.stats,'physical'));apply(s,'固定法伤',FixedDamage.total(s.stats,'spell'))
 local speed=math.max(-90,eq.speed+attrs.agility*.01-debuffs.speed)
 if game.clock()<(s.barrage_until or 0) then speed=(100+speed)*2-100 end
 apply(s,'攻击速度',speed);apply(s,'生命回复增量',regen-attrs.intelligence*.02)
 apply(s,'攻击距离',C.hero.range+s.stats.range+(s.missile_range_bonus or 0));apply(s,'攻击间隔',math.max(.1,C.hero.interval+s.stats.interval))
 apply(s,'暴击几率',s.stats.crit);apply(s,'暴击伤害',100+s.stats.crit_damage);apply(s,'闪避几率',s.stats.evasion)
 apply(s,'伤害减免',math.min(95,s.stats.reduction));apply(s,'移动速度',math.max(100,C.hero.move*(1-(debuffs.move or 0)/100)))
 if s.support_mode then
  apply(s,'单位攻击',1);apply(s,'攻击速度',100);apply(s,'攻击间隔',1.5);apply(s,'移动速度',500);apply(s,'暴击几率',0)
  if not s.applied_support_model then japi.SetUnitModel(h.handle,[[units\critters\Sheep\Sheep.mdl]]);h.show_name='辅助羊';h.XLS_data.name=h.show_name;h:set_size(1.5);h:add_restriction('无敌');s.applied_support_model=true end
 end
 while #s.workers_list<s.workers do local worker=hauling.add_worker(s.player);if not worker then break end;worker.worker:add_restriction('无敌');s.workers_list[#s.workers_list+1]=worker end
 for _,w in ipairs(s.workers_list) do w.load_amount=s.cargo;local speed=(160+C.hero.worker_move_bonus)*(1+(s.worker_speed_bonus or 0)/100);if w.thief_speed~=speed then w.worker:set('移动速度',speed);w.thief_speed=speed end end
 local id=s.evolutions[#s.evolutions]
 if id and id~=s.applied_form and not s.support_mode then local d=C.heroes[id];h.show_name=d.name;h.XLS_data.name=d.name;japi.SetUnitModel(h.handle,d.model);h:set_size(1);s.applied_form=id end
 projectiles.hero(s)
 if s.consumed_item then local it=s.consumed_item;if it.physical and not it.physical.removed then it.physical:remove() end;s.consumed_item=nil end
 if (s.tree_shift or 0)>0 and hauling.shift_tree then hauling.shift_tree(s.player,s.tree_shift);s.tree_shift=0 end
 if s.base_heal and M.base and M.base:is_alive() then M.base:set('生命',M.base:get('生命上限'));s.base_heal=false end
 if s.skills.nature and R.active(s) and not s.support_mode and h:is_alive() then
  s.summons=s.summons or {};local wanted=math.max(1,math.floor(S.learning.number(s,'nature','Count')))
  for i=#s.summons,wanted+1,-1 do if not s.summons[i].removed then s.summons[i]:remove() end;table.remove(s.summons,i) end
  while #s.summons<wanted do
   local wolf=assert(s.player:create_unit('搬运农民',h:get_point(),0))
   S.learning.style_wolf(s,wolf)
   wolf.show_name='幽灵狼';wolf.XLS_data={name=wolf.show_name}
   wolf:add_restriction('无敌');wolf:add_restriction('缴械')
   if wolf.set_pathing then wolf:set_pathing(false) end
   s.summons[#s.summons+1]=wolf
  end
  local pos=h:get_point();for i,tree in ipairs(s.summons) do if not tree.removed then local a=i*360/#s.summons;tree:set_point_mover2(game.point(pos[1]+math.cos(a)*130,pos[2]+math.sin(a)*130)) end end
 elseif s.summons then
  for _,tree in ipairs(s.summons) do if not tree.removed then tree:remove() end end;s.summons={}
 end
 S.sync_learning(s)
 -- 连续击杀仍立即结算属性；商店文案/技能图标合并到一次同步刷新。
 if defer_products==true then
  if not s.product_refresh_timer then
   s.product_refresh_timer=game.wait(50,function()
    s.product_refresh_timer=nil
    if R.active(s) and not M.ended then I.refresh(s) end
   end,'thief-products-refresh')
  end
 else
  if s.product_refresh_timer then s.product_refresh_timer:remove();s.product_refresh_timer=nil end
  I.refresh(s)
 end
 sync(s)
end
local function alive(list)
 local out={};for _,u in ipairs(list or {}) do if not u.removed and u:is_alive() then out[#out+1]=u end end;return out
end
local function cleanup(list) for _,u in ipairs(list or {}) do if not u.removed then u.thief_skip_rewards=true;u:remove() end end end
local function finish(s,won,reason)
 Treasure.close(s)
 if not R.finish(s,won,reason) then return end
 Progress.flush(s)
 S.clear_cut(s)
 S.clear_learning(s)
 S.clear_evolution(s)
 if monsters.clear_state then monsters.clear_state(s) end
 skill_test.cleanup(s)
 if s.support_target then s.support_target.spawn_bonus=math.max(0,(s.support_target.spawn_bonus or 0)-F.support.spawn_bonus);s.support_target=nil end
 cleanup(s.enemies);cleanup(s.challenge_units);cleanup(s.resource_units)
 cleanup(s.summons)
 Field.clear(s)
 for _,u in ipairs(M.stage_bosses or {}) do if u.thief_owner==s.id and u:is_alive() then u:remove() end end
 for _,w in ipairs(s.workers_list) do if w.timer then w.timer:remove() end;w.phase='stopped';if not w.worker.removed then w.worker:issue_order('stop') end end
 for _,timer in ipairs({s.skill_timer,s.income_timer,s.revive_timer}) do if timer then timer:remove() end end
 s.enemies={};s.resource_units={};s.challenge_units={}
 if s.hero then s.hero:issue_order('stop');s.hero:add_restriction('无敌');s.hero:add_restriction('缴械') end
 tell(s,reason)
 log.info('小偷局内结算',s.id,s.status,reason,'耗时',s.elapsed,'击杀',s.actual_kills)
end
function M.finish(won,reason)
 if M.ended then return end;M.ended=true;M.phase=won and 'victory' or 'defeat'
 for _,s in ipairs(M.states) do finish(s,won,reason) end
 if M.public_boss then M.public_boss:remove();M.public_boss=nil end
 if M.base and M.base:is_alive() then M.base:add_restriction('无敌') end
 if M.timer then M.timer:remove() end;if M.spawn_timer then M.spawn_timer:remove() end
end
local function point(s,x,y)
 local c=centers[s.id];local a=-(s.id-1)*90;return game.point(c[1]+x*math.cos(a)-y*math.sin(a),c[2]+x*math.sin(a)+y*math.cos(a))
end
local function set_unit(u,name,hp,attack,armor)
 u.show_name=name;u.XLS_data={name=name,art=''};u:set('单位生命',math.max(1,hp));u:set('单位攻击',attack);u:set('单位护甲',armor);u:set('生命',u:get('生命上限'));u:set_attack_type('物理');u:UI_add_hp_bar()
end
local function difficulty(s,raw,n,scale)
 local d=C.difficulties['难度'..s.difficulty];local hp=s.difficulty==1 and raw['最大生命值1'] or nil;local attack=s.difficulty==1 and raw['攻击力1'] or nil
 hp=hp or raw['最大生命值'] or raw['生命值'] or 1;attack=attack or raw['攻击力'] or 0
 local function extra(key) local val=d[key];if type(val)=='table' then return val[math.min(math.max(1,n or s.wave),#val)] or 0 else return val or 0 end end
 return (hp*(1+(d['最大生命值加成'] or 0)/100)+extra('波数额外最大生命值'))*(scale or 1),(attack*(1+(d['攻击力加成'] or 0)/100)+extra('波数额外攻击力'))*(scale or 1),(raw['护甲'] or 0)*(1+(d['护甲加成'] or 0)/100)+extra('波数额外护甲')
end
local monster_labels={
 ['黄金怪']='|cffffd878金币怪|r|n击杀获得金币',
 ['木材怪']='|cff7feb89木材怪|r|n击杀获得木材',
 ['杀敌怪']='|cffffc090杀敌怪|r|n击杀增加杀敌数',
 ['上限怪']='|cff9ecfff上限怪|r|n击杀提高出怪上限',
 ['小宝箱']='|cffffd878小宝箱|r|n击杀获得随机资源',
 ['奖励宝箱']='|cffffd878奖励宝箱|r|n击杀后选择奖励',
 ['超猩猩']='|cffff7979超猩猩|r|n高生命 · 重拳攻击',
 ['偷家猎人']='|cffff7979偷家猎人|r|n优先攻击基地',
 ['伏地兽']='|cffff7979伏地兽|r|n提高附近怪物伤害',
}
function M.create(s,raw,pos,scale,name,overhead)
 local u=assert(game.player[6]:create_unit('小偷初版怪物',pos,180),'怪物创建失败')
 u.thief_difficulty=C.difficulties['难度'..s.difficulty];u.thief_record=raw
 local chest=monsters.chests[raw['名字'] or raw['怪物名字']]
 local hp,attack,armor=difficulty(s,raw,s.wave,scale)
 if raw.thief_inherited then hp,attack,armor=raw['最大生命值'] or 1,raw['攻击力'] or 0,raw['护甲'] or 0 end
 local label_name=(raw['名字'] or ''):gsub('^%[特殊怪%]','')
 u.thief_overhead=overhead or monster_labels[label_name]
 if not u.thief_overhead and raw['是精英怪'] then u.thief_overhead='|cffffc090'..(name or raw['名字'] or '精英怪')..'|r' end
 set_unit(u,name or raw['名字'] or raw['怪物名字'] or '挑战怪',hp,attack,armor)
 u.XLS_data.art=raw['图标'] or ''
 u.thief_owner=s.id;u.thief_elite=raw['是精英怪'];u:set('攻击距离',raw['攻击范围'] or 150);u:set('攻击间隔',raw['攻击间隔'] or 1.5);u:set('移动速度',raw['移动速度'] or 220)
 if chest then
  local visual={};for key,value in pairs(raw) do visual[key]=value end;visual['模型']=chest.model
  monster_models.apply(u,visual)
  u:set('移动速度',0);u:add_restriction('定身')
  u:remove_ability('Amov')
  if jass.SetUnitMoveSpeed then jass.SetUnitMoveSpeed(u.handle,0) end
  if not chest.attack then u:add_restriction('缴械') end
 else monster_models.apply(u,raw) end
 projectiles.unit(u,raw)
 if not chest or chest.attack then
  u:issue_order('attack',s.hero)
  u:loop(1500,function(timer)
   if M.ended or not u:is_alive() then timer:remove();return end
   if u.thief_public then
    local target=Treasure.target(M,u)
    if target and u:get_current_attack_target()~=target then u:issue_order('attack',target) end
    return
   end
   if not R.active(s) then timer:remove();return end
   local target=s.hero:is_alive() and s.hero or M.base
   if u.thief_rush_base then target=M.base end
   if u.thief_wave and M.base and s.hero:get_point():distance(u:get_point())>1800 then target=M.base end
   local current=u:get_current_attack_target()
   if target and target:is_alive() and (not current or u.thief_rush_base and current~=target) then u:issue_order('attack',target) end
  end)
 else u:issue_order('stop') end
 u:event_path('thief-v1-kill')('单位-死亡')(function()
  if u.thief_paid or u.thief_skip_rewards or not spawning.valid(s) then return end;u.thief_paid=true
  local kills=s.hexes['躺平能力提升'] and 0 or (raw['杀敌奖励'] or 1)+s.stats.kill_bonus
  R.transact(s,{gold=(raw['黄金奖励'] or 0)+s.stats.kill_gold,kills=kills},'击杀'..u.show_name)
  if raw['击杀奖励'] and not u.thief_resource then R.apply(s,raw['击杀奖励'],{lv=1}) end
  S.kill(s,u);Campaign.kill(s,u);Progress.discover(s,'monster',u.thief_wave);M.refresh(s,true)
  game.wait(5000,function() if not u.removed then u:remove() end end)
 end)
 monsters.bind(u,s,raw,M.create)
 return u
end
local function fail_challenge(s,reason)
 if R.fail_challenge(s) then cleanup(s.challenge_units);s.challenge_units={};s.boss=nil;tell(s,reason..'；主线自动挑战已关闭');s.auto=false end
end
local function start_challenge(s,kind)
 kind=kind or 'main';if not s.hero or not s.hero:is_alive() then return false,'英雄尚未创建或已死亡，不能挑战' end
 if s.support_mode then return false,'辅助形态不能单独发起挑战' end
 local ok,msg=R.start_challenge(s,kind);if not ok then return ok,msg end
 local token=s.challenge_id;local raw,scale,count
 if kind=='main' then raw=C.main[s.main_completed+1];count=raw['挑战数量']
 elseif kind=='evolution' then raw=C.plan.units['怪物'][F.challenges.evolution_units[#s.evolutions+1]];count=1
 elseif kind=='hex' then raw=C.plan.units['怪物'][F.challenges.hex_unit];local trial=plan.trials[s.special.trial];scale=C.hex_scale^s.hex_completed*trial.scale;count=trial.count
 elseif kind=='expedition' then local ex=plan.expedition;raw=C.plan.units['怪物'][ex.unit];scale=ex.scale*ex.growth^s.expedition;count=1
 elseif kind=='swallow' then raw=C.plan.units['怪物'][F.challenges.swallow_unit];scale=F.challenges.swallow_scale^s.swallowed;count=1 end
 s.challenge_units={};s.challenge_remaining=count
 local challenge_point=spawning.near(s,nil,nil,true)
 local challenge_labels={main='主线挑战 · 第'..(s.main_completed+1)..'关',evolution='进化挑战',hex='符文试炼',expedition='远征 · 第'..(s.expedition+1)..'关',swallow='宝石吞噬挑战'}
 if kind=='hex' then
  local t=plan.trials[s.special.trial]
  challenge_labels.hex=t.name..'试炼'
  msg=msg..' · '..t.hint
 end
 for i=1,count do
  local u=M.create(s,raw,challenge_point,scale,raw['怪物名字'] or raw['名字'],'|cff9ecfff'..challenge_labels[kind]..'|r');s.challenge_units[#s.challenge_units+1]=u
  if i==1 then s.boss=u end
  if kind=='hex' then Campaign.trial(s,u,i) end
  u:event_path('thief-v1-challenge')('单位-死亡')(function()
   if token~=s.challenge_id or u.thief_challenge_paid or not R.active(s) then return end
   u.thief_challenge_paid=true;s.challenge_remaining=s.challenge_remaining-1
   if s.special and s.special.trial==2 and s.challenge_remaining==1 and s.boss:is_alive() then s.boss:remove_restriction('无敌') end
   if s.challenge_remaining==0 and R.complete_challenge(s,token) then
    game.instance:event_notify('UI飘字',{type='成长奖励',text=kind=='main' and ('主线 '..s.main_completed..'/'..C.main_count) or '挑战成功',point=u:get_point(),target=u,player=s.player})
    s.boss=nil;s.challenge_units={};tell(s,kind=='main' and ('主线 '..s.main_completed..'/'..C.main_count..' 已完成，阶段 '..s.main_stage..'/'..C.main_stages) or kind=='evolution' and '进化挑战成功，请在英雄进化窗口选择英雄' or kind=='expedition' and ('远征 '..s.expedition..'/'..plan.expedition.stages..' · 远征币 +'..plan.expedition.shards) or kind=='swallow' and '吞噬成功，主装属性永久保留，已释放背包格。' or '挑战成功，请选择符文');M.refresh(s)
    if s.auto and kind=='main' then game.wait(F.challenges.auto_delay*1000,function() if R.active(s) and s.auto and s.challenge=='ready' and s.hero:is_alive() then start_challenge(s) end end) end
   end
  end)
 end;return true,msg
end
function M.stand(s,on)
 if not s.hero then return end
 on=not not on;if s.stand==on then return end;s.stand=on
 if on then s.hero:add_restriction('定身') else s.hero:remove_restriction('定身') end
end
local function spawn(s)
 if not spawning.valid(s) or M.phase~='waves' or M.wave<1 or M.ended then return end
 s.enemies=alive(s.enemies);local cap=(M.wave==1 and F.spawn.first_cap or math.min(F.spawn.base_cap+M.wave*F.spawn.cap_per_wave,F.spawn.max_cap))+(s.spawn_bonus or 0)+(s.black_hole_until and s.elapsed<s.black_hole_until and F.spawn.black_hole_bonus or 0)
 local current=#s.enemies
 for _,u in ipairs(M.stage_bosses or {}) do if u.thief_owner==s.id and not u.removed and u:is_alive() then current=current+1 end end
 if current>=cap then return end
 local count=math.min(cap-current,math.floor(1+(cap-current)*F.spawn.refill_ratio))
 for i=1,count do
  s.spawned=s.spawned+1;local raw=C.waves[M.wave];local pos
  if s.night and T.random(s,100)<=M.wave then
   local style=C.plan.units['怪物']['gd0'..T.random(s,math.max(1,math.min(3,s.difficulty//2+1)))];local copy={};for k,n in pairs(raw) do copy[k]=n end
   copy['名字']=style['名字'];copy['技能']=style['技能'];copy['模型']=style['模型'];copy['是精英怪']=true;projectiles.style(copy,style);raw=copy;pos=spawning.fixed(s)
  end
  local u=M.create(s,raw,pos or spawning.near(s),s.phase_two and plan.expedition.enemy_hp or 1);u.thief_wave=M.wave;s.enemies[#s.enemies+1]=u;if M.base then u:issue_order('attack',M.base:get_point()) end
 end
end
function M.small_chest(s,pos,multiplier)
 local raw={};for k,v in pairs(C.plan.units['怪物'].gba3) do raw[k]=v end
 local wave=M.wave;raw['最大生命值']=25+1000*wave^3;raw['护甲']=20+wave*2
 local chest=M.create(s,raw,pos);chest.thief_small_chest=true;s.enemies[#s.enemies+1]=chest
 chest:event_path('thief-small-chest')('单位-死亡')(function()
  if chest.thief_chest_paid or chest.thief_skip_rewards or not spawning.valid(s) then return end
  chest.thief_chest_paid=true
  local factor=(multiplier or 1)*(1+(s.vars['宝箱奖励加成'] or 0)/100)
  local rewards={{lumber=(15+wave*5)*factor},{gold=4000*wave^3*factor},{xp=(50+wave*30)*factor},{kills=(100+wave*30)*factor}}
  local reward=rewards[T.random(s,4)]
  if reward.xp then s.hero:addXp(reward.xp) else R.transact(s,reward,'小宝箱') end
  M.refresh(s)
 end)
 return chest
end
local function begin_wave()
 M.wave=M.wave+1;M.phase='waves';M.remaining=F.waves[M.wave].seconds or F.match.wave_seconds
 for _,s in ipairs(M.states) do s.wave=M.wave;s.remaining=M.remaining
  if F.waves[M.wave].choice then R.enqueue(s,F.waves[M.wave].choice) end
  if spawning.valid(s) then
   local reward_wave=M.wave%F.reward_chest.every==0
   if not reward_wave then M.small_chest(s,spawning.near(s,nil,nil,true,450)) else
   local d=F.reward_chest;local raw={}
   for k,v in pairs(C.plan.units['怪物'][reward_wave and d.unit or 'gba3']) do raw[k]=v end
   raw['最大生命值']=50+d.hp_base+d.hp_per_wave_cubed*M.wave^3
   raw['护甲']=d.armor_base+d.armor_per_wave*M.wave
   local chest=M.create(s,raw,spawning.near(s,nil,nil,true,450));chest.thief_reward_chest=reward_wave
   chest:event_path('thief-reward-chest')('单位-死亡')(function()
    if not reward_wave or chest.thief_skip_rewards or chest.thief_reward_paid or not spawning.valid(s) then return end
    chest.thief_reward_paid=true;R.enqueue(s,'reward_chest');M.refresh(s)
   end)
   s.enemies[#s.enemies+1]=chest
   end
  end
  tell(s,'第'..M.wave..'/'..C.wave_count..'波：守住基地，推进主线与进化。')
  if s.difficulty>=F.events.special_difficulty and M.wave%F.events.special_period==F.events.special_remainder and R.active(s) and not s.support_mode then
   local pool={};for _,id in ipairs(C.sorted(C.plan.units['怪物'])) do if C.plan.units['怪物'][id]['类型']=='特殊怪' then pool[#pool+1]=id end end
   if #pool>0 then local special=C.plan.units['怪物'][pool[T.random(s,#pool)]];local raw={};for k,val in pairs(C.waves[M.wave]) do raw[k]=val end;raw['名字']='[特殊怪]'..special['名字'];raw['技能']=special['技能'];raw['最大生命值']=raw['最大生命值']*(1+(2000+M.wave*150)/100);raw['攻击力']=raw['攻击力']*31;raw['护甲']=raw['护甲']*2;raw['模型']=special['模型'];projectiles.style(raw,special);local u=M.create(s,raw,spawning.fixed(s,true));u.thief_elite=true;u.thief_event=true;s.enemies[#s.enemies+1]=u end
  end
 end
end
local function wave_gap(seconds)
 if seconds>0 then M.phase='wave_gap';M.remaining=seconds else begin_wave() end
end
local function end_wave()
 if F.match.wave_reward then for _,s in ipairs(M.states) do R.enqueue(s,F.match.wave_reward) end end
 local stage=C.boss_waves[M.wave]
 if stage then M.phase='boss_warning';M.boss_warning=stage.warning
 else wave_gap(F.match.wave_gap) end
end
function M.resolve_boss()
 if M.ended or M.phase~='boss' or #alive(M.stage_bosses)>0 then return false end
 M.boss_left=nil
 local stage=assert(C.boss_waves[M.wave]);if stage.final then Treasure.open(M)
 else
  wave_gap(stage.resume_seconds or F.match.wave_gap)
  for _,state in ipairs(M.states) do
   if R.active(state) and not state.support_mode then for i=1,stage.reward_count do local reward=M.create(state,C.plan.units['怪物'][stage.reward_unit],point(state,(i%5)*60,(i//5)*60));state.enemies[#state.enemies+1]=reward;game.wait(stage.reward_lifetime*1000,function() if not reward.removed then reward:remove() end end) end end
   tell(state,'第'..M.wave..'波BOSS已全灭，'..(stage.resume_seconds or F.match.wave_gap)..'秒后继续防守。')
  end
  Campaign.stage(M)
 end;return true
end
local function boss_wave()
 local stage=assert(C.boss_waves[M.wave]);M.phase='boss';M.boss_left=stage.seconds;M.stage_bosses={}
 M.boss_styles=M.boss_styles or {table.unpack(F.boss_styles)}
 local style=C.plan.units['怪物'][table.remove(M.boss_styles,T.random(M.states[1],#M.boss_styles))]
 local raw={};for k,val in pairs(C.plan.units['怪物'][stage.unit]) do raw[k]=val end
 raw['名字']=style['名字'];raw['技能']=style['技能']
 raw['模型']=style['模型'];raw['模型大小']=style['模型大小']
 projectiles.style(raw,style)
 for _,s in ipairs(M.states) do if R.active(s) and not s.support_mode then
  local u=M.create(s,raw,spawning.fixed(s),1,raw['名字']..'·第'..M.wave..'波BOSS');u.thief_boss=true
  M.stage_bosses[#M.stage_bosses+1]=u
  if s.difficulty>=F.boss_skill_difficulty then monsters.random(u,s,stage.skills) end
  u:event_path('thief-v1-stage')('单位-死亡')(function()
   if u.thief_stage_paid or M.ended then return end;u.thief_stage_paid=true;Campaign.boss_loot(s,u);R.enqueue(s,'rare')
   M.resolve_boss()
  end)
 end end
end
function M.building_summons(s,u,raw)
 if not spawning.valid(s) or u.thief_skip_rewards or not raw['死亡小boss召唤'] then return end
 local choices={};for name,count in raw['死亡小boss召唤']:gmatch('([^|]+)%*(%d+)') do choices[#choices+1]={name=name:gsub('^n',''),count=tonumber(count)} end
 if #choices==0 then return end
 local chosen=choices[T.random(s,#choices)];local boss_raw,elites
 elites={}
 for _,id in ipairs(C.sorted(C.plan.units['怪物'])) do local row=C.plan.units['怪物'][id]
  if row['名字']==chosen.name then boss_raw=row end
  if row['类型']=='建筑精英怪' then elites[#elites+1]=row end
 end
 if not boss_raw then return end
 -- 死亡通知仍在伤害/原生事件栈中，下一次同步时钟再创建单位。
 local x,y=u:get_point():get();local death_point=game.point(x,y)
 game.wait(0,function()
 if not spawning.valid(s) or u.thief_skip_rewards then return end
 local boss
 for _=1,chosen.count do boss=M.create(s,boss_raw,death_point);s.enemies[#s.enemies+1]=boss end
 for _=1,raw['死亡精英怪召唤'] or 0 do
  if #elites==0 then break end
  local source=elites[T.random(s,#elites)];local inherited={};for key,value in pairs(source) do inherited[key]=value end
  inherited.thief_inherited=true;inherited['最大生命值']=boss:get('生命上限')*.2
  inherited['攻击力']=boss:get('攻击')*.5;inherited['护甲']=boss:get('护甲')*.5
  local elite=M.create(s,inherited,death_point)
  s.enemies[#s.enemies+1]=elite
 end
 end,'thief-building-summons')
end
local function setup_buildings(s)
 s.buildings={}
 for i,d in ipairs(C.buildings) do
  local u=s.id==1 and game.undead_towers and game.undead_towers[i]
  local raw=C.plan.units['怪物'][d.unit]
  if not u then u=assert(game.player[6]:create_unit('小偷初版怪物',point(s,-1246+(i-1)*576,((i%2)*2-1)*300),270)) end
  local hp,atk,armor=difficulty(s,raw,1);set_unit(u,d.id=='tower2' and '幽魂之塔2' or d.id=='abyss2' and '牺牲深渊2' or raw['名字'],hp,atk,armor)
  u.thief_owner=s.id;u.thief_building=true;u.thief_building_unit=d.unit
  s.buildings[i]=u;u:add_restriction('无敌')
  if d.id=='mine' then s.mine=u end
  if not R.unlocked(s,d.id) then u:add_restriction('缴械');u.gate_disarmed=true end
  u:event_path('thief-v1-building')('单位-死亡')(function()
   if u.thief_skip_rewards or u.thief_building_paid or not R.unlocked(s,d.id) or not spawning.valid(s) then return end
   u.thief_building_paid=true
   M.building_summons(s,u,raw)
   if R.building(s,d.id) then Campaign.unlock(s);tell(s,'已击杀 '..u.show_name..'，对应任务／挑战已解锁');M.refresh(s) end
  end)
 end
end
local function setup_state(p)
 local seed=game.rnd and game.rnd.state and game.rnd.state(1,1000000) or p.id*7919
 local s=R.new(p.id,seed);p.thief=s;s.player=p;s.enemies={};s.resource_units={};s.workers_list={};s.buildings={};s.spawned=0
 s.hero_ready=false
 M.states[#M.states+1]=s
 return s
end
local function setup_hero(s)
 if s.hero_ready then return true end
 local p=s.player
 Archive.load(s)
 local hero=require('game.map.player.hero_init').create(p)
 if not hero then error('创建玩家英雄失败：'..s.id,0) end
 s.hero=hero
 local primary=p.lumber_hauling or hauling.start(p);if primary then primary.worker:add_restriction('无敌');s.workers_list[1]=primary end
 local scene=p.lumber_hauling;s.home=scene and scene.shop:get_point() or game.point(500,432);s.battle=point(s,-850,0)
 s.hero.thief_record=s.vars;s.hero_level=s.hero:get_level();s.hero.show_name='小偷';s.hero.XLS_data={name='小偷',art=''};s.hero:remove_skill('三连溅射');s.hero:set_attack_type('物理')
 japi.SetUnitModel(s.hero.handle,[[units\undead\Acolyte\Acolyte.mdl]]);s.hero:set_size(1.5)
 if s.hero.set_data then local xp=require('game.map.thief.experience');s.hero:set_data('xp_need',xp);s.hero:set_data('xp_need2',xp);s.hero:set_data('max_level',1000000000) end
 for _,key in ipairs({'力量提升生命','力量成长','敏捷成长','智力成长','生命成长','智力提升魔法','魔法成长','敏捷提升攻击','攻击成长','额外力量','额外敏捷','额外智力','全属性','额外攻击','额外生命','额外护甲'}) do s.hero:set(key,0) end
 s.hero:set('单位魔法',C.hero.mana);s.hero:set('魔法',C.hero.initial_mana)
 I.attach(s);M.refresh(s);s.hero:set('生命',s.hero:get('生命上限'));S.bind(s,M.refresh);setup_buildings(s)
 s.hero:event_path('thief-v1-level')('单位-英雄升级')(function() T.level_up(s,s.hero:get_level(),R.enqueue);M.refresh(s) end)
 s.hero:event_path('thief-v1-death')('单位-死亡')(function()
  if not R.active(s) or s.revive_timer then return end;S.clear_cut(s);S.clear_learning(s);S.clear_evolution(s);s.deaths=s.deaths+1;M.stand(s,false);fail_challenge(s,'英雄死亡，挑战失败');s.auto=false;s.revive_left=C.revive_seconds
  s.revive_left=s.revive_left+(s.extra_revive or 0)
  s.revive_timer=game.loop(500,function(timer) if not R.active(s) then timer:remove();return end;s.revive_left=s.revive_left-.5;if s.revive_left<=0 then timer:remove();s.revive_timer=nil;s.hero:revive(s.home);s.hero:set('魔法',C.hero.mana);p:setCamera(s.home) end end)
 end)
 game.instance:event_path('thief-v1-lumber-'..s.id)('科技商店-木材交付UI')(function(_,data)
  if data.player~=p or not R.active(s) or s.cleared or M.phase=='mode' or M.phase=='talent' then return end
  if s.lumber_overdraft then R.transact(s,{kills=data.amount*10},'透支技能点运输转换') else R.transact(s,{lumber=data.amount},'农民运输') end
  if s.hexes['鱼人下矿'] then s.stats.steal=s.stats.steal+1 end
  sync(s)
 end)
 game.instance:event_path('thief-v1-harvest-'..s.id)('小偷-伐木完成')(function(_,data)
  if data.player~=p or not R.active(s) or s.cleared or M.phase=='mode' or M.phase=='talent' then return end
  s.chest_xp=s.chest_xp+data.amount
  while s.chest_xp>=s.chest_need do s.chest_xp=s.chest_xp-s.chest_need;s.chest_need=s.chest_need+F.growth.chest_step;M.chest(s) end
 end)
 s.skill_timer=game.loop(100,function() if R.active(s) and M.phase~='mode' and M.phase~='talent' then S.tick(s) end end)
 s.income_timer=game.loop(50,function()
  if M.phase~='mode' and M.phase~='talent' and s.talent and T.income(s,50,function(state,delta,reason)
   local gold,wood=state.gold,state.lumber
   local ok=R.transact(state,delta,reason)
   if ok then
    local paid_gold,paid_wood=state.gold-gold,state.lumber-wood
    if paid_gold>0 or paid_wood>0 then
     game.instance:event_notify('小偷-被动收入飘字',{player=state.player,shop=state.tech_shop,gold=math.max(0,paid_gold),lumber=math.max(0,paid_wood)})
    end
   end
   return ok
  end) then sync(s) end
 end)
 s.hero_ready=true
 if p==game.player.self and p.sendMsg then p:sendMsg('局外已加载 · 历史通关 '..s.archive.wins..' 次',6) end
 return true
end
function M.chest(s)
 s.chest_total=s.chest_total+1
 local maximum=(s.vars['伐木宝箱解锁传说'] or 0)>0 and 4 or 3
 local count=math.min(F.growth.chest_max_options,math.max(1,s.vars['伐木宝箱选项'] or F.growth.chest_options));local epic=(s.vars['伐木宝箱首出史诗'] or 0)>0 and s.chest_total==1 and T.random(s,count) or 0
 local chosen,qualities,selected={},{},{}
 for i=1,count do
  local total=0;for q=1,maximum do total=total+F.growth.chest_weights[q] end
  local roll=T.random(s,total);local quality=maximum;for q=1,maximum do roll=roll-F.growth.chest_weights[q];if roll<=0 then quality=q;break end end;if i==epic then quality=3 end
  local pool,total={},0
  for _,id in ipairs(C.sorted(C.chests)) do local d=C.chests[id];if not selected[id] and quality>=d.min and quality<=d.max then local weight=d.raw['降低出现概率'] and F.growth.chest_rare_weight or F.growth.chest_normal_weight;pool[#pool+1]={id=id,weight=weight};total=total+weight end end
  if #pool>0 then local draw=T.random(s,total);for _,d in ipairs(pool) do draw=draw-d.weight;if draw<=0 then chosen[#chosen+1]=d.id;qualities[#qualities+1]=quality;selected[d.id]=true;break end end end
 end
 s.next_choice=s.next_choice+1;s.choices[#s.choices+1]={id=s.next_choice,kind='chest',qualities=qualities,options=chosen}
end
function M.recover(s)
 local hero=s.hero
 if hero and hero:is_alive() then
  A.heal(s,hero:get('生命上限')*s.equipment.regen)
  hero:set('魔法',math.min(hero:get('魔法上限'),hero:get('魔法')+C.hero.mana_regen+hero:get('智力')*.1))
 end
end
local tick_log_at={}
local function tick_state(s)
 if not R.active(s) or not s.hero_ready then return end
 if s.player.leaved then finish(s,false,'玩家已离开');return end
 local started=os.clock()
 s.elapsed=M.elapsed;s.wave=M.wave;s.remaining=M.remaining
 Campaign.tick(s)
 if s.profile and s.elapsed%60==0 then
  if s.mode=='idle' then Progress.reward(s,1,'idle') else Progress.flush(s) end
 end
 M.resource_tick(s)
 if M.mode=='normal' then s.night=M.wave>0 and M.wave%plan.night_period==plan.night_offset
 else local hour=jass.GetFloatGameState and jass.GetFloatGameState(jass.GAME_STATE_TIME_OF_DAY) or 12;s.night=hour>=18 or hour<6 end
 if s.night and not s.was_night and s.difficulty>=F.events.night_difficulty and s.wave>0 and not s.support_mode then
  local base=C.plan.units['怪物'].gd04;local raw={};for k,val in pairs(base) do raw[k]=val end
  raw['名字']='[夜晚小BOSS]'..raw['名字'];raw['最大生命值']=raw['最大生命值']*(1+(2000+s.wave*500)/100)*3;raw['攻击力']=raw['攻击力']*62;raw['护甲']=(raw['护甲'] or 0)*4;raw['黄金奖励']=100*s.wave;raw['击杀奖励']='木材+'..(2+s.wave//5)
  for i=1,F.events.night_count do local u=M.create(s,raw,spawning.fixed(s));u.thief_elite=true;s.enemies[#s.enemies+1]=u end
 end;s.was_night=s.night
 local after_spawn=os.clock()
 if s.hexes['奖励关卡'] then for _,u in ipairs(s.enemies) do if u:is_alive() then u.thief_day_attack=u.thief_day_attack or u:get('单位攻击');u:set('单位攻击',u.thief_day_attack*(s.night and .5 or 1)) end end end
 A.tick(s)
 M.recover(s)
 if s.challenge=='running' then s.challenge_left=s.challenge_left-1;if s.challenge_left<=0 then fail_challenge(s,'主线超时') end elseif s.challenge=='cooldown' then s.retry_left=s.retry_left-1;if s.retry_left<=0 then s.challenge='ready' end end
 if s.special then s.special.left=s.special.left-1;if s.special.left<=0 then fail_challenge(s,'挑战超时') end end
 if s.auto and s.challenge=='ready' and not s.special and s.hero:is_alive() then start_challenge(s) end
 if s.stand and s.hero:is_alive() and not s.hero:get_current_attack_target() then local target=S.targets(s,s.hero:get_point(),s.hero:get('攻击距离'),1)[1];if target then s.hero:issue_order('attack',target) end end
 local after_actions=os.clock()
 if s.gold>=R.exchange_rate(s) then R.exchange(s) end
 R.transact(s,{kills=s.stats.kill_income},'每秒杀敌')
 if s.stats.xp_income>0 then s.hero:addXp(s.stats.xp_income) end
 for _,key in ipairs({'strength','agility','intelligence'}) do s.stats[key]=s.stats[key]+s.stats[key..'_income'] end
 if s.heroes.AB11 and s.hero:is_alive() and not s.support_mode then local n=math.min(2,120-(s.paladin_armor or 0));s.paladin_armor=(s.paladin_armor or 0)+n;s.stats.armor=s.stats.armor+n end
 if s.level_scroll then s.level_scroll=s.level_scroll+1;if s.hero.set_level then s.hero:set_level(s.hero:get_level()+1) end;if s.level_scroll>=2 and S.roll(s,35) then s.level_scroll=nil end end
 if artifact(s,'永恒钻石') and artifact_age(s,'永恒钻石')>0 and artifact_age(s,'永恒钻石')%3==0 then R.transact(s,{diamonds=1},'永恒钻石') end
 if artifact(s,'鸡太美') then for _,time in ipairs(s.artifact_times['鸡太美']) do if s.elapsed>time and (s.elapsed-time)%20==0 then s.stats.final=s.stats.final+1 end end end
 if artifact(s,'凤凰羽翼') or artifact(s,'能量法杖') then for _,u in ipairs(S.targets(s,s.hero:get_point(),1000,20)) do if artifact(s,'凤凰羽翼') then S.hit(s,u,s.hero:get('力量')*50,'物理','phoenix',true) end;if artifact(s,'能量法杖') then S.hit(s,u,s.hero:get('智力')*50,'法术','phoenix',true) end end end
 if artifact(s,'治疗能量石') then for _,other in ipairs(M.states) do if other.hero and R.active(other) and other.hero:get_point():distance(s.hero:get_point())<=3000 and other.last_heal_stone_tick~=M.elapsed then A.heal(other,other.hero:get('生命上限')*.02);other.last_heal_stone_tick=M.elapsed end end end
 s.kill_refresh_left=s.kill_refresh_left-1;if s.kill_refresh_left<=0 then s.kill_refresh_left=F.shops.kill_refresh_seconds;s.kill_refreshes=math.max(1,s.kill_refreshes) end
 if s.kills>=F.shops.kill_unlock and not s.kill_shop_open then R.refresh_kill(s) end
 if s.support_target and (not R.active(s.support_target) or s.support_target.player.leaved or s.support_target.support_target) then s.support_target.spawn_bonus=math.max(0,(s.support_target.spawn_bonus or 0)-F.support.spawn_bonus);s.support_target=nil;tell(s,'主C已失效，辅助加成已回滚') end
 if s.team_lumber_reward then for _,other in ipairs(M.states) do R.transact(other,{lumber=s.team_lumber_reward},'全民木材') end;s.team_lumber_reward=nil end
 s.enemies=alive(s.enemies);s.resource_units=alive(s.resource_units)
 local after_rewards=os.clock()
 M.refresh(s)
 local finished=os.clock()
 -- 仅用于本地诊断，不据耗时调整同步玩法；每位玩家最多10秒输出一次。
 if log.debug and finished-started>=.012 and finished-(tick_log_at[s.id] or -math.huge)>=10 then
  tick_log_at[s.id]=finished
  log.debug(('局内结算分段 player=%d total=%.1fms spawn=%.1fms actions=%.1fms rewards=%.1fms refresh=%.1fms'):format(
   s.id,(finished-started)*1000,(after_spawn-started)*1000,(after_actions-after_spawn)*1000,
   (after_rewards-after_actions)*1000,(finished-after_rewards)*1000))
 end
end
function M.tick()
 if M.ended then return end
 if M.phase=='treasure' then Treasure.tick(M);return end
 M.session_elapsed=(M.session_elapsed or 0)+1
 for _,s in ipairs(M.states) do if R.active(s) and s.player.leaved then finish(s,false,'玩家已离开') end end
 local active=false;for _,s in ipairs(M.states) do if R.active(s) then active=true end end;if not active then M.finish(false,'所有玩家均已离开');return end
 if M.phase=='mode' then M.mode_left=(M.mode_left or F.match.mode_seconds)-1;for _,s in ipairs(M.states) do s.mode_left=M.mode_left end;if M.mode_left<=0 then M.select_mode(F.match.default_difficulty,'idle') end;return end
 if M.phase=='talent' then
  if M.mode=='idle' then
   M.idle_pick_left=(M.idle_pick_left or plan.idle_pick_seconds)-1
   if M.idle_pick_left<=0 then
    for _,s in ipairs(M.states) do
     if R.active(s) and not s.talent and not s.player.leaved then M.action(s.player,'choose_talent',s.opening_talent.token,1) end
    end
   end
  end
  M.complete_startup();return
 end
 if M.resolve_boss() then return end
 M.elapsed=M.elapsed+1
 if M.phase=='preparation' then M.remaining=M.remaining-1;if M.remaining<=0 then begin_wave() end
 elseif M.phase=='waves' then M.remaining=M.remaining-1;if M.remaining<=0 then end_wave() end
 elseif M.phase=='wave_gap' then M.remaining=M.remaining-1;if M.remaining<=0 then begin_wave() end
 elseif M.phase=='boss_warning' then M.boss_warning=M.boss_warning-1;if M.boss_warning<=0 then boss_wave() end
 elseif M.phase=='boss' then M.boss_left=M.boss_left-1;if M.boss_left<=0 then M.finish(false,'BOSS战'..C.boss_waves[M.wave].seconds..'秒超时，全队未能击败全部BOSS');return end
 elseif M.phase=='idle' and M.elapsed>=F.match.idle_seconds then M.finish(true,'挂机计时结束');return end
 for _,s in ipairs(M.states) do tick_state(s) end
 local active=false;for _,s in ipairs(M.states) do if R.active(s) then active=true end end;if not active then M.finish(false,'所有玩家均已离开') end
end
function M.select_mode(difficulty,mode)
 if M.phase~='mode' or type(difficulty)~='number' or difficulty%1~=0 or difficulty<1 or difficulty>C.difficulty_count then return false,'模式已确定或难度无效' end
 M.difficulty=difficulty;M.mode=mode=='idle' and 'idle' or 'normal';M.phase='talent';M.remaining=math.max(F.match.preparation_base-difficulty,F.match.preparation_min)
 for _,s in ipairs(M.states) do
  s.difficulty=difficulty;s.mode=M.mode;s.mode_selected=true;s.remaining=M.remaining
  if R.active(s) then tell(s,'难度已确定，请选择开局天赋');game.instance:event_notify('小偷-开局天赋',s.player) end
 end;return true
end
function M.building_values(s,raw) return difficulty(s,raw,1) end
function M.action(p,action,a,b)
 local s=p and p.thief;if not R.active(s) or p.leaved then return end
 if M.phase=='treasure' then
  if action=='meta' then local ok,msg=Progress.action(s,a,b);tell(s,msg);if ok then M.refresh(s) end;return end
  if action=='treasure' then
   local ok,msg=Treasure.start(M,s,a);tell(s,msg)
   if ok then game.instance:event_notify('小偷-开始存档挑战',p) end
   return
  end
  if action~='battle' and action~='home' and action~='stand' then return end
 end
 if M.startup_error then tell(s,'开局初始化失败，请重新开始本局');return end
 if action=='choose_talent' and M.phase~='talent' then tell(s,M.phase=='mode' and '请先选择本局难度' or '开局天赋选择已结束');return end
 if action~='mode' and action~='choose_talent' and (M.phase=='mode' or M.phase=='talent' or not s.hero_ready) then tell(s,M.phase=='mode' and '请先选择本局难度' or '等待所有玩家选择天赋并创建英雄');return end
 local ok,msg,product
 if action=='shop_buy' then
  product=s.products and s.products[a];if not product or product.skill.owner~=product.store or product.skill.owner_player~=p or not product.store:is_alive() then return end
  s.product_clicks=s.product_clicks or {};local now=game.clock();if s.product_clicks[a] and now-s.product_clicks[a]<120 then return end;s.product_clicks[a]=now;action,a,b=product.action,product.id,product.argument
 end
 if action=='skill_test' then
  ok,msg=skill_test.action(s,a,b)
  if ok and a~='reset_stats' and a~='stop' and a~='restore' and a~='clear_targets' then
   for _,state in ipairs(M.states) do state.sandbox=true end
   msg=(msg or '')..' · 测试局不发放永久奖励'
  end
 elseif action=='meta' then ok,msg=Progress.action(s,a,b)
 elseif action=='reset_trophy' and s.trophies and s.trophies>0 then
  local n=s.trophies;s.trophies=0;s.stats.final=s.stats.final+n*2
  ok,msg=true,'消耗战利品，获得本局最终伤害 +'..(n*2)..'%'
 elseif action=='choose_talent' then ok,msg=R.choose_talent(s,a,b);if ok then M.complete_startup();game.instance:event_notify('小偷-天赋选择成功',p,s.talent_results) end
 elseif action=='mode' then local host;for _,state in ipairs(M.states) do if R.active(state) and not state.player.leaved then host=state.id;break end end;if p.id~=host then msg='由首位有效玩家选择模式' else ok,msg=M.select_mode(a,b) end
 elseif action=='buy' and product then ok,msg=I.buy(s,a)
 elseif action=='summon' then ok,msg=Campaign.summon(M,s)
 elseif action=='shape' then ok,msg=I.shape(s,a,b)
 elseif action=='take_loot' then ok,msg=I.take_loot(s,a)
 elseif action=='view_loot' then p:setCamera(Field.point(s))
 elseif action=='merge_field' then ok,msg=I.merge(s,a,true)
 elseif action=='merge' then ok,msg=I.merge(s,a)
 elseif action=='core' or action=='mutate' or action=='forge' then ok,msg=R.build(s,action,a,b)
 elseif action=='expedition' then ok,msg=start_challenge(s,'expedition')
 elseif action=='use_item' then ok,msg=I.use_item(s,a)
 elseif action=='drop_item' then ok,msg=I.drop_item(s,a,b)
 elseif action=='move_item' then ok,msg=I.move_item(s,a,b)
 elseif action=='choose' then ok,msg=R.choose(s,a,b)
 elseif action=='choose_upgrade' then ok,msg=R.choose_upgrade(s,a,b)
 elseif action=='choose_evolution' then ok,msg=R.choose_evolution(s,a,b)
 elseif action=='choose_hex' then ok,msg=R.choose_hex(s,a,b)
 elseif action=='choose_chest' then ok,msg=R.choose_chest(s,a,b)
 elseif action=='reroll' then ok,msg=R.reroll(s,a)
 elseif action=='claim' then local n;ok,msg,n=R.claim(s);if ok then Progress.reward(s,n*plan.profile.task,'task') end
 elseif action=='research' then if product or C.tech[a] then
  local id=R.tech_aliases[a] or a
  if id=='KA03' then
   local lv=(s.tech[id] or 0)+1;local d=C.tech[id];local affordable=true
   for key,amount in pairs(E.cost(s,d.raw,lv)) do if s[key]+amount<0 then affordable=false end end
   if lv>d.cap then msg='农民工人已达购买上限'
   elseif not affordable then msg='招募资源不足'
   else
    local worker=hauling.add_worker(p)
    if not worker then msg='农民创建失败，未扣款'
    else ok,msg=R.research(s,a);if ok then worker.worker:add_restriction('无敌');s.workers_list[#s.workers_list+1]=worker
     else if worker.timer then worker.timer:remove() end;worker.worker:remove() end
    end
   end
  else ok,msg=R.research(s,a) end
 end
 elseif action=='buy_skill' then ok,msg=R.buy_skill(s);if ok then game.instance:event_notify('小偷-打开技能选择',p) end
 elseif action=='challenge' then ok,msg=start_challenge(s)
 elseif action=='evolve' then ok,msg=start_challenge(s,'evolution')
 elseif action=='hex' then ok,msg=start_challenge(s,'hex')
 elseif action=='swallow' then I.sync(s);ok,msg=start_challenge(s,'swallow')
 elseif action=='kill_refresh_auto' then ok,msg=R.refresh_kill(s,s.kill_refreshes>0)
 elseif action=='kill_refresh' then ok,msg=R.refresh_kill(s,a)
 elseif action=='kill_buy' then ok,msg=R.buy_kill(s,a,b)
 elseif action=='artifact' then ok,msg=I.buy(s,a)
 elseif action=='blind_box' then
  if s.blind_bought>=F.shops.blind_limit then msg='本局神器盲盒限购'..F.shops.blind_limit..'次'
  else local pool={};for _,id in ipairs(C.artifact_order) do if not (s.artifact_stock and s.artifact_stock[id]) and not s.blind_drawn[id] and not s.artifacts[id] then pool[#pool+1]=id end end
   if #pool==0 then msg='没有可抽取的未上架神器' else local id=pool[T.random(s,#pool)];local cost=R.blind_price(s);ok,msg=I.buy(s,id,false,cost);if ok then s.blind_bought=s.blind_bought+1;s.blind_drawn[id]=true end end
  end
 elseif action=='sell' then local it=R.item(s,a);if it and I.owns(s,it) and not it.artifact then local physical=it.physical;ok,msg=R.sell(s,a);if ok then physical:remove() end end
 elseif action=='exchange' then ok,msg=R.exchange(s)
 elseif action=='auto' then s.auto=not s.auto;if not s.auto and s.challenge=='running' then fail_challenge(s,'已取消主线') end;ok,msg=true,s.auto and '自动主线已开启' or '自动主线已关闭'
 elseif action=='stand' then M.stand(s,not s.stand);ok,msg=true,s.stand and '站撸：最终伤害+15%，自身承伤+25%' or '站撸关闭'
 elseif action=='select_shop' then local shop=({tech=s.tech_shop,general=s.general_shop,main=s.main_shop,artifact=s.artifact_shop,kills=s.kill_shop_unit})[a];if shop then p:setCamera(shop:get_point());p:selectUnit(shop) end
 elseif action=='support' then
  local target=game.player[a] and game.player[a].thief
  if (M.session_elapsed or 0)>=F.support.seconds or #M.states<2 or not target or target==s or not R.active(target) or target.support_mode or not target.hero:is_alive() then msg='需在开局'..F.support.seconds..'秒内选择有效的存活主C'
  elseif s.support_target==target then msg='已在辅助该玩家'
  else if s.support_target then s.support_target.spawn_bonus=math.max(0,(s.support_target.spawn_bonus or 0)-F.support.spawn_bonus) end
   fail_challenge(s,'已转辅助');s.auto=false;s.support_mode=true;S.clear_cut(s);S.clear_evolution(s);if monsters.clear_state then monsters.clear_state(s) end;s.support_target=target;target.spawn_bonus=(target.spawn_bonus or 0)+F.support.spawn_bonus;cleanup(s.enemies);cleanup(s.summons);s.enemies={};s.summons={}
   for _,u in ipairs(s.buildings) do if u:is_alive() then u:add_restriction('无敌');u:add_restriction('缴械') end end
   ok,msg=true,'已成为玩家'..a..'的辅助羊：攻击偷钱'..F.support.steal..'，5%概率给予主C辅助奖励'
  end
 elseif action=='battle' or action=='home' then if s.hero:is_alive() then M.stand(s,false);local pos=action=='battle' and s.battle or s.home
  if action=='battle' and M.public_boss and s.treasure and s.treasure.enemy==M.public_boss then
   local center=M.public_boss:get_point();pos=game.point(center[1],center[2]-240)
  end
  s.hero:set_point_mover2(pos);p:setCamera(pos);p:selectUnit(s.hero) end
 elseif action=='resource' then ok,msg=M.resource(s,a) end
 if msg then tell(s,msg) end;M.refresh(s)
end
function M.resource_tick(s)
 if not spawning.valid(s) or M.phase=='mode' or M.phase=='talent' or not s.hero:is_alive() then return end
 for _,row in ipairs(F.resources) do
  if s.elapsed>=(s.resource_cooldowns and s.resource_cooldowns[row.id] or row.cooldown) then M.resource(s,row.id) end
 end
end
function M.resource(s,id)
 local row=C.resource_challenges[id]
 if not row or not spawning.valid(s) or M.phase=='mode' or M.phase=='talent' or not s.hero:is_alive() then return false,'无效挑战或玩家状态' end;s.resource_cooldowns=s.resource_cooldowns or {}
 if s.elapsed<(s.resource_cooldowns[id] or row.cooldown) then return false,'挑战冷却中，首次需等待'..row.cooldown..'秒' end;s.resource_cooldowns[id]=s.elapsed+row.cooldown
 s.resource_levels=s.resource_levels or {};s.resource_levels[id]=(s.resource_levels[id] or 0)+1;local lv=s.resource_levels[id]
 local extra=0;if row.support_extra then for _,other in ipairs(M.states) do if other.support_target==s then extra=extra+F.support.resource_bonus end end end
 for i=1,row.count+extra do local raw=C.plan.units['怪物'][row.unit];local pos=spawning.fixed(s)
  game.wait(1000,function()
  if not spawning.valid(s) then return end
  local u=M.create(s,raw,pos);u.thief_resource=true;u.thief_resource_expires=game.clock()+60000;s.resource_units[#s.resource_units+1]=u
  u:event_path('thief-v1-resource')('单位-死亡')(function() if u.thief_skip_rewards or u.thief_resource_paid or not spawning.valid(s) then return end;u.thief_resource_paid=true
   if row.cap_reward then s.spawn_bonus=(s.spawn_bonus or 0)+row.cap_reward else R.apply(s,raw['击杀奖励'],{lv=lv}) end
  end)
  game.wait(60000,function() if not u.removed and u:is_alive() then u.thief_skip_rewards=true;u:remove() end end)
  end)
 end;return true,'资源挑战怪已召唤'
end
local function setup_base(owner)
 if M.base then return end
 local b=F.base;M.base=assert(owner:create_unit(b.unit,game.point(b.x,b.y),b.facing));set_unit(M.base,b.name,b.hp,b.attack,b.armor);M.base:set('生命回复增量',b.regen);M.base:set('攻击距离',b.range)
 M.base:remove_ability('Avul');if M.base:has_restriction('无敌') then M.base:remove_restriction('无敌') end
 M.base:event_path('thief-v1-base-armor')('单位-即将受到伤害')(function(_,event,data)
  local r=R.armor_reduction(M.base:get('护甲'),event.source:get('护甲穿透'))
  data['护甲']=r;data['魔抗']=r;data['护甲穿透']=0;data['法术穿透']=0
 end)
 if jass.SetUnitInvulnerable then jass.SetUnitInvulnerable(M.base.handle,false) end
 M.base:event_path('thief-v1-base')('单位-死亡')(function() M.finish(false,'守护基地被摧毁') end)
end
function M.complete_startup()
 if M.phase~='talent' or M.startup_creating or M.startup_error then return false end
 local owner
 for _,s in ipairs(M.states) do
  if R.active(s) and not s.player.leaved then
   if not s.talent then return false end
   owner=owner or s.player
  end
 end
 if not owner then return false end
 M.startup_creating=true
 -- 开局状态在选难度之前建立；这里只绑定实体，不重建已选天赋/成长队列。
 local ok,ready=xpcall(function()
  for _,s in ipairs(M.states) do if R.active(s) and not s.player.leaved then
   if not setup_hero(s) then return false end
  end end
  setup_base(owner)
  for _,s in ipairs(M.states) do if R.active(s) and not s.player.leaved then
   s.base=M.base
   for _,other in ipairs(M.states) do if R.active(other) and jass.SetPlayerAlliance and jass.ALLIANCE_PASSIVE then jass.SetPlayerAlliance(s.player.handle,other.player.handle,jass.ALLIANCE_PASSIVE,true) end end
   Campaign.unlock(s)
   tell(s,M.mode=='idle' and '已进入挂机模式，不推进普通波次' or '难度'..M.difficulty..'，准备防守'..C.wave_count..'波')
  end end
  return true
 end,debug.traceback)
 M.startup_creating=nil
 if not ok then
  -- 原生创建可能已留下部分实体；停止自动重入，不能整段重试并重复创建商店。
  M.startup_error=tostring(ready)
  for _,s in ipairs(M.states) do if R.active(s) then tell(s,'开局初始化失败，请重新开始本局') end end
  error(ready,0)
 end
 if not ready then return false end
 M.phase=M.mode=='idle' and 'idle' or 'preparation'
 return true
end
function M.start()
 if not C.enabled or M.started then return end;M.started=true
 if game.state and game.state.ref_timer then game.state.ref_timer:remove() end
 for id=1,#F.regions do local p=game.player[id];if p and p:is_player() and not p.leaved then setup_state(p) end end
 if #M.states==0 then return end
 local shelf={table.unpack(C.artifact_order)};M.artifact_stock={};M.artifact_stock_order={}
 for i=1,math.min(F.shops.artifact_stock,#shelf) do local id=table.remove(shelf,T.random(M.states[1],#shelf));M.artifact_stock[id]=true;M.artifact_stock_order[#M.artifact_stock_order+1]=id end
 for _,s in ipairs(M.states) do s.artifact_stock=M.artifact_stock end
 game.instance:event_path('thief-archive-ready')('新存档-读取玩家存档完毕')(function()
  for _,s in ipairs(M.states) do
   if s.hero_ready and R.active(s) then Archive.load(s);M.refresh(s) end
  end
 end)
 M.timer=game.loop(1000,M.tick,false,'thief-main-tick/每秒局内结算')
 M.spawn_timer=game.loop(F.spawn.interval*1000,function()
  for _,s in ipairs(M.states) do spawn(s) end
 end,false,'thief-wave-spawn/批量刷怪')
 log.info('小偷局内版启动：先选难度，再选天赋，最后创建英雄',C.wave_count..'波／'..C.main_count..'主线／'..#C.challenge.evolution_units..'次进化','有效玩家',#M.states)
end
return M
