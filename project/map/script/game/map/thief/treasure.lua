local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local Progress=require 'game.map.thief.progression'
local plan=C.flow.coop
local post=plan.post
local T={}
T.options={
 {id='public',name='公共首领',tip='所有选择此路线的玩家合力击杀同一名首领。每次击败可得 '..post.public_reward..' 养成币和一次武器掉落。'},
 {id='tower',name='无尽爬塔',tip='独立挑战，击杀后自动进入下一层。每层 '..post.floor_reward..' 养成币，每三层掉落武器部件。'},
}
local function active(s)
 return s.treasure and R.active(s) and not s.player.leaved
end
local function notice(s,text)
 s.notice=text;s.notice_time=s.elapsed
end
function T.status(s,option)
 local t=s.treasure
 if t.route and t.route~=option.id then return '本局已选择另一条路线' end
 if not t.route then return '本局二选一，点击确认' end
 return (option.id=='public' and ('已击败 '..t.public..' 次') or ('已通过 '..t.floor..' 层'))..
  (t.enemy and ' · 战斗中' or t.next_at and ' · 正在登层' or ' · 点击继续')
end
local function retire(u)
 if u and not u.removed then u.thief_skip_rewards=true;u:remove() end
end
function T.open(M)
 if M.phase=='treasure' or M.ended then return end
 M.phase='treasure';M.treasure_left=C.flow.match.treasure_seconds
 if M.spawn_timer then M.spawn_timer:remove() end
 local healthy=M.base:get('生命')>=M.base:get('生命上限')*plan.stars.base_fraction
 M.base:add_restriction('无敌');M.base:add_restriction('隐藏')
 for _,s in ipairs(M.states) do
  if R.active(s) and not s.player.leaved then
   M.stand(s,false)
   s.cleared=true;s.auto=false;s.boss=nil;s.challenge_id=s.challenge_id+1;s.challenge='complete';s.special=nil
   for _,list in ipairs({s.enemies,s.resource_units,s.challenge_units,s.buildings}) do
    for _,u in ipairs(list or {}) do retire(u) end
   end
   s.enemies={};s.resource_units={};s.challenge_units={};s.gear_chest=nil
   if s.income_timer then s.income_timer:remove() end
   for _,w in ipairs(s.workers_list) do if w.timer then w.timer:remove() end;w.worker:issue_order('stop') end
   if s.support_mode then
    s.support_mode=false;s.support_target=nil
    if s.applied_support_model then
     s.hero:remove_restriction('无敌');s.applied_support_model=nil;s.applied_form=nil
     require('jass.japi').SetUnitModel(s.hero.handle,[[units\undead\Acolyte\Acolyte.mdl]])
     s.hero.show_name='小偷';s.hero.XLS_data.name='小偷'
    end
   end
   local box=s.player:create_unit('小偷初版怪物',s.battle,270)
   box.show_name='存档宝藏箱';box.XLS_data={name=box.show_name,art=''}
   box:add_restriction('无敌');box:add_restriction('定身');box:add_restriction('缴械');box:remove_ability('Amov')
   require('jass.japi').SetUnitModel(box.handle,'491.mdx')
   s.treasure={chest=box,public=0,floor=0}
   box:event_path('thief-archive-chest')('单位-被选择')(function(_,_,p)
    if p==s.player and p==game.player.self and M.phase=='treasure' then
     game.instance:event_notify('小偷-打开存档宝藏',p)
    end
   end)
   s.stars=1+(healthy and 1 or 0)+(s.deaths<=plan.stars.max_deaths and 1 or 0)
   s.win_coins=s.sandbox and 0 or plan.profile.win*s.stars*s.difficulty+(s.trophies or 0)*5
   if not s.sandbox then require('game.map.thief.archive').record(s,'wins');Progress.reward(s,s.win_coins,'win') end
   notice(s,'防守通关 · '..s.stars..' 星 · 养成币 +'..s.win_coins..'。加赛可选公共首领或无尽爬塔。')
   if s.player.sendMsg then s.player:sendMsg(s.notice,8) end
   M.refresh(s)
  end
 end
end
local function detach(s)
 local t=s.treasure
 if t.enemy and t.enemy~=game.thief.public_boss then retire(t.enemy) end
 t.enemy=nil;t.deadline=nil;t.next_at=nil
end
function T.close(s)
 if not s.treasure then return end
 detach(s);retire(s.treasure.chest);s.treasure=nil
