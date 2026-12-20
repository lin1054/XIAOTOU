-- 存档奖励按项目已配置的类别和难度记账。联机局部文件只用于本机展示，
-- 模拟属性只读服务端同步记录，单机也可以读原生战役缓存中的既有局外加成。
local jass = require 'jass.common'
local storm = require 'jass.storm'
local A = {}
local bonus_fields = {
 {'局外力量','strength'}, {'局外敏捷','agility'}, {'局外智力','intelligence'},
 {'局外全属性','attributes'}, {'局外攻击加成','attack_percent'}, {'局外全属性加成','attributes_percent'},
 {'局外力量加成','strength_percent'}, {'局外敏捷加成','agility_percent'}, {'局外智力加成','intelligence_percent'},
}
local function remote(p)
 if p.GetGameRecordData and p.SaveGameRecordData and game.myserver and game.myserver.thief_records_ready then
  return function(k) return p:GetGameRecordData(k) end,
         function(k,v) p:SaveGameRecordData(k,tostring(v)) end
 end
 local api=game.lightGodJapi
 if api and api.thief_records_ready then
  return function(k) return api:thief_get_record(p.handle,k) end,
         function(k,v) api:thief_set_record(p.handle,k,tostring(v)) end
 end
end
local function local_name(p)
 local name=p.get_name and p:get_name() or tostring(p.id)
 local h=5381
 for i=1,#name do h=(h*33+name:byte(i))%2147483647 end
 return string.format('Save\\Xiaotou-%08x-',h)
end
local function decode(text)
 if type(text)~='string' or not text:match('\nEND\n$') then return 0,{} end
 local gen=tonumber(text:match('^XIAOTOU/1 (%d+)\n'))
 if not gen then return 0,{} end
 local values={}
 for k,v in text:gmatch('\n([%w_.-]+)=(%d+)') do values[k]=tonumber(v) end
 return gen,values
end
local function local_record(p)
 local path=local_name(p)
 local ga,a=decode(storm.load(path..'a.txt'))
 local gb,b=decode(storm.load(path..'b.txt'))
 if ga>=gb then return {base=path,revision=ga,values=a} end
 return {base=path,revision=gb,values=b}
end
local function save_local(profile)
 if not storm.save then return false end
 local rev=profile.revision+1
 local lines={'XIAOTOU/1 '..rev}
 local keys={};for k in pairs(profile.values) do keys[#keys+1]=k end
 table.sort(keys)
 for _,k in ipairs(keys) do lines[#lines+1]=k..'='..profile.values[k] end
 local body=table.concat(lines,'\n')..'\nEND\n'
 local path=profile.base..(rev%2==1 and 'a.txt' or 'b.txt')
 local ok=pcall(storm.save,path,body)
 if ok and storm.load(path)==body then profile.revision=rev;return true end
 return false
end
function A.load(s)
 local p=s.player
 -- Online records may arrive after the hero. Replace the applied contribution
 -- instead of adding it a second time on a repeated ready notification.
 local get,set=remote(p)
 if not s.archive then
  s.archive={applied={},wins=0}
  if p==game.player.self then
   s.archive.local_profile=local_record(p)
   s.archive.wins=s.archive.local_profile.values.wins or 0
  end
 end
 if get then
  s.archive.wins=tonumber(get('thief.wins')) or s.archive.wins
 end
 local local_store
 if not get and #game.thief.states==1 and not (game.myserver and game.myserver.thief_records_ready==false) then
  local_store=s.archive.local_profile
 end
 require('game.map.thief.progression').load(s,get,set,local_store,save_local)
 local offline
 if not get and #game.thief.states==1 and jass.InitGameCache and jass.GetStoredInteger then
  if not A.cache then A.cache=jass.InitGameCache('Xiaotou.w3v') end
  if A.cache then offline=function(k) return jass.GetStoredInteger(A.cache,local_name(p),k) end end
 end
 local read=get or offline
 if read then
  for _,f in ipairs(bonus_fields) do
   local v=tonumber(read(f[1])) or 0
   if v==v and math.abs(v)<math.huge then
    s.stats[f[2]]=s.stats[f[2]]+v-(s.archive.applied[f[2]] or 0)
    s.archive.applied[f[2]]=v
   end
  end
 end
end
function A.value(s,key)
 local get=remote(s.player)
 if get then return tonumber(get('thief.'..key)) or 0 end
 local profile=s.archive and s.archive.local_profile
 return profile and profile.values[key] or 0
end
function A.record(s,key,highest)
 local get,set=remote(s.player)
 local profile=s.archive.local_profile
 local function updated(old)
  return highest and math.max(highest,old) or old+1
 end
 if get then
  local value=updated(tonumber(get('thief.'..key)) or 0)
  set('thief.'..key,value)
  if key=='wins' then s.archive.wins=value end
 end
 if profile then
  local value=updated(profile.values[key] or 0)
  profile.values[key]=value
  local success=save_local(profile)
  if not get then
   if key=='wins' then s.archive.wins=value end
   s.archive.save_failed=not success
  end
 end
end
return A

