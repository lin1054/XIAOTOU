local cards=require '界面.成长选择'
local R=require 'game.map.thief.rules'
local V={}
function V.new(parent,send)
 return cards.new(parent,send,function()end,{role='chest-choice',required=true,
  offer=R.chest_offer,action='choose_chest',subtitle='宝箱奖励 · 独立选择一项奖励'})
end
return V
