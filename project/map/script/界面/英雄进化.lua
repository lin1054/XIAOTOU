local cards=require '界面.成长选择'
local R=require 'game.map.thief.rules'
local V={}
function V.new(parent,send)
 return cards.new(parent,send,function()end,{role='evolution-choice',required=true,
  offer=function(s)return R.kind_offer(s,'evolution')end,action='choose_evolution',
  subtitle='进化挑战成功 · 选择一位英雄完成进化'})
end
return V
