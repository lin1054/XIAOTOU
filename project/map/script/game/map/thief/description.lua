-- 成长卡片与技能悬停共用的只读数值说明，不修改配置或玩法状态。
local C=require 'game.map.thief.config'
local E=require 'game.map.thief.effects'
local Cut=require 'game.map.thief.cut'
local D={}
function D.number(n)
 local suffix=''
 if math.abs(n)>=1e8 then n=n/1e8;suffix='亿' elseif math.abs(n)>=1e4 then n=n/1e4;suffix='万' end
 return string.format('%.2f',n):gsub('%.?0+$','')..suffix
end
function D.highlight(str)
 str=str:gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]','')
 str=str:gsub('([%+%-]?%d+%.?%d*%%?)','|cff76ef52%1|r'):gsub('|r万','万|r'):gsub('|r亿','亿|r')
 local function heading(text)return '|cff40ffd0'..C.clean(text)..'|r' end
 return str:gsub('%b[]',heading):gsub('【.-】',heading)
end
function D.render(s,d,options)
 options=options or {}
 local function evaluate(expr)
  expr=expr:gsub('%%','/100')
  local ok,value=pcall(E.eval,s,expr,options.extra,options.level)
  if not ok then return expr end
  local text=D.number(value)
  return options.color and ('|cff76ef52'..text..'|r') or text
 end
 local str=C.clean(d.text or '')
 str=str:gsub('〔(.-)〕',function(expr)
  local a,b=expr:match('^(.-)~(.-)$')
  return a and (evaluate(a)..'～'..evaluate(b)) or ('〔'..expr..'〕')
 end)
 str=str:gsub('造成<(.-)>的',function(expr)return '造成'..evaluate(expr)..'点' end)
 str=str:gsub('<(.-)>',evaluate):gsub('「(.-)」',evaluate)
 for _,sign in ipairs({'↑','↓'}) do
  str=str:gsub('〔(.-)〕'..sign..'([%d%.]+)',function(expr,bound)return evaluate('〔'..expr..'〕'..sign..bound) end)
 end
 str=str:gsub('〔(.-)〕',function(expr)
  if expr:sub(-1)=='%' then return evaluate(expr:sub(1,-2))..'%' end
  return evaluate(expr)
 end)
 for _,sign in ipairs({'↑','↓'}) do str=str:gsub('(%d+%.?%d*)'..sign..'([%d%.]+)',function(a,b)return evaluate(a..sign..b) end) end
 for _,mark in ipairs({'〖','〗','≤','≥','『','』'}) do str=str:gsub(mark,'') end
 return str:gsub('%(Int2?%)',''):gsub('\r',''):gsub(',','，'):gsub('技能：',''):gsub('。%s*$','')
