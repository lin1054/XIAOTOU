-- Differential oracles are isolated, permanent test fixtures. They are never
-- loaded by the actual map runtime and do not depend on removable backups.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local fixtures='.vscode/tests/fixtures/'
local old=assert(loadfile(fixtures..'formula-before-performance.lua'))()
local F=require 'game.map.thief.formula'
local checks=0
local function same(value,vars,level)
 local ok1,n1=pcall(old.eval,value,vars,level)
 local ok2,n2=pcall(F.eval,value,vars,level)
 assert(ok1==ok2,'Formula validity changed: '..tostring(value))
 if ok1 then assert(n1==n2,'Formula result changed: '..tostring(value)..' / '..tostring(n1)..' / '..tostring(n2))end
 checks=checks+1
end
local examples={
 '〔9-魔法飞弹施法间隔〕↓1','「攻击力」*30+lv*2','-2^2','2^-2','--2','+(-3)+1',
 '15//4','-15//4','-15%4','10w+lv*2','(Int) 2.8+(Int2)1.2','missing+2',
 '10\\20\\30','1\\not_valid)\\4','〔3+lv*2〕↑20↓4','',false,true,1.5,
 '1+','1/0','0/0','2^3^2','(1+2','1 2','1;os.execute(1)','function()',
}
for _,vars in ipairs({{}, {lv=2,['攻击力']=100,['魔法飞弹施法间隔']=6},
 {lv=10,['攻击力']=1234,['魔法飞弹施法间隔']=20}, {lv=false,['攻击力']='bad'}})do
 for _,value in ipairs(examples)do for _,level in ipairs({0,1,2,3,20,1.5,-1})do same(value,vars,level)end end
end
same(nil);same(math.huge);same('x',{x=math.huge});same('x',{x=0/0})
-- Replay every numeric trigger expression in the live enemy/hero/learning tables.
local C=require 'game.map.thief.config'
local expressions={}
local function scan(value,in_trigger)
 if type(value)~='table'then return end
 for key,child in pairs(value)do
  if type(child)=='table'then scan(child,in_trigger or key=='TriggerSystemData')
  elseif in_trigger and (type(child)=='string' or type(child)=='number')then expressions[child]=true end
 end
end
scan(C.plan.types['技能类型']);scan(C.plan.learning['学习技能'])
local variables={lv=3,lv2=2,pz=2,['攻击力']=1234,['最大攻击力']=1234,['最大生命值']=54321,
 ['护甲']=90,['力量']=20,['敏捷']=30,['智力']=40,['波数']=12}
for value in pairs(expressions)do for level=1,4 do same(value,variables,level)end end
-- Inputs are mutable: same compiled syntax must never freeze a level, stat or
-- a metamethod-provided value, including reentrant evaluation.
for i=1,100 do variables['攻击力']=i;variables.lv=i%7;same('攻击力*lv+10\\攻击力//2+lv',variables,i%5)end
local nested=setmetatable({},{__index=function(_,key)if key=='nested'then return F.eval('v*2',{v=7})end end})
assert(F.eval('nested+1',nested)==15)
assert(F.eval('1\\1/0',{},1)==1 and not pcall(F.eval,'1\\1/0',{},2),'Unselected invalid branch is lazy; selected invalid branch still fails')
for i=1,1200 do assert(F.eval('dynamic_cache_'..i..'+1',{['dynamic_cache_'..i]=i})==i+1)end
assert(F.cache_stats().entries<=F.cache_stats().capacity,'Ad-hoc expressions must not grow an unbounded cache')
assert(F.eval('攻击力*2',{['攻击力']=9})==18,'Evicted syntax recompiles correctly')

