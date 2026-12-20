package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local reference=require 'game.map.thief.monster_reference'
local baseline=require('xlsx').init({})
local C=require 'game.map.thief.config'
local count=0
for id,row in pairs(reference.units) do
 local raw=assert(C.plan.units['怪物'][id],'Missing referenced enemy '..id)
 local original=assert(baseline['怪物'][id])
 assert(raw.thief_reference_id==id)
 for _,key in ipairs({'最大生命值','最大生命值1','攻击力','攻击力1','护甲','黄金奖励','杀敌奖励','攻击范围','攻击间隔'}) do
  assert(raw[key]==original[key],'Presentation/skill import changed match balance: '..id..' / '..key)
 end
 for _,key in ipairs({'模型','模型大小','技能','投射物','投射物速率','武器类型'}) do
  if row[key]~=nil then assert(raw[key]==row[key],'Enemy reference field missing: '..id..' / '..key) end
 end
 count=count+1
end
assert(count==89 and reference.skills['召唤蜘蛛'] and reference.skills['怪物-冰霜巨龙-霜冻'])
local skills=0
for name,row in pairs(reference.skills) do
 assert(row['名字']==name and row.reference_id)
 assert(C.plan.types['技能类型'][row.reference_id]==row,'Enemy formulas must use the imported authoritative record')
 skills=skills+1
end
assert(skills==55 and C.wave_count==20 and C.main_count==60)
print('PASS: 89 enemy presentation/ability records and 55 skill definitions are self-contained; current stats, rewards and 20-wave/60-challenge flow retained')

-- Exercise the production creation path, not just the imported data/model adapter.
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief'
local B=require 'game.map.thief.monsters'
H.begin(M,9)
local s=H.p.thief
s.opening_talent.options={'thief','bag'}
M.action(H.p,'choose_talent',s.opening_talent.token,1)
for _,id in ipairs(C.sorted(reference.units)) do
 local raw=C.plan.units['怪物'][id]
 local u=M.create(s,raw,H.point(10000,10000))
 assert(u.thief_model_resolved and u.thief_model_profile==id,'Production creation lost model profile: '..id)
 assert(u.size>0 and u.XLS_data.art==(raw['图标']or ''))
 for _,name in ipairs({'召唤蜘蛛','熔岩术','无尽空洞','能量法术','致命穿刺','冥火','猛撞','齿轮运转','气功','流星雨','自爆蜘蛛'}) do
  if tostring(raw['技能']or ''):find(name,1,true) then
   assert(u.thief_monster_skills and u.thief_monster_skills.names[name],'Production creation lost active skill: '..id..' / '..name)
  end
 end
 B.clear(u);u:remove()
end
local inherited=M.create(s,{['名字']='继承验证',['最大生命值']=100,['攻击力']=10,['护甲']=5,thief_inherited=true},H.point(10000,10000))
assert(inherited:get('生命上限')==100 and inherited:get('攻击')==10 and inherited:get('护甲')==5,'Parent stats must not receive difficulty a second time')
B.clear(inherited);inherited:remove()
local night=M.create(s,{['名字']='夜怪继承验证',['最大生命值']=100,['攻击力']=10,['护甲']=5,['技能']='夜晚小僵尸',thief_inherited=true},H.point(10000,10000))
assert(night:get('生命上限')==1600 and night:get('攻击')==20,'Creation must retain passive attributes after inheriting parent stats')
B.clear(night);night:remove()
M.finish(false,'test cleanup')
print('PASS: production engine creates all 89 model profiles, binds reference skills, and preserves exact inherited stats/passive additions at difficulty 9')
