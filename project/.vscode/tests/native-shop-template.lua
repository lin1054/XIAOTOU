-- Read both source SLKs and the repacked SLKs. W2L changes column numbers.
local archive=...
local function read(path)
 if archive then return assert(archive:load_file(path:gsub('/','\\')),path) end
 local f=assert(io.open('map/'..path,'rb'));local str=f:read('a');f:close();return str
end
local definitions=read('script/table/UnitData.ini')
local id
for _,name in ipairs({'科技商店','杂货店','杀敌商店','主线商店','神器商店'}) do
 local raw=assert(definitions:match("%['"..name.."'%]%s+id%s*=%s*'(%w%w%w%w)'"),name)
 assert(not id or raw==id,'All five shops must use the safe building type')
 id=raw
end
local function row(file)
 local cols,record,first,found={},{},false,false
 for line in read('Units/Unit'..file..'.slk'):gmatch('[^\n\r]+') do
  local x,y,v=line:match('^C;X(%d+);Y(%d+);K(.*)')
  if not x then x,v=line:match('^C;X(%d+);K(.*)') end
  if x then
   v=v:gsub('^"',''):gsub('"$','')
   if x=='1' then
    if found then break end
    first=y=='1';found=v==id
   elseif first then cols[x]=v
   elseif found then record[assert(cols[x])]=v end
  end
 end
 assert(found,'Missing '..id..' in Unit'..file)
 return record
end
local abilities=row('Abilities').abilList or ''
for _,ability in ipairs({'Aneu','Ane2','Apit','Asid','Asud'}) do
 assert(not abilities:find(ability,1,true),id..' must be born without '..ability..' (neutralinteract 852566)')
end
local b=row('Balance')
assert(id~='ngme' and b.isbldg=='1' and not (b.type or ''):lower():find('neutral') and b.nbrandom~='1')
assert(row('Data').targType=='structure')
assert((row('UI').file or ''):lower():find('merchant',1,true))
assert(tonumber(row('Weapons').weapsOn or 0)==0)
for _,file in ipairs({'Units/CampaignUnitStrings.txt','CampaignUnitStrings.txt'}) do
 local values=assert(read(file):match('%['..id..'%]([^%[]+)'),file..' missing '..id):lower()
 assert(not values:find('sellitems=') and not values:find('sellunits='),'Native sale list still present')
end
print('PASS: '..(archive and 'packed' or 'source')..' five shops use '..id..' without native buyer selection, neutral classification or stock')