local hot={'〔攻击力*(10+lv*.3)+最大生命值*.02〕↓1','20\\30\\40','护甲*2+波数//2','〔9-魔法飞弹施法间隔〕↓1'}
local vars={['攻击力']=100,['最大生命值']=1000,['护甲']=50,['波数']=12,['魔法飞弹施法间隔']=2,lv=3}
for _,text in ipairs(hot)do for level=1,3 do F.eval(text,vars,level)end end
local before=F.cache_stats().compiled
local function bench(eval)
 collectgarbage('collect');collectgarbage('stop')
 local start_memory=collectgarbage('count');local start=os.clock();local sum=0
 for i=1,16000 do vars['攻击力']=i%999;vars.lv=i%10;sum=sum+eval(hot[i%#hot+1],vars,i%3+1)end
 local elapsed=os.clock()-start;local allocated=collectgarbage('count')-start_memory
 collectgarbage('restart');collectgarbage('collect')
 return {seconds=elapsed,kib=allocated,sum=sum}
end
local original,optimized=bench(old.eval),bench(F.eval)
assert(original.sum==optimized.sum,'Changing stats must preserve the dense-combat result checksum')
assert(F.cache_stats().compiled==before,'Warm combat formulas must not parse/tokenize again')
assert(optimized.kib<original.kib/4,'Warm syntax must remove parser allocations')
print(('PASS: %d formula differential cases, dynamic vars/levels, lazy errors, reentrancy and bounded cache'):format(checks))
print(('BENCH formula 16000 evals: before %.4fs / %.1f KiB, after %.4fs / %.1f KiB (GC stopped, fixed workload; not FPS)'):format(original.seconds,original.kib,optimized.seconds,optimized.kib))

-- Use real passive bindings with exact boundary targets, then replay the same
-- combat state through the old and new modules. Count queries and native-facing
-- position reads separately from timings, which vary with the host machine.
local H=dofile('.vscode/tests/inmatch-fixture.lua')
H.create_hero(H.p)
local B=require 'game.map.thief.monsters'
local OldB=assert(loadfile(fixtures..'aura-before-performance.lua'))()
local queries,positions=0,0
local selector=game.selector();local in_range=selector.in_range
selector.in_range=function(self,...)queries=queries+1;return in_range(self,...)end
local created={}
local function unit(owner,name,p)
 local u=H.unit(owner,name,p);created[#created+1]=u
 local get_point=u.get_point;u.get_point=function(self,...)positions=positions+1;return get_point(self,...)end
 u:set('单位生命',10000);u:set('生命',5000);u:set('单位攻击',100);u:set('移动速度',220);u:set('攻击距离',150)
 return u
end
local p2=H.add_player(2)
local states={{id=1,player=H.p,status='playing',wave=4,seed=1,enemies={}},
 {id=2,player=p2,status='playing',wave=4,seed=1,enemies={}}}
game.thief={states=states,base=H.unit(H.p,'base',H.point(20000,20000))}
local names={'怪物-憎恶-光环','怪物-不死族巫师-光环','怪物-冰霜巨龙-光环','怪物-地穴领主-光环',
 '怪物-恐惧魔王-光环','怪物-死亡骑士-光环','怪物-巫妖-光环','精英怪-集结提升'}
local keys={'额外护甲','护甲%','攻击力%','移动速度','攻击速度','暴击几率','暴击伤害','攻击距离','生命'}
local function run(module,combined)
 local recipients={}
 for i=1,240 do
  local x=i<=7 and ({0,2499,2500,2500.001,2999,3000,3000.001})[i]or i*17
  local u=unit(H.enemy,'target',H.point(x,0));u.thief_owner=i%2+1;recipients[i]=u
 end
 if combined then
  local u=unit(H.enemy,'source',H.point(0,0));u.thief_owner=1
  module.bind(u,states[1],{['技能']=table.concat(names,'\\')})
 else
  for _,name in ipairs(names)do local u=unit(H.enemy,'source',H.point(0,0));u.thief_owner=1;module.bind(u,states[1],{['技能']=name})end
 end
 positions=0;queries=0;H.advance(500,500)
 local result={queries=queries,positions=positions,values={}}
 for i,u in ipairs(recipients)do
  local values={};result.values[i]=values
  for j,key in ipairs(keys)do values[j]=u:get(key)end
  local event={source=u,target=H.p.hero,is_common_attack=function()return true end}
  local damage={['伤害']=100};u:emit('单位-造成伤害',event,damage);values[#keys+1]=damage['伤害']
 end
 for _,state in ipairs(states)do module.clear_state(state)end
 for _,u in ipairs(created)do u:remove()end;created={}
 return result
end
local function aura_check(combined)
 local old_state,new_state=run(OldB,combined),run(B,combined)
 for i,values in ipairs(old_state.values)do for j,n in ipairs(values)do
  assert(math.abs(n-new_state.values[i][j])<1e-6,'Aura values changed at inclusive boundary / stacking / regen')
 end end
 assert(new_state.positions<old_state.positions,'Aura source and recipient positions must be shared')
 if combined then assert(old_state.queries==#names and new_state.queries==1)
 else assert(old_state.queries==#names and new_state.queries==#names)end
 print(('BENCH aura %s / 240 targets: queries %d -> %d, position reads %d -> %d; all stats/damage/regen equal'):format(combined and 'one source, eight auras' or 'eight sources, one aura each',old_state.queries,new_state.queries,old_state.positions,new_state.positions))
 return old_state,new_state
end
local before_single,after_single=aura_check(false)
local before_combined,after_combined=aura_check(true)
print('PASS: shared aura sampling keeps individual boundaries, stacking, cooperative owners, damage and healing')
local report=assert(io.open('.vscode/logs/performance-combat.json','wb'))
report:write(([[{"formulaDifferentialCases":%d,"formulaEvaluations":16000,"cacheCapacity":%d,"formulaBeforeSeconds":%.6f,"formulaAfterSeconds":%.6f,"formulaBeforeKiB":%.3f,"formulaAfterKiB":%.3f,"singleAuraSources":8,"targets":240,"singleAuraQueriesBefore":%d,"singleAuraQueriesAfter":%d,"singleAuraPositionReadsBefore":%d,"singleAuraPositionReadsAfter":%d,"combinedAuraQueriesBefore":%d,"combinedAuraQueriesAfter":%d,"combinedAuraPositionReadsBefore":%d,"combinedAuraPositionReadsAfter":%d,"gameplayEquality":"passed","measurement":"deterministic Lua fixture; not in-game FPS"}
]]):format(checks,F.cache_stats().capacity,original.seconds,optimized.seconds,original.kib,optimized.kib,
 before_single.queries,after_single.queries,before_single.positions,after_single.positions,
 before_combined.queries,after_combined.queries,before_combined.positions,after_combined.positions))
report:close()
