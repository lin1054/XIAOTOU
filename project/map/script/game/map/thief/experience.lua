-- 独立英雄经验曲线读取 XLS 游戏流程；不改共享/契约经验表。
local curve=require('game.map.thief.config').flow.growth.experience
local X={[0]={0,0}}
local function floors(n,d) local q=n//d;return d*q*(q-1)/2+q*(n%d+1) end
setmetatable(X,{__index=function(t,lv)
 if type(lv)~='number' or lv<1 or lv%1~=0 then return end
 local need=curve.base+curve.per_level*lv
 local total=curve.base*lv+curve.per_level*lv*(lv+1)/2
 for _,step in ipairs(curve.steps) do need=need+(lv//step.every)*step.amount;total=total+floors(lv,step.every)*step.amount end
 local row={total,need};rawset(t,lv,row);return row
end})
return X