end
-- 等级预览仅覆盖公式变量；不对英雄、技能等级或强化次数执行写入。
function D.level_upgrade(s,id,amount)
 local d=C.skills[id];local level=s.skill_levels[id] or 1
 local trigger=d.raw.TriggerSystemData.jn1
 local before={[d.name..'等级']=level};local after={[d.name..'等级']=level+amount}
 local rows={d.name..'等级：'..level..' → '..(level+amount),'[提升效果]'}
 local function append_change(label,old,new,suffix)
  if math.abs(new-old)>.000001 then rows[#rows+1]=label..'：'..D.number(old)..' → '..D.number(new)..(suffix or '') end
 end
 local function change(label,formula,suffix)
  append_change(label,E.eval(s,formula,before),E.eval(s,formula,after),suffix)
 end
 change('单次伤害',trigger.Hurt[1],'（当前属性）')
 if trigger.Armor then change('技能附加护甲',trigger.Armor[1]) end
 if id=='nature' then change('幽灵狼数量',trigger.Count[1],'只') end
 local values={blizzard={'释放波次',1},chain={'弹跳次数',1},moon={'弹射次数',1},dark={'箭矢数量',1},fire={'箭矢数量',2}}
 if values[id] then local v=values[id];change(v[1],trigger.Value[v[2]]) end
 if id=='critical' then change('触发概率',trigger.Odds[1],'%') end
 if id=='missile' then change('强化持续时间',trigger.Time[1],'秒') end
 if id=='cut' then
  local old,new=Cut.profile(s,level),Cut.profile(s,level+amount)
  append_change('伤害半径',old.range,new.range,'码')
  append_change('刀片总数',old.total_blades,new.total_blades,'片')
  append_change('出伤间隔',old.pulse_interval,new.pulse_interval,'秒')
  append_change('刀片转速',old.degrees_per_second,new.degrees_per_second,'度/秒')
 end
 -- 与 learning.radius 使用相同的全局、专属和范围卷轴加成。
 local ranges={swarm={{'伤害宽度','300+火焰吐息等级*25'}},
  critical={{'伤害范围','350+致命一击等级*50'}},dark={{'飞行距离','900+黑暗之箭等级*150'}},
  immolation={{'灼烧范围','500+献祭等级*75'}}}
 local scale=(1+((s.skill_area_bonus or 0)+(s.stats.area or 0))/100)*(1+(s.vars[d.name..'范围'] or 0)/100+(s.vars[d.name..'技能范围'] or 0)/100)
 if s.hexes['范围卷轴['..d.name..']'] then scale=scale*1.3 end
 for _,range in ipairs(ranges[id] or {}) do change(range[1],'('..range[2]..')*'..scale) end
 return table.concat(rows,'\n')
end
function D.enhancement(s,d)
 local id=C.skill_names[d.owner]
 local name,amount=(d.effect or ''):match('^%s*(.-)等级%+(%d+)%s*$')
 if id and name==d.owner then return D.level_upgrade(s,id,tonumber(amount)) end
 return D.render(s,d)
end
function D.selected_enhancements(s,id)
 local skill=C.skills[id];if not skill then return '' end
 local rows={}
 for _,key in ipairs(C.sorted(C.enhancements)) do
  local d=C.enhancements[key];local count=(s.enhancement_counts or {})[key] or 0
  if d.owner==skill.name and count>0 then
   local text=C.clean(d.text and d.text~='' and d.text or d.effect or '')
   -- 单个明确的加成数值可按已选次数合并，保留固定触发条件的数值。
   if count>1 then
    local numbers={};for number in text:gmatch('%d+%.?%d*') do numbers[#numbers+1]=number end
    if #numbers==1 then
     local amount=tonumber(numbers[1]);local additive=false
     for reward in (d.effect or ''):gmatch('[%+%-](%d+%.?%d*)') do if tonumber(reward)==amount then additive=true end end
     if additive then text=text:gsub('%d+%.?%d*',function()return D.number(amount*count) end) end
    end
   end
   local effect=D.highlight(D.render(s,{text=text})):gsub('|r','|r|cffb7c9e2')
   for line in effect:gsub('|n','\n'):gmatch('[^\n]+') do rows[#rows+1]='|cff40ffd0·|r |cffb7c9e2'..line..'|r' end
  end
 end
 return #rows>0 and ('|n|n|cff40ffd0[强化效果]|r|n'..table.concat(rows,'|n')) or ''
end
function D.skill(s,id)
 local d=C.skills[id];local text=d.text
 local trigger=d.raw.TriggerSystemData.jn1
 if id=='cut' then
  local p=Cut.profile(s)
  text=text..('\n实际伤害半径%s码，每%s秒结算一次'):format(D.number(p.range),D.number(p.pulse_interval))
 end
 -- 文案使用与释放逻辑一致的最终冷却，包含技能极速和固定减CD。
 if trigger.CD and game.thief and game.thief.combat then
  local pattern=tostring(trigger.CD[1]):gsub('([%(%)%.%%%+%-%*%?%[%]%^%$])','%%%1')
  local cd=D.number(game.thief.combat.cooldown(s,id))
  text=text:gsub('〔'..pattern..'〕',function()return cd end)
  text=text:gsub(pattern,function()return cd end)
 end
 local final_minimum=d.raw.thief_final_min_cd
 local minimum=C.cooldown_min[id]
 local limit=''
 if final_minimum then
  limit='\n最终冷却下限：'..D.number(final_minimum)..'秒'
 elseif minimum then
  limit='\n基础间隔下限：'..D.number(minimum)..'秒（技能极速结算前）'
 end
 return D.render(s,{text=text},{color=true})..limit..D.selected_enhancements(s,id)
end
return D
