package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local factory=assert(loadfile('map/script/xlsx.lua'))()
local X=factory.init({})
assert(loadfile('map/script/game/map/thief/flow.lua'))()(X)
local counts={['学习技能']=113,['技能类型']=208,['单位类型']=122,['怪物']=94,['主线挑战']=120,['难度数据']=12,
 ['物品类型']=67,['海克斯']=35,['强化选择']=19,['超稀有属性']=19,['伐木宝箱']=23,['属性系统']=94}
local seed=assert(loadfile('tools/data/xlsx-base.lua'))()
local function equal(a,b,path)
 path=path or ''
 assert(type(a)==type(b),'Type mismatch: '..path)
 if type(a)~='table'then assert(a==b,'Value mismatch: '..path);return end
 for k,v in pairs(a)do assert(b[k]~=nil,'Missing key: '..path..'/'..tostring(k));equal(v,b[k],path..'/'..tostring(k))end
 for k in pairs(b)do assert(a[k]~=nil,'Unexpected key: '..path..'/'..tostring(k))end
end
local total=0
for name,n in pairs(counts)do
 local count=0;assert(type(X[name])=='table' and X[name].data==nil)
 for _,row in pairs(X[name])do assert(type(row)=='table');count=count+1 end
 assert(count==n,'Unexpected record count in '..name);total=total+count
 if arg[1] then
  local env={Excel={}};assert(loadfile(arg[1]..'/excelWB_'..name..'.lua','t',env))()
  local original={};for k,v in pairs(env.Excel[name])do if k~='data' and type(v)=='table'then original[k]=v end end
  if name=='怪物' then
   local waves=assert(loadfile('tools/data/wave-monsters.lua'))()
   for id,row in pairs(waves) do
    local combined={};for k,v in pairs(original[row.template]) do combined[k]=v end
    for k,v in pairs(row) do if k~='template' then combined[k]=v end end
    combined['最大生命值1'],combined['攻击力1']=nil,nil
    if id~=row.template then combined.thief_reference_id=row.template end
    original[id]=combined
   end
  elseif name=='单位类型' then
   local h=X['游戏流程'].hero
   for field,key in pairs({['攻击力']='attack',['最大生命值']='hp',['最大魔法值']='mana',['魔法值']='initial_mana',
    ['回血']='regen',['回蓝']='mana_regen',['移动速度']='move',['攻击范围']='range',['攻击间隔']='interval',['攻击速度']='speed',
    ['力量']='attribute',['敏捷']='attribute',['智力']='attribute',['升级力量']='attribute_per_level',['升级敏捷']='attribute_per_level',['升级智力']='attribute_per_level'}) do
    original.H000[field]=h[key]
   end
  end
  equal(X[name],original,name)
 end
end
assert(total==926)
for name,rows in pairs(seed)do equal(X[name],rows,name)end
assert(#X['单位模板']==2 and X['单位模板'][1].name=='英雄模板' and X['单位模板Byname']['野狼'])
assert(#X['技能']==8 and X['技能Byname']['怀特的腿'] and X['技能Byname']['四方斩'])
assert(#X['模型']==1 and X['模型Byname']['野狼'] and #X['BUFF']==23)
for _,name in ipairs({'特效','特效Byname','音效数据','音效数据By名字','名单表','测试','科技类型','初始武器强化','宝箱奖励'})do assert(X[name]==nil,'Unused data must not return: '..name)end
assert(not X['单位模板Byname']['艾斯莉亚·斯里斯特因'] and not X['技能Byname']['超魔法护盾'])
for _,row in ipairs(X['技能'])do
 for _,key in ipairs({'item_type','tag','target_data','spell_range','area','quality','cool'})do
  assert(type(row[key])=='table','Retained skill must preserve the framework array schema: '..row.name..'/'..key)
 end
 if #row.item_type>0 then assert(type(row.item_model)=='table' and (type(row.item_filter)=='table' or type(row.item_filter)=='string'))end
end
if arg[2] then
 local original=assert(loadfile(arg[2]))();original:init()
 local fields={BUFF='名称',['升级经验']='等级',['单位模板']='name',['技能']='name',['模型']='name',['游戏全局配置']='字段名',['货币资源配置']='name'}
 for name,field in pairs(fields)do
  local rows={};for _,row in ipairs(original[name])do rows[row[field]]=row end
  for _,row in ipairs(X[name])do equal(row,assert(rows[row[field]]),name..'/'..tostring(row[field]))end
 end
end
-- Execute the real initialization path, including native configuration conversion.
game={config={}};XLS=nil;package.loaded.xlsx=nil
dofile('map/script/initxlsx.lua')
assert(XLS.init==nil and package.loaded.xlsx==nil)
assert(game.config['游戏版本号']==11005 and game.config['最大移动速度']==1000 and game.config['隐藏所有特效']=='0')
local D=require 'game.map.thief.plan_data'
assert(D.learning['学习技能']==XLS['学习技能'] and D.main['主线挑战']==XLS['主线挑战'])
local C=require 'game.map.thief.config'
assert(C.skills.cut.raw==XLS['学习技能']['守护剑刃'] and C.main[1]==XLS['主线挑战'][1] and C.main[60]==XLS['主线挑战'][120] and C.difficulties==XLS['难度数据'])
assert(C.flow==XLS['游戏流程'] and C.quests==XLS['游戏流程'].quests and C.hero==XLS['游戏流程'].hero)
local saved=C.skills.cut.raw.TriggerSystemData.jn1.Hurt[1]
XLS['学习技能']['守护剑刃'].TriggerSystemData.jn1.Hurt[1]='12345'
local R=require 'game.map.thief.rules';local E=require 'game.map.thief.effects'
assert(E.eval(R.new(1),C.skills.cut.raw.TriggerSystemData.jn1.Hurt[1])==12345,'Gameplay must consume the authoritative XLS record')
XLS['学习技能']['守护剑刃'].TriggerSystemData.jn1.Hurt[1]=saved
local second=factory.init({});assert(second~=XLS and second['学习技能']~=XLS['学习技能'])
print('PASS: 926 gameplay records across 12 tables, exact framework seed/schema, unused data excluded, real initxlsx/config bootstrap and shared authoritative gameplay records'..(arg[1] and '; every reference field matches source tab files' or ''))
