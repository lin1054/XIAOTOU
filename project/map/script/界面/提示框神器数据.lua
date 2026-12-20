-- Read-only presentation of the configured artifact. No item/price/state writes.
local C=require 'game.map.thief.config'
local F=require 'game.map.thief.formula'
local storm=require 'jass.storm'
local G={}
local GREEN='|cff76ef52'
local FALLBACK=[[ReplaceableTextures\CommandButtons\BTNChestOfGold.blp]]
local by_name={}
for id,d in pairs(C.artifacts)do by_name[d.name]={id=id,data=d}end

local function plain(value)
 return tostring(value or ''):gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]',''):gsub('|n','\n'):gsub('\r','')
end
local function trim(value)return value:gsub('^%s+',''):gsub('%s+$','')end
local function number(n)return string.format('%.2f',n):gsub('%.?0+$','')end
local function color(value)
 return value:gsub('([%+%-]?%d+%.?%d*%%?)',function(n)return GREEN..n..'|r'end)
end
local function arithmetic(expr)
 return type(expr)=='string'and expr:gsub('lv2?',''):gsub('(%d+)w','%1'):gsub('[%d%.%s%+%-%*%/%%%^%(%)]+','')==''
end
local function clean(value,level)
 value=plain(value):gsub('：',':')
 value=value:gsub('「(.-)」',function(expr)
  -- Existing artifact formulas use numbers and lv. Keep unknown named values
  -- readable instead of interpreting an unavailable custom variable as zero.
  if arithmetic(expr)then
   local ok,n=pcall(F.eval,expr,{lv=level,lv2=level},level)
   if ok then return number(n)end
  end
  return expr
 end)
 for _,mark in ipairs({'「','」','≤','≥','〖','〗','『','』','《','》'})do value=value:gsub(mark,'')end
 value=value:gsub('技能%s*:',''):gsub(',','，'):gsub('\n%s*\n%s*\n','\n\n')
 return color(trim(value))
end
local function canonical_title(title)
 return trim(plain(title):gsub('%s*[×xX]%s*%d+%s*$',''):gsub('%s+Lv%d+%s*$',''))
end
local function resolve(section,object,item)
 local state=item and item.thief_state or object.thief_state
 local uid=item and item.thief_uid or object.thief_uid
 local entry
 if state then
  for _,candidate in ipairs(state.inventory or {})do
   if candidate.artifact and (item and candidate.physical==item or uid and candidate.uid==uid)then entry=candidate;break end
  end
 end
 local id=entry and entry.id
 for _,o in ipairs({object,item or false})do if type(o)=='table'and not id then
  local wanted=o.tooltip_artifact_id or o.thief_artifact_id or o.artifact_id or o.id
  if not wanted and type(o.name)=='string'then wanted=o.name:match('^小偷_神器_(.+)$')end
  if type(wanted)=='string'and C.artifacts[wanted]then id=wanted end
 end end
 if id and C.artifacts[id]then return C.artifacts[id],id,entry end
 for _,value in ipairs({section.title or '',object.title or '',item and item.title or '',object.name or ''})do
  local match=by_name[canonical_title(value)]
  if match then return match.data,match.id,entry end
 end
 return nil,nil,entry
end
local icon_cache={}
local function available(path)
 if type(path)~='string'or path==''then return false end
 if path==FALLBACK then return true end
 if icon_cache[path]==nil then
  local ok,bytes=pcall(storm.load,path)
  icon_cache[path]=ok and type(bytes)=='string'and #bytes>0 or false
 end
 return icon_cache[path]
end
local function icon(section,raw)
 if available(section.art)then return section.art end
 if available(raw['图标'])then return raw['图标']end
 return FALLBACK
