-- 独立海克斯窗口，沿用原竖向卡片样式，仅放宽详情的换行宽度。
local Cards=require '界面.成长选择'
local R=require 'game.map.thief.rules'
local V={}
local ICONS={['透支技能点']=[[ReplaceableTextures\CommandButtons\BTNTomeOfRetraining.blp]],
 ['捣蛋盲盒']=[[ReplaceableTextures\CommandButtons\BTNChestOfGold.blp]]}
function V.new(parent,send)
 local view=Cards.new(parent,send,function()end,{role='hex-choice',required=true,
  offer=function(s)return R.kind_offer(s,'hex')end,action='choose_hex',
  body_inset=14,body_wrap_scale=1.25,
  art=function(_,d,id)return d.art or ICONS[id] or [[ReplaceableTextures\CommandButtons\BTNTomeOfRetraining.blp]]end})
 for _,card in ipairs(view.cards) do card.role='hex-option' end
 view.refresh.on_button_clicked=function()
  local s=game.player.self.thief;local q=R.kind_offer(s,'hex')
  if R.active(s) and q and q.id==view.token and s.hex_refreshes>0 and os.clock()>=view.pending_until then
   view.pending_until=os.clock()+.6;send('reroll',view.token)
  end
 end
 return view
end
return V
