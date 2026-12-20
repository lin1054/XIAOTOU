local source=assert(arg[1])
local X=assert(loadfile('map/script/xlsx.lua'))();X:init()
for _,name in ipairs({'BUFF','升级经验','单位模板','技能','模型','游戏全局配置','特效','货币资源配置','音效数据'})do
 local rows=X[name] or {};print('CURRENT',name,#rows)
 if name=='单位模板' or name=='模型' or name=='技能' then
  local out={};for i,row in ipairs(rows)do if i<=5 or row.name=='怀特的腿' or row.name=='攻击' or row.name=='英雄模板' or row.name=='野狼' or row.name=='女英雄' or row.name=='绵羊' then out[#out+1]=(i..':'..row.name..(row['模型'] and (' model='..row['模型']) or ''))end end;print(table.concat(out,'; '))
 elseif name=='游戏全局配置' then for _,row in ipairs(rows)do print('CONFIG',row['字段名'],row['字段值'])end end
end
local names={'属性系统','单位类型','怪物','主线挑战','物品类型','技能类型','科技类型','强化选择','初始武器强化','超稀有属性','伐木宝箱','宝箱奖励','海克斯','名单表','测试','学习技能','难度数据'}
local env={Excel={}}
local refs={}
for _,name in ipairs(names)do
 local ok,err=pcall(assert(loadfile(source..'/excelWB_'..name..'.lua','t',env)))
 if not ok then error(name..': '..tostring(err))end
 local t=env.Excel[name];local n=0;for k,v in pairs(t)do if type(v)=='table' then n=n+1 end end
 print('TAB',name,'order='..#t,'records='..n);refs[name]=t
end
local D=assert(loadfile('map/script/game/map/thief/plan_data.lua'))()
local mapping={learning={'学习技能'},types={'技能类型'},units={'怪物','单位类型'},main={'主线挑战'},difficulties={'难度数据'},items={'物品类型'},rewards={'海克斯','强化选择','超稀有属性','伐木宝箱','宝箱奖励'},attributes={'属性系统'}}
local function same(a,b)
 if type(a)~=type(b)then return false end
 if type(a)~='table'then return a==b end
 for k,v in pairs(a)do if not same(v,b[k])then return false end end
 for k,v in pairs(b)do if a[k]==nil then return false end end;return true
end
for group,names in pairs(mapping)do for _,name in ipairs(names)do
 local old=D[group] and D[group][name];if old then local missing,changed,extra=0,0,0
 for k,row in pairs(old)do if not refs[name][k] then missing=missing+1 elseif not same(row,refs[name][k])then changed=changed+1 end end
 for k,row in pairs(refs[name])do if type(row)=='table' and old[k]==nil then extra=extra+1 end end
 print('DIFF',name,'missing='..missing,'changed='..changed,'new='..extra)
 end
end end
