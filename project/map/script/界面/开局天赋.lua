-- 独立开局二选一：参考工程“多选一.lua”的双卡、顶部图标、标题和完整效果说明。
local C=require('game.map.thief.config')
local client=require('ui.client.util')
local wrap=require('界面.成长选择').wrap
local GOLD=[[ReplaceableTextures\TeamColor\TeamColor04.blp]]
local BLACK=[[core\黑.blp]]
local root,cards,receipt,receipt_text
local observed,elapsed,pending_until,receipt_left=nil,0,0,0
local function panel(parent,x,y,w,h,image)
 return class.panel:builder({parent=parent,x=x,y=y,w=w,h=h,normal_image=image or BLACK,is_show=true})
end
local function label(parent,x,y,w,h,value,size,align)
 return class.text:builder({parent=parent,x=x,y=y,w=w,h=h,text=value or '',font_size=size or 18,
  font_path=[[resource\fonts.ttf]],align=align or 'topleft',shadow=true,is_show=true})
end
local function border(parent,w,h)
 panel(parent,0,0,w,3,GOLD);panel(parent,0,h-3,w,3,GOLD)
 panel(parent,0,3,3,h-6,GOLD);panel(parent,w-3,3,3,h-6,GOLD)
end
local function effect_text(value)
 return value:gsub('(%d+%.?%d*%%?)','|cff76ef52%1|r')
end
local function build()
 root=class.button:builder({parent=game.ui_base_parent.l10,x=0,y=0,w=1920,h=1080,
  normal_image=[[UI\new\black_alpha.tga]],is_show=false,message_stop=true,
  on_button_clicked=function() end})
 local body=panel(root,550,155,820,565,'')
 label(body,0,0,820,52,'|cffffd56a选择开局天赋|r',28,'center')
 label(body,0,52,820,30,'难度已确定 · 选择一个天赋后创建英雄',16,'center')
 cards={}
 for i=1,2 do
  local index=i
  local card=class.button:builder({parent=body,x=15+(i-1)*430,y=100,w=360,h=440,
   normal_image=BLACK,is_show=true,message_stop=true,
   on_button_clicked=function()
    local s=game.player.self.thief
    if not s or s.status~='playing' or not game.thief or game.thief.phase~='talent' or s.talent or os.clock()<pending_until then return end
    local offer=s.opening_talent
    if not offer or not offer.options[index] then return end
    pending_until=os.clock()+0.8
    client.send_message({type='小偷初版',func_name='action',params={'choose_talent',offer.token,index}},false)
   end,
   on_button_mouse_enter=function(self) if self.glow then self.glow:show() end end,
   on_button_mouse_leave=function(self) if self.glow then self.glow:hide() end end})
  border(card,360,440)
  panel(card,132,25,96,96,GOLD)
  card.icon=panel(card,135,28,90,90,'')
  card.name=label(card,12,136,336,42,'',16,'center')
  card.description=label(card,24,192,312,192,'',13,'auto_newline')
  label(card,20,398,320,30,'|cffffd56a点击卡片选择|r',18,'center')
  card.glow=panel(card,0,0,360,440,[[UI\image\高亮图层.tga]])
  card.glow:hide()
  cards[i]=card
 end
 receipt=panel(game.ui_base_parent.l10,660,175,600,115)
 border(receipt,600,115)
 label(receipt,18,12,564,32,'|cffffd56a开局天赋已选定|r',23,'center')
 receipt_text=label(receipt,18,58,564,40,'',20,'center')
 receipt:hide()
end
local function update()
 if not root then return end
 local s=game.player.self.thief
 if not s or s.status~='playing' then root:hide();receipt:hide();return end
 if s~=observed then observed=s;elapsed=0;pending_until=0;receipt_left=0 end
 if game.thief and game.thief.phase=='talent' and not s.talent and s.opening_talent then
  root:show();receipt:hide()
  elapsed=math.min(250,elapsed+50);root:set_alpha(elapsed/250)
  for i,card in ipairs(cards) do
   local d=C.talents[s.opening_talent.options[i]]
   card.icon:set_normal_image(d.art)
   card.name:set_text('[天赋]'..d.name)
   -- 先对原文换行再染色，避免把 |c...|r 颜色标记算入文本宽度。
   local text=d.text:gsub('\r',''):gsub('|n','\n')
   card.description:set_text(effect_text(table.concat(wrap(text,math.floor(card.description.w/card.description.font_size)),'|n')))
  end
 else
  root:hide()
  if receipt_left>0 then
   receipt_left=math.max(0,receipt_left-50)
   receipt:set_alpha(math.min(1,receipt_left/400));receipt:show()
  else receipt:hide() end
 end
end
game.instance:event_path('opening-talent-success-ui')('小偷-天赋选择成功')(function(_,player,results)
 if player~=game.player.self then return end
 local names={}
 for _,id in ipairs(results) do names[#names+1]=C.talents[id].name end
 if receipt_text then receipt_text:set_text('|cff76ef52'..table.concat(names,'、')..'|r') end
 receipt_left=2400
end)
game.wait(0,function() build();update();ui.loop(50,update) end)
