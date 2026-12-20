-- Offline data importer. Reference workbooks run in an isolated, data-only environment.
local root,source,usage_file,mode=assert(arg[1]),assert(arg[2]),assert(arg[3]),assert(arg[4])
local names={'学习技能','技能类型','单位类型','怪物','主线挑战','难度数据','物品类型','海克斯','强化选择','超稀有属性','伐木宝箱','属性系统'}
local reference={};local counts={}
local current=mode=='flow' and assert(loadfile(root..'/map/script/xlsx.lua'))().init({})
local function read(path)local f=assert(io.open(path,'rb'));local text=f:read('a');f:close();return text end
local function write(path,text)local f=assert(io.open(path,'wb'));f:write(text);f:close()end
local function keys(t)local out={};for k in pairs(t)do out[#out+1]=k end;table.sort(out,function(a,b)if type(a)==type(b)then return a<b end;return type(a)=='number'end);return out end
local function literal(value,depth)
 depth=depth or 0;local kind=type(value)
 if kind=='string'then return string.format('%q',value):gsub('\\\n','\\n')
 elseif kind=='number'then
  assert(value==value and math.abs(value)<math.huge);local text=tostring(value)
  return tonumber(text)==value and text or string.format('%.17g',value)
 elseif kind=='boolean'then return tostring(value)
 elseif kind=='nil'then return 'nil'
 elseif kind~='table'then error('Non-data value: '..kind)end
 local out={};local pretty=depth<2;local indent=string.rep('  ',depth+1)
 for _,k in ipairs(keys(value))do out[#out+1]=(pretty and indent or '')..'['..literal(k,depth+1)..']='..literal(value[k],depth+1)..','end
 if #out==0 then return '{}'end
 return '{'..(pretty and '\n' or '')..table.concat(out,pretty and '\n' or '')..(pretty and '\n'..string.rep('  ',depth)or '')..'}'
end
local function records(t)
 local out={};for k,v in pairs(t)do if k~='data' and type(v)=='table'then out[k]=v end end;return out
end
for _,name in ipairs(names)do
 local env={Excel={}}
 if current then env.Excel[name]=current[name] else assert(loadfile(source..'/excelWB_'..name..'.lua','t',env))() end
 reference[name]=records(assert(env.Excel[name],name));local count=0;for _ in pairs(reference[name])do count=count+1 end;counts[name]=count
end
local legacy_names={'BUFF','升级经验','单位模板','技能','模型','游戏全局配置','货币资源配置'}
local seed_path=root..'/tools/data/xlsx-base.lua'
local legacy,removed,kept={},{},{}
if mode=='capture' or mode=='analyze'then
 local old=assert(loadfile(root..'/map/script/xlsx.lua'))();old:init()
 local usage=assert(loadfile(usage_file))()
 local wanted={}
 for name in pairs(usage.units)do wanted[name]=true end
 for name in pairs(usage.skills)do wanted[name]=true end
 for name in pairs(usage.models)do wanted[name]=true end
 local visited={}
 local function references(t)
  if type(t)=='string'then wanted[t]=true
  elseif type(t)=='table' and not visited[t]then visited[t]=true;for k,v in pairs(t)do references(k);references(v)end end
 end
 -- These tables are read dynamically during framework initialization; preserve their schemas.
 for _,name in ipairs({'升级经验','游戏全局配置','货币资源配置'})do legacy[name]=old[name];references(old[name])end
 local selectable={'BUFF','单位模板','技能','模型'}
 local chosen={};for _,name in ipairs(selectable)do chosen[name]={}end
 local changed=true
 while changed do
  changed=false
  for _,name in ipairs(selectable)do for i,row in ipairs(old[name])do
   local key=row.name or row['名称']
   local needed=name=='单位模板' and usage.units[key] or name=='BUFF' and usage.literals[key] or name~='单位模板' and name~='BUFF' and wanted[key]
   if needed and not chosen[name][i]then chosen[name][i]=true;references(row);changed=true end
  end end
 end
 for _,name in ipairs(selectable)do
  legacy[name]={};removed[name]={};kept[name]={}
  for i,row in ipairs(old[name])do
   local key=row.name or row['名称']
   if chosen[name][i]then legacy[name][#legacy[name]+1]=row;kept[name][#kept[name]+1]=key
   else removed[name][#removed[name]+1]=key end
  end
 end
 removed['特效']={};for _,row in ipairs(old['特效'] or {})do removed['特效'][#removed['特效']+1]=row.name end
 removed['音效数据']={};for _,row in ipairs(old['音效数据'] or {})do removed['音效数据'][#removed['音效数据']+1]=row['名字']end
 assert(legacy['单位模板'][1].name=='英雄模板','Hero startup must retain its first template')
else legacy=current or assert(loadfile(seed_path))()end
-- Apply the confirmed wave stats on both full and flow-only exports. Take copies
-- before updating the unit table because waves 21–25 share the green dragon model.
local wave_stats=assert(loadfile(root..'/tools/data/wave-monsters.lua','t',{}))()
local monsters=reference['怪物']
local wave_units={}
for id,stats in pairs(wave_stats) do
 local base=assert(monsters[stats.template],'缺少波次原型 '..stats.template)
 local raw={}
 for k,v in pairs(base) do raw[k]=v end
 for k,v in pairs(stats) do if k~='template' then raw[k]=v end end
 raw['最大生命值1'],raw['攻击力1']=nil,nil
 if id~=stats.template then raw.thief_reference_id=stats.template end
 wave_units[id]=raw
end
for id,raw in pairs(wave_units) do
 if not monsters[id] then counts['怪物']=counts['怪物']+1 end
 monsters[id]=raw
end
assert(loadfile(root..'/tools/data/final-skills.lua'))()(reference)
local hero_text=assert(loadfile(root..'/tools/data/final-hero-text.lua'))()
for id,text in pairs(hero_text) do reference['技能类型'][id]['提示扩展']=text end
for name,rows in pairs(reference) do local n=0;for _ in pairs(rows) do n=n+1 end;counts[name]=n end
local flow=assert(loadfile(root..'/tools/data/game-flow.lua','t',{}))()
local h=flow.hero
local thief=assert(reference['单位类型'].H000)
local fields={['攻击力']=h.attack,['最大生命值']=h.hp,['最大魔法值']=h.mana,['魔法值']=h.initial_mana,
 ['回血']=h.regen,['回蓝']=h.mana_regen,['移动速度']=h.move,['攻击范围']=h.range,['攻击间隔']=h.interval,
 ['攻击速度']=h.speed,['力量']=h.attribute,['敏捷']=h.attribute,['智力']=h.attribute,
 ['升级力量']=h.attribute_per_level,['升级敏捷']=h.attribute_per_level,['升级智力']=h.attribute_per_level}
for key,value in pairs(fields) do thief[key]=value end
local chunks={'-- Generated by tools/import-tab-data.mjs; unified runtime data.\n',
 '-- Reference tab gameplay records + retained framework records. Re-import instead of running the old tabtoy exporter.\n',
 'return {init=function(g)\n'}
for _,name in ipairs(legacy_names)do chunks[#chunks+1]='  g['..literal(name)..']='..literal(assert(legacy[name]),1)..'\n'end
for _,name in ipairs(names)do chunks[#chunks+1]='  g['..literal(name)..']='..literal(reference[name],1)..'\n'end
chunks[#chunks+1]='  g["游戏流程"]='..literal(flow,1)..'\n'
local indexes={BUFF='名称',['升级经验']='等级',['单位模板']='name',['技能']='name',['模型']='name',['游戏全局配置']='字段名',['货币资源配置']='name'}
for _,name in ipairs(legacy_names)do
 local field=indexes[name];local index=name..'By'..field
 chunks[#chunks+1]='  g['..literal(index)..']={}\n  for _,row in ipairs(g['..literal(name)..']) do g['..literal(index)..'][row['..literal(field)..']]=row end\n'
end
chunks[#chunks+1]='  return g\nend}\n'
local output=table.concat(chunks)
local X=assert(load(output,'@generated-xlsx'))().init({})
assert(loadfile(root..'/map/script/game/map/thief/flow.lua'))()(X)
assert(X['单位模板Byname']['英雄模板'] and X['技能Byname']['怀特的腿'],'Required framework records missing')
assert(#X['主线挑战']>0 and X['学习技能']['守护剑刃'] and X['技能类型']['AB20'],'Required reference records missing')
-- The production runner checks the exact generated bytes before backing up or writing.
if mode=='flow' and arg[5]=='--check' then
 print(read(root..'/map/script/xlsx.lua')==output and 'FLOW_CURRENT' or 'FLOW_OUTDATED')
 return
end
local report={source=source,mode=mode,reference_counts=counts,kept=kept,removed=removed,output_bytes=#output,legacy_counts={},excluded_reference={'科技类型','初始武器强化','宝箱奖励','名单表','测试','excel存档','开启云存档'}}
for _,name in ipairs(legacy_names)do report.legacy_counts[name]=#legacy[name]end
write(root..'/.vscode/logs/xlsx-import-report.lua','return '..literal(report)..'\n')
if mode=='capture' then write(root..'/.vscode/logs/xlsx-prune-report.lua','return '..literal(report)..'\n') end
for _,name in ipairs(legacy_names)do print('FRAMEWORK',name,#legacy[name],removed[name] and ('removed='..#removed[name])or '')end
for _,name in ipairs(names)do print('TAB',name,counts[name])end
print('OUTPUT_BYTES',#output)
if mode=='analyze'then
 for _,name in ipairs({'单位模板','模型','技能'})do print('KEPT '..name,table.concat(kept[name],'; '))end
else
 if mode=='capture'then write(seed_path,'-- Retained framework input for the unified xlsx exporter.\nreturn '..literal(legacy)..'\n')end
 write(root..'/map/script/xlsx.lua',output)
 print('WROTE',root..'/map/script/xlsx.lua')
end
