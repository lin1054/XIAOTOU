-- Frozen legacy aura oracle for perf-combat.lua, never required by the map.
-- Retains the pre-optimization per-aura enumeration/update algorithm. Other
-- monster abilities are deliberately omitted; their behavior has separate tests.
local C=require 'game.map.thief.config'
local F=require 'game.map.thief.formula'
local Ref=require 'game.map.thief.monster_reference'
local B={}
local contexts={}
local aura_clock,updating
local function alive(u)return u and not u.removed and u:is_alive()end
local function active(c)return not c.closed and alive(c.u)and c.s.status=='playing'and not c.s.support_mode and not game.thief.ended end
local function distance(a,b)return a:get_point():distance(b:get_point())end
local function ensure(u,s)
 if contexts[u]then return contexts[u]end
 local c={u=u,s=s,auras={},aura_stats={}};contexts[u]=c
 u:event_path('legacy-aura-out')('单位-造成伤害')(function(_,_,data)
  if active(c)then data['伤害']=data['伤害']*(1+(c.aura_stats.final or 0)/100)end
 end)
 return c
end
local function set_aura(c,stats)
 for key,n in pairs(c.aura_stats)do if key~='final'and key~='regen'and key~='leech'then c.u:add(key,(stats[key]or 0)-n)end end
 for key,n in pairs(stats)do if not c.aura_stats[key]and key~='final'and key~='regen'and key~='leech'then c.u:add(key,n)end end
 c.aura_stats=stats
end
local function update_auras(regen)
 if updating then return end;updating=true
 local sources={};for _,c in pairs(contexts)do if active(c)and #c.auras>0 then sources[#sources+1]=c end end
 local affected={}
 for _,source in ipairs(sources)do for _,a in ipairs(source.auras)do
  local q=game.selector():in_range(source.u:get_point(),a.range)
  q:add_filter(function(u)return alive(u)and u:is_ally(source.u)and distance(u,source.u)<=a.range end)
  for _,u in q:ipairs()do
   local state=source.s
   for _,candidate in ipairs(game.thief.states or {})do if candidate.id==u.thief_owner then state=candidate;break end end
   local c=contexts[u]or ensure(u,state)
   local stats=affected[c]or {};affected[c]=stats
   for key,n in pairs(a.stats)do stats[key]=(stats[key]or 0)+n end
  end
 end end
 for _,c in pairs(contexts)do
  if not c.closed then
   local stats=affected[c]or {};set_aura(c,stats)
   if regen and active(c)and stats.regen then c.u:set('生命',math.min(c.u:get('生命上限'),c.u:get('生命')+c.u:get('生命上限')*stats.regen/100*.5))end
  end
 end
 updating=nil
 if #sources==0 and aura_clock then aura_clock:remove();aura_clock=nil end
end
local aura_attr={['移动速度']='移动速度',['攻击速度']='攻击速度',['护甲']='额外护甲',['护甲加成']='护甲%',
 ['攻击加成']='攻击力%',['攻击力加成']='攻击力%',['暴击几率']='暴击几率',['暴击伤害']='暴击伤害',
 ['攻击范围']='攻击距离',['最终伤害']='final',['生命恢复']='regen',['恢复生命']='regen',['每秒恢复生命']='regen',
 ['攻击恢复生命']='leech',['吸血']='leech'}
function B.bind(u,s,raw)
 local c=ensure(u,s)
 local names={};for name in tostring(raw['技能']or ''):gmatch('[^\\]+')do names[name]=true end
 for _,name in ipairs(C.sorted(names))do
  local row=assert(Ref.skills[name]);local text=C.clean(row['提示扩展']or '')
  local body=text:match('{友军}(.-)。');assert(body,'Legacy oracle only accepts aura skills')
  local stats={};body=body:gsub('，',',')
  for key,v in body:gmatch('([^,]+)%+“(.-)”')do
   local mapped=aura_attr[key]
   if not mapped and key:find('恢复')then mapped='regen'end
   if not mapped and key:find('吸血')then mapped='leech'end
   if mapped then stats[mapped]=(stats[mapped]or 0)+F.eval(v,{},1)end
  end
  local d=(row.TriggerSystemData or {}).jn1 or {}
  c.auras[#c.auras+1]={range=d.Range and F.eval(d.Range[1],{},1)or tonumber(text:match('《([%d%.]+)》'))or 0,stats=stats}
 end
 if not aura_clock then aura_clock=game.loop(500,function()update_auras(true)end)end
 update_auras(false)
end
function B.clear_state(s)
 for u,c in pairs(contexts)do if c.s==s then c.closed=true;set_aura(c,{});contexts[u]=nil end end
 update_auras(false)
end
return B
