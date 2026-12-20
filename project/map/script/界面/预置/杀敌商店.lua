-- 只读取同步状态；显示自己的商店倒计时，不在本地修改次数或扣款。
local label,shop
local function clear()
 if label and label._id then label:unbind_world();label:destroy() end
 label,shop=nil,nil
end
local function update()
 local player=game.player.self
 local s=player and player.thief
 local target=s and s.kill_shop_unit
 if not s or s.status~='playing' or not target or target.removed or not target:is_alive() then clear();return end
 if shop~=target then
  clear();shop=target
  label=class.text:builder({parent=game.float_font_parent,w=250,h=48,font_size=16,
   font_path=[[resource\fonts.ttf]],text='',align='center',shadow=true,is_show=true})
  label.offect_x=0;label.offect_y=-36
  label:bind_unit_overhead(shop,'top')
 end
 local text=s.kill_refreshes>0 and ('|cff66ff88免费刷新（'..s.kill_refreshes..'次）|r')
  or ('|cffffdd66免费刷新：'..math.max(0,math.ceil(s.kill_refresh_left))..'秒|r')
 if label.refresh_text~=text then label.refresh_text=text;label:set_text(text) end
 label:update_world_position()
end
ui.loop(200,update)
return {update=update,clear=clear}