end
local function teleport(M,s,pos)
 M.stand(s,false)
 s.hero:set_point_mover2(game.point(pos[1],pos[2]-240))
 s.player:setCamera(pos);s.player:selectUnit(s.hero)
end
local function tower(M,s,t)
 local n=t.floor+1;local p=s.battle
 local u=M.create(s,C.plan.units['怪物'][post.tower],game.point(p[1]+128,p[2]),math.min(1e12,post.growth^(n-1)),'无尽塔 · 第'..n..'层')
 u.thief_skip_rewards=true
 t.enemy=u;t.deadline=M.treasure_left-post.seconds;t.next_at=nil
 u:event_path('thief-tower')('单位-死亡')(function()
  if M.phase~='treasure' or not active(s) or s.treasure~=t or t.enemy~=u then return end
  t.enemy=nil;t.deadline=nil;t.floor=n;t.next_at=M.treasure_left-1
  Progress.reward(s,post.floor_reward,'tower',n)
  notice(s,'无尽塔通过第 '..n..' 层 · 即将进入下一层')
  game.wait(0,function() retire(u) end)
 end)
end
function T.target(M,boss)
 local nearest,range
 for _,s in ipairs(M.states) do
  if active(s) and s.treasure.enemy==boss and s.hero:is_alive() then
   local distance=s.hero:get_point():distance(boss:get_point())
   if not range or distance<range then nearest,range=s.hero,distance end
  end
 end
 return nearest
end
local function public(M,s,t)
 local pos=M.base:get_point()
 if not M.public_boss then
  local u=M.create(s,C.plan.units['怪物'][post.boss],pos,1,'公共首领')
  u.thief_skip_rewards=true;u.thief_owner=nil;u.thief_public=true
  M.public_boss=u;M.public_deadline=M.treasure_left-post.seconds
  u:event_path('thief-public-boss')('单位-死亡')(function()
   if M.phase~='treasure' or M.public_boss~=u then return end
   M.public_boss=nil;M.public_deadline=nil
   for _,member in ipairs(M.states) do
    if active(member) and member.treasure.enemy==u then
     local result=member.treasure;result.enemy=nil;result.public=result.public+1
     Progress.reward(member,post.public_reward,'boss')
     notice(member,'公共首领已击败 · 点击存档宝藏可再次挑战')
    end
   end
   game.wait(0,function() retire(u) end)
  end)
 end
 t.enemy=M.public_boss
 teleport(M,s,M.public_boss:get_point())
end
function T.start(M,s,id)
 if M.phase~='treasure' or M.treasure_left<=0 or not active(s) or (id~='public' and id~='tower') then return false,'无效加赛' end
 local t=s.treasure
 if t.route and id~=t.route then return false,'加赛路线本局不能更换' end
 if not s.hero:is_alive() or t.enemy or t.next_at then return false,'请在存活且挑战结束时发起' end
 t.route=id
 if id=='tower' then teleport(M,s,s.battle);tower(M,s,t) else public(M,s,t) end
 return true,id=='public' and '已加入公共首领战' or '无尽爬塔已开启'
end
function T.tick(M)
 M.treasure_left=math.max(0,M.treasure_left-1)
 M.elapsed=M.elapsed+1
 local playing,joined=false,false
 for _,s in ipairs(M.states) do
  local t=s.treasure
  if active(s) then
   playing=true;s.elapsed=M.elapsed
   R.expire_buffs(s);M.refresh(s);M.recover(s)
   if t.route=='tower' and (t.enemy or t.next_at) then
    if not s.hero:is_alive() or t.deadline and M.treasure_left<=t.deadline then
     detach(s);notice(s,'爬塔中断，可从当前层重试')
    elseif t.next_at and M.treasure_left<=t.next_at and M.treasure_left>0 then tower(M,s,t) end
   elseif t.enemy and t.enemy==M.public_boss then
    joined=true
    if M.treasure_left<=M.public_deadline then t.enemy=nil;notice(s,'公共首领超时，可重新挑战') end
   end
  elseif t then T.close(s) end
 end
 if M.public_boss and (not joined or M.treasure_left<=M.public_deadline or M.treasure_left==0) then
  local u=M.public_boss;M.public_boss=nil;M.public_deadline=nil;retire(u)
 end
 if not playing or M.treasure_left==0 then M.finish(true,'防守已通关，加赛结束。') end
end
return T
