local C=require('game.map.thief.config')
local R=require('game.map.thief.rules')
local jass=require('jass.common')
local F={}

-- 配方来自配置；只消耗该英雄实际携带的三种材料，不使用地上物品。
function F.try(s,I)
 if s.artifact_fusing or not R.active(s) or not s.hero:is_alive() or s.artifacts.IC22 then return false end
 local result=C.artifacts.IC22
 local recipe=result and result.raw['合成公式']
 if not recipe then return false end
 local materials,used={},{}
 for name in recipe:gsub('|n','\n'):gmatch('[^\r\n]+') do
  local found
  for _,entry in ipairs(s.inventory) do
   if entry.artifact and not used[entry] and C.artifacts[entry.id].name==name and I.owns(s,entry) then found=entry;break end
  end
  if not found then return false end
  used[found]=true;materials[#materials+1]=found
 end
 if #materials~=3 then return false end
 local anchor
 for _,entry in ipairs(materials) do if not entry.physical.thief_extra then anchor=entry.physical;break end end
 if not anchor then return false end
 s.artifact_fusing=true
 local object,detached
 -- 先生成成品，再临时腾出一个材料槽位；发放成功前不销毁材料或修改属性。
 local ok,err=pcall(function()
  object=assert(game.item.new(I.items.IC22),'合成物品构造失败')
  object.thief_state=s;object.thief_equipment_id='IC22'
  assert(object:spawn(s.hero:get_point()) and object.handle,'合成物品生成失败')
  anchor.update_flag=true;detached=true
  jass.UnitRemoveItem(s.hero.handle,anchor.handle)
  jass.UnitAddItem(s.hero.handle,object.handle)
  assert(jass.UnitHasItem(s.hero.handle,object.handle),'合成物品未能进入背包')
  object.owner=s.hero
  jass.SetItemDroppable(object.handle,true)
 end)
 if not ok then
  if object and object.handle then object:remove() end
  if detached then jass.UnitAddItem(s.hero.handle,anchor.handle) end
  anchor.update_flag=nil;s.artifact_fusing=nil
  s.notice='合成未完成，材料保留：'..tostring(err);s.notice_time=s.elapsed
  return false
 end
 -- 从业务背包摘下材料后再销毁，避免原生物品事件重入时重复扣除。
 for i=#s.inventory,1,-1 do if used[s.inventory[i]] then table.remove(s.inventory,i) end end
 for _,entry in ipairs(materials) do
  local d=C.artifacts[entry.id]
  R.apply(s,d.raw['提示扩展'],{lv=1},-entry.level)
  local n=(s.artifacts[entry.id] or 0)-entry.level
  s.artifacts[entry.id]=n>0 and n or nil
  if s.artifact_times then s.artifact_times[d.name]=nil end
  if s.extra_item==entry.physical then s.extra_item=nil end
  entry.physical:remove()
 end
 anchor.update_flag=nil
 s.next_item=s.next_item+1
 local entry={id='IC22',uid=s.next_item,level=1,artifact=true,physical=object,carried=true}
 object.thief_uid=entry.uid;s.inventory[#s.inventory+1]=entry
 s.artifacts.IC22=1;s.artifact_times=s.artifact_times or {};s.artifact_times[result.name]={s.elapsed}
 R.apply(s,result.raw['提示扩展'],{lv=1})
 I.update_item(s,entry)
 s.artifact_fusing=nil
 s.notice='三境已自动合成：'..result.name;s.notice_time=s.elapsed
 game.instance:event_notify('UI飘字',{type='获得神器',text='合成：'..result.name,point=s.hero:get_point(),target=s.hero,player=s.player})
 return true
end
return F
