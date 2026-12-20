package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');H.begin(M)
local s=M.states[1]
s.opening_talent.options={'thief','bag'}
M.action(s.player,'choose_talent',s.opening_talent.token,1)
local I=M.interaction;local original=I.refresh;local calls=0
I.refresh=function(state) calls=calls+1;return original(state) end
local raw={['名字']='性能回归怪',['最大生命值']=10,['攻击力']=0,['黄金奖励']=3}
local victims={}
for i=1,20 do victims[i]=M.create(s,raw,game.point(4000,352)) end
s.stats.intelligence_kill=2
local kills,intelligence,gold=s.actual_kills,s.stats.intelligence,s.gold
for _,u in ipairs(victims) do u:kill() end
assert(s.actual_kills==kills+20 and s.stats.intelligence==intelligence+40,'Kill rewards remain immediate')
assert(s.gold>=gold+60 and s.hero:get('单位智力')==100 and s.hero:get('智力')==100+s.stats.intelligence,'Resources and native attributes remain current')
assert(calls==0 and s.product_refresh_timer,'Burst kills must not rebuild shop descriptions inline')
H.advance(50,1)
assert(calls==1 and not s.product_refresh_timer,'Twenty kills share one product refresh')
M.refresh(s,true);local pending=s.product_refresh_timer
M.refresh(s);assert(pending.removed and not s.product_refresh_timer and calls==2,'Explicit refresh cancels redundant queued work')
H.advance(50,1);assert(calls==2)
M.refresh(s,true);M.finish(true,'test');H.advance(50,1)
assert(calls==2 and not s.product_refresh_timer,'Settlement suppresses queued refresh')
print('PASS: 20 real kill callbacks share one shop refresh; rewards/attributes remain immediate; explicit refresh and settlement cancel redundant work')
