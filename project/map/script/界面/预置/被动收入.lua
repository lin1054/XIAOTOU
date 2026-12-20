-- 只展示已结算的被动收入，不在本地UI中发放资源。
local function format(n)
 if n>=1e8 then return string.format('%.2f亿',n/1e8) end
 if n>=1e4 then return string.format('%.2f万',n/1e4) end
 return string.format('%.12g',n)
end
game.instance:event_path('界面\\预置\\被动收入.lua')('小偷-被动收入飘字')(function(_,data)
 local shop=data.shop
 if data.player~=game.player.self or not shop or shop.removed or not shop:is_alive() then return end
 local parts={}
 if (data.gold or 0)>0 then parts[#parts+1]='|cffffd878+'..format(data.gold)..' 金币|r' end
 if (data.lumber or 0)>0 then parts[#parts+1]='|cff7feb89+'..format(data.lumber)..' 木材|r' end
 if #parts==0 then return end
 local label=class.text:builder({parent=game.float_font_parent,w=260,h=60,font_size=16,
  font_path=[[resource\fonts.ttf]],text=table.concat(parts,'|n'),align='center',shadow=true,is_show=true})
 label.offect_x=48;label.offect_y=-20
 label:bind_unit_overhead(shop,'top');label:update_world_position()
 local animation,expiry,closed,elapsed=nil,nil,false,0
 local function cleanup()
  if closed then return end;closed=true
  if animation then animation:remove() end;if expiry then expiry:remove() end
  if label._id then label:unbind_world();label:destroy() end
 end
 animation=ui.loop(16,function(timer)
  local s=data.player.thief
  if not label._id or shop.removed or not shop:is_alive() or s and s.status~='playing' then cleanup();return end
  elapsed=math.min(1500,elapsed+timer.interval)
  label.offect_y=-20-72*elapsed/1500
  label:set_alpha(1-math.max(0,(elapsed/1500-.65)/.35));label:update_world_position()
  if elapsed>=1500 then cleanup() end
 end)
 expiry=ui.wait(1500,cleanup)
end)
