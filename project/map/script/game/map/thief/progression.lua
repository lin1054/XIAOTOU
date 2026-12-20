-- 只从同步云记录或单人存档恢复战斗属性。网络未就绪时只记录本局进度。
local C=require 'game.map.thief.config'
local plan=C.flow.coop.profile
local T=require 'game.map.thief.talents'
local P={shop={},nodes={},market={},milestones={10,30,60,120,240}}
local topics={
 {'力量','strength',10},{'敏捷','agility',10},{'智力','intelligence',10},
 {'攻击','attack',10},{'护甲','armor',3},{'生命','hp',200},
 {'偷钱','steal',1},{'攻速','speed',2},
}
for i,t in ipairs(topics) do
 for rank=1,3 do
  P.shop[#P.shop+1]={name=t[1]..'训练 '..rank,stat=t[2],amount=t[3]*rank,price=10*rank}
 end
 if i<=5 then
  for rank=1,9 do
   P.nodes[#P.nodes+1]={name=t[1]..'路线 '..rank,stat=t[2],amount=t[3]*rank,price=rank*5,root=rank==1}
  end
 end
end
P.market={{name='日限 · 磨刀石',days=1,price=8,amount=1},{name='周限 · 银锭',days=7,price=32,amount=5},
 {name='赛季 · 星钢',days=plan.season_days,price=90,amount=16}}
P.sets={'赤焰','寒星','苍风'}
P.parts={'刃','柄','镡'}
local fields={'rev','coins','seen','sign','points','milestone','steel','weapon','rolls','boss','floor','best','idle','trophies','starter'}
local limits={coins=100000000,points=100000000,steel=1000000,weapon=1000,milestone=#P.milestones,starter=1}
local function add(group,count,max)
 for i=1,count do fields[#fields+1]=group..i;limits[group..i]=max end
end
add('market',3,1000000);add('part',3,#P.sets);add('affix',3,30)
add('skill',#C.skill_order,5);add('shop',#P.shop,1);add('node',#P.nodes,1)
add('monster',C.wave_count,1);add('gear',#C.loot_order*C.flow.coop.chest.cap,1)
local function safe(key,value)
 local n=tonumber(value)
 if not n or n~=n or n<0 or n>math.min(limits[key] or 9999999999,9999999999) then return 0 end
 return math.floor(n)
end
function P.get(s,key)
 return s.profile and s.profile.data[key] or 0
end
local function adjust(s,k,n)
 local d=s.profile.data
 d[k]=math.min(limits[k] or 9999999999,math.max(0,(d[k] or 0)+n))
end
function P.collection(s,group)
 local n=0
 for i=1,(group=='monster' and C.wave_count or #C.loot_order*C.flow.coop.chest.cap) do
  n=n+P.get(s,group..i)
 end
 return n
end
function P.weapon_set(s)
 local set=P.get(s,'part1')
 if set>0 and set==P.get(s,'part2') and set==P.get(s,'part3') then return set end
end
local function apply(s)
 local p=s.profile
 local stats={}
 for _,kind in ipairs({'node','shop'}) do
  local rows=kind=='node' and P.nodes or P.shop
  for i,row in ipairs(rows) do
   stats[row.stat]=(stats[row.stat] or 0)+row.amount*P.get(s,kind..i)
  end
 end
 stats.attack=stats.attack+P.get(s,'steel')*5+P.get(s,'weapon')*20+P.get(s,'affix1')
 stats.speed=stats.speed+P.get(s,'affix2')
 stats.armor=stats.armor+P.get(s,'affix3')
 stats.attributes=(P.collection(s,'monster')//4+P.collection(s,'gear')//4)*10
 stats.final=P.weapon_set(s) and 10 or 0
 for k,n in pairs(stats) do s.stats[k]=s.stats[k]+n-(p.applied[k] or 0) end
 p.applied=stats
 s.awakened={}
 for i,id in ipairs(C.skill_order) do s.awakened[id]=P.get(s,'skill'..i)*10 end
end
local function unpack_data(text)
 if type(text)~='string' or #text>=500 or text:find('..',1,true) or text:sub(-1)=='.' or text:sub(1,3)~='v1.' or not text:match('^v1%.%d[%d%.]*$') then return end
 local d={};local i=0
 for v in text:sub(4):gmatch('%d+') do
  i=i+1;if not fields[i] then return end
  local key=fields[i];d[key]=safe(key,v)
  if d[key]~=tonumber(v) then return end
 end
 if i==#fields then return d end
end
local function writable(s)
 local p=s.profile
 if p.readonly then return false end
 if p.set then
  local raw=p.get('thief.coop.v1')
  local old=unpack_data(raw)
  if (old and old.rev>p.data.rev) or (raw and raw~='' and raw~='0' and not old) then
   p.readonly=true;s.archive.save_failed=true;return false
  end
 end
 return true
end
local function persist(s)
 local p=s.profile
 if p.mode=='session' or not writable(s) then return end
 adjust(s,'rev',1)
 if p.set then
  local values={'v1'}
  for i,k in ipairs(fields) do values[i+1]=tostring(p.data[k]) end
  local payload=table.concat(values,'.')
  if #payload>=500 then s.archive.save_failed=true;return end
  p.set('thief.coop.v1',payload)
 elseif p.local_store then
  for _,k in ipairs(fields) do p.local_store.values['coop.'..k]=p.data[k] end
  s.archive.save_failed=not p.save(p.local_store)
 end
end
local function advance_clock(s)
 local p=s.profile
 if not p.epoch then return end
 local now=p.epoch+math.max(0,s.elapsed-p.started)
 p.data.seen=math.max(p.data.seen,now)
 p.day=now>=p.data.seen and (now+28800)//86400 or nil
end
function P.visit(s,now)
 local p=s.profile;local d=p.data
 if type(now)~='number' or now~=now or now<=0 or now>9999999999 then return end
 now=math.floor(now)
 p.day=math.floor((now+28800)/86400)
 if now<d.seen then p.day=nil;return end
 if d.seen>0 and now>d.seen then
  local hours=math.min(plan.offline_hours,(now-d.seen)//3600)
  p.offline=hours*plan.coins_per_hour
  adjust(s,'coins',p.offline)
 end
 d.seen=now;p.epoch=now;p.started=s.elapsed
 persist(s)
end
function P.load(s,get,set,store,save)
 local old=s.profile
 local mode=get and 'cloud' or store and 'local' or 'session'
 local epoch=get and game.myserver and game.myserver.thief_server_epoch
 if old and old.mode==mode then
  if get then
   local synced=unpack_data(get('thief.coop.v1'))
   if synced and synced.rev>old.data.rev then
    old.data=synced;old.readonly=false;s.archive.save_failed=false;apply(s)
   end
   if not old.epoch and type(epoch)=='number' and not old.readonly then P.visit(s,epoch) end
  end
  return
 end
 if old and old.mode=='cloud' then return end
 local data={};local raw=get and get('thief.coop.v1')
 local synced=unpack_data(raw)
 local invalid=raw and raw~='' and raw~='0' and not synced
 for _,k in ipairs(fields) do
  data[k]=safe(k,synced and synced[k] or store and store.values['coop.'..k])
 end
 s.profile={mode=mode,get=get,set=set,local_store=store,save=save,data=data,applied=old and old.applied or {},readonly=invalid}
 if invalid then s.archive.save_failed=true end
 if old and old.mode=='session' then
  for _,k in ipairs({'points','coins','trophies','boss','steel','weapon'}) do adjust(s,k,old.data[k]) end
  for i=1,#P.parts do
   local key='part'..i
   if old.data[key]>0 then
    if data[key]==0 then data[key]=old.data[key];data['affix'..i]=old.data['affix'..i]
    else adjust(s,'steel',1) end
   end
  end
  for _,k in ipairs(fields) do
   if k:match('^monster%d') or k:match('^gear%d') or k=='floor' or k=='best' then data[k]=math.max(data[k],old.data[k]) end
  end
 end
 apply(s)
 -- 联机时间必须由平台同步，禁止取各客户端本机日期参与 simulation。
 local now=store and os.time and os.time() or epoch
 if type(now)=='number' then P.visit(s,now) elseif old and old.mode=='session' then persist(s) end
end
function P.flush(s)
 local p=s.profile
 if not p then return end
 advance_clock(s)
 persist(s)
end
function P.discover(s,group,i)
 if not s.profile or s.sandbox or not i then return end
 local key=group..i
 if s.profile.data[key]==0 then
  s.profile.data[key]=1;adjust(s,'points',1);apply(s)
  s.profile.dirty=true
 end
end
function P.reward(s,coins,kind,n)
 if not s.profile or s.sandbox then return end
 local d=s.profile.data
 adjust(s,'coins',math.floor(coins))
 adjust(s,'points',kind=='win' and 10 or 1)
 if kind=='win' then
  d.best=math.max(d.best,s.stars)
  adjust(s,'trophies',s.trophies or 0)
 elseif kind=='boss' then adjust(s,'boss',1)
 elseif kind=='tower' then d.floor=math.max(d.floor,n) end
 if kind=='boss' or kind=='tower' and n%3==0 then
  local part=T.random(s,3)
  if d['part'..part]==0 then
   d['part'..part]=T.random(s,#P.sets);d['affix'..part]=T.random(s,30)
  else adjust(s,'steel',1) end
  adjust(s,'weapon',1)
  apply(s)
 end
 P.flush(s)
end
function P.price(s,kind,i)
 if kind=='node' or kind=='shop' or kind=='market' then
  local row=(kind=='node' and P.nodes or kind=='shop' and P.shop or P.market)[i]
  return row and row.price
 elseif kind=='skill' and C.skill_order[i] then return 20*(1+P.get(s,'skill'..i))
 elseif kind=='reroll' and P.parts[i] then return 10 end
end
function P.period(s,i)
 local day=s.profile.day
 if not day then return end
 return (day+(i==2 and 3 or 0))//P.market[i].days+1
end
function P.action(s,kind,i)
 local p=s.profile
 if not p or p.mode=='session' or s.sandbox or not writable(s) then return false,'当前没有可写的养成存档' end
 advance_clock(s)
 local d=p.data
 local price=P.price(s,kind,i)
 if price and d.coins<price then return false,'养成币不足' end
 if kind=='sign' then
  if not p.day or d.sign>=p.day then return false,'今日已领或尚无平台时间' end
  d.sign=p.day;adjust(s,'coins',plan.sign+(d.starter==0 and plan.newcomer or 0));d.starter=1
 elseif kind=='milestone' then
  local need=P.milestones[d.milestone+1]
  if not need or d.points<need then return false,'暂时没有可领取的里程碑' end
  d.milestone=d.milestone+1;adjust(s,'coins',need)
 elseif kind=='reset' then
  for j,node in ipairs(P.nodes) do
   if d['node'..j]>0 then adjust(s,'coins',node.price);d['node'..j]=0 end
  end
 elseif not price then return false,'无效养成项目'
 elseif kind=='node' or kind=='shop' then
  if d[kind..i]~=0 then return false,'已经拥有' end
  if kind=='node' and not P.nodes[i].root and d['node'..(i-1)]==0 then return false,'需先点亮本路线的上一节点' end
  d[kind..i]=1
 elseif kind=='market' then
  local period=P.period(s,i)
  if not period or d['market'..i]>=period then return false,'本期已购或尚无平台时间' end
  d['market'..i]=period;adjust(s,'steel',P.market[i].amount)
 elseif kind=='skill' then
  if d['skill'..i]>=5 then return false,'技能已完全觉醒' end
  adjust(s,'skill'..i,1)
 elseif kind=='reroll' then
  if d['part'..i]==0 then return false,'通关后击败公共首领或每爬三层取得部件' end
  d['part'..i]=T.random(s,#P.sets);d['affix'..i]=T.random(s,30);adjust(s,'rolls',1)
 end
 adjust(s,'coins',-(price or 0));apply(s);P.flush(s)
 return true,'养成已更新 · 余额 '..d.coins
end
return P
