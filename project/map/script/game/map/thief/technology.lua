local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local Description=require 'game.map.thief.description'
local V={}
V.kill_order={'KA03','KA13','KA33','KA23'}
local kill_products={};for _,id in ipairs(V.kill_order) do kill_products[id]=true end
-- 沿路径排列当前阶段，满级后后续科技仍留在该分支的位置；缺资源不影响显示。
function V.order(s)
 local order={}
 if not R.active(s) then return order end
 local function visit(id)
  if kill_products[id] then return end
  local status=R.tech_status(s,id)
  if not status.locked and not status.complete then order[#order+1]=id end
  for _,next_id in ipairs(C.tech_order) do if R.tech_requires[next_id]==id then visit(next_id) end end
 end
 for _,id in ipairs(C.tech_order) do if not R.tech_requires[id] then visit(id) end end
 return order
end
function V.info(s,id)
 local status=R.tech_status(s,id);local d=C.tech[status.id]
 if not d then return {title='未知科技',tip='',text='',status=status} end
 local price,missing={},{ }
 for _,row in ipairs({{'gold','金币'},{'lumber','木材'},{'kills','杀敌'},{'diamonds','钻石'}}) do
  local n=-(status.cost[row[1]] or 0)
  if n>0 then price[#price+1]=Description.number(n)..row[2] end
  if status.missing and status.missing[row[1]] then missing[#missing+1]=Description.number(status.missing[row[1]])..row[2] end
 end
 local cost=status.complete and '已满级' or #price>0 and table.concat(price,'／') or '免费'
 local level=status.complete and status.level or status.level+1
 local effect=Description.render(s,d,{level=level,extra={lv=level}})
 local rows={d.name..' '..status.level..'/'..status.cap,'状态：'..status.reason,
  (status.complete and '本级效果：' or '下一级效果：')..effect}
 if not status.complete then rows[#rows+1]='下一级消耗：'..cost end
 if status.exchange_gold then rows[#rows+1]='自动用金币补足 '..status.exchange_gold..' 钻石。' end
 if status.exchange_diamonds then rows[#rows+1]='黄金不足，回兑 '..status.exchange_diamonds..' 钻石，剩余黄金找零。' end
 if d.raw['模拟需求'] then rows[#rows+1]='解锁要求：'..d.raw['模拟需求'] end
 local prev=R.tech_requires[status.id]
 if prev then rows[#rows+1]='前置科技：'..C.tech[prev].name..'满级' end
 if #missing>0 then rows[#rows+1]='还缺：'..table.concat(missing,'／') end
 if status.id=='KA03' then rows[#rows+1]='每次招募1名无碰撞伐木工；当前工人 '..s.workers..' 名' end
 local color=status.available and '|cff7feb89' or status.complete and '|cffffd878' or '|cffaaaaaa'
 local first_effect=effect:match('[^\n]+') or ''
 local catalog=d.name..' '..status.level..'/'..status.cap..'\n'..status.reason..'\n'..cost..'\n'..first_effect
 return {title=color..d.name..' '..status.level..'/'..status.cap..'|r - '..cost,
  tip=table.concat(rows,'|n'),text=table.concat(rows,'\n'),catalog=catalog,status=status,
  name=d.name,effect=effect,cost=cost,missing_text=table.concat(missing,'／'),
  requirement=d.raw['模拟需求'],prerequisite=prev and C.tech[prev].name..'满级' or nil,
  note=status.id=='KA03' and ('每次招募1名伐木工；当前工人 '..s.workers..' 名') or nil}
end

return V