end
local function split(text,level,known)
 text=plain(text):gsub('：',':')
 local markers={}
 for first,index,last in text:gmatch('()特殊效果%s*(%d*)%s*:()')do
  markers[#markers+1]={first=first,last=last,title='特殊效果'..index}
 end
 local attributes,blocks='',{}
 if #markers==0 then
  if known then attributes=clean(text,level)
  else local body=clean(text,level);if body~=''then blocks[1]={title='神器效果',text=body}end end
 else
  attributes=clean(text:sub(1,markers[1].first-1),level)
  for i,marker in ipairs(markers)do
   local body=clean(text:sub(marker.last,markers[i+1]and markers[i+1].first-1 or #text),level)
   if body~=''then blocks[#blocks+1]={title=marker.title,text=body}end
  end
 end
 return attributes,blocks
end
local function price(object,known,level)
 local player=game and game.player and game.player.self
 if type(object.get_pay_price)=='function'then
  local ok,pay,n=pcall(object.get_pay_price,object,player)
  if ok and type(n)=='number'and n>=0 then return n,pay or '钻石'end
 end
 local n=object.tooltip_price or object.price or known and known.price
 if n==nil then return end
 if type(n)~='number'and not arithmetic(n)then return end
 local ok,value=pcall(F.eval,n,{lv=level,lv2=level},level)
 if ok and value>=0 then return value,object.pay or known and '钻石'or ''end
end
function G.apply(section,object,kind,item)
 object=object or {};item=item or object.item or object.type=='item'and object
 local explicit_cost=section.cost
 local d,id,entry=resolve(section,object,item)
 local raw=d and d.raw or object.data or {}
 local level=tonumber(entry and entry.level or item and item._thief_level or section.level or object.level)or 1
 level=math.max(1,level)
 local attributes,blocks=split(d and d.text or section.tip or '',level,d~=nil)
 -- Preserve independently supplied access, sell and lifetime information.
 for _,block in ipairs(section.blocks or {})do
  if block.title=='操作权限'or block.title=='购买条件'or block.title=='出售价格'or block.title=='剩余时间'then blocks[#blocks+1]=block end
 end
 section.attributes=attributes;section.blocks=blocks
 section.category='神器';section.badge='神器';section.quality=4
 local active=raw['主动使用']==true
 local subtype=raw['分类']or raw['神器分类']
 if type(subtype)~='string'or subtype==''then subtype=nil end
 if not subtype then
  local text=plain(d and d.text or section.tip or '')
  subtype=(text:find('钻石',1,true)or text:find('偷钱',1,true)or text:find('每秒黄金',1,true))and '收益神器'or '神器'
 end
 section.subtitle=(active and '主动'or '被动')..' · '..subtype
 section.art=icon(section,raw)
 section.cost=nil
 section.level=nil
 section.artifact_id=id
 local footer={}
 local amount,pay=price(object,d,level)
 -- Purchase information moves to the footer; activation mana/free charges and
 -- an explicit unknown-artifact cost must remain on their independent row.
 if explicit_cost and (not amount or plain(explicit_cost):find('魔法',1,true)
  or plain(explicit_cost):find('法力',1,true)or plain(explicit_cost):find('免费',1,true))then section.cost=explicit_cost end
 if raw['类型']=='神器-不卖'and raw['合成公式']then footer[#footer+1]='合成获得'
 elseif amount then footer[#footer+1]='购买：'..GREEN..number(amount)..'|r'..tostring(pay)end
 local maximum=tonumber(raw['最多穿戴数量'])
 if maximum and maximum>0 then footer[#footer+1]='最多穿戴'..GREEN..number(maximum)..'|r件'end
 local stacks=tonumber(raw['最高叠加层数'])
 if stacks and stacks>0 then footer[#footer+1]='最高叠加'..GREEN..number(stacks)..'|r层'end
 section.footer=#footer>0 and table.concat(footer,' · ')or section.footer
 if d and object.thief_product and object.thief_state then
  section.footer=(section.footer and section.footer..'\n'or '')..'本局持有：'..tostring(object.thief_state.artifacts[id] or 0)..'。购买后给予英雄；满栏不扣款。'
 end
 if d and item and item.thief_state and item.thief_uid then
  section.footer=(section.footer and section.footer..'\n'or '')..'右键选中；左键整理或丢下；右键或Esc取消。'
 end
 return section
end
return G
