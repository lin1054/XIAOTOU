-- 自定义商品覆盖原生命令栏；空格同时关闭底层原生点击，避免隐形按钮。
local V={}
function V.empty(skill)
 return not skill or skill:is_hide() or skill:get_name()=='空白占位技能'
end
function V.sync(btn,unit,skill)
 if btn.slot_type or not btn.native_btn then return end
 local frame=btn.native_btn._id
 if unit and unit:is_type('NPC') and V.empty(skill) then
  -- 原生界面会在选中单位变化时重建按钮，持续同步空格状态。
  japi.FrameShow(frame,false)
  japi.FrameSetEnable(frame,false)
  btn.shop_native_hidden=true
 elseif btn.shop_native_hidden and unit and not V.empty(skill) then
  -- 仅恢复有实际技能的槽；空槽与原生取消命令的重建交还引擎，避免强制激活空命令。
  japi.FrameSetEnable(frame,true)
  japi.FrameShow(frame,true)
  btn.shop_native_hidden=nil
 end
end
function V.allow_empty_cancel(unit,btn,is_select)
 return is_select and unit and not unit:is_type('NPC') and btn.type_name=='技能' and btn.slot_id==4
end
return V
