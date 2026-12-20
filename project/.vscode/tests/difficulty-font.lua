-- Feed production difficulty text specifications through the real text class.
-- Checking the actual JAPI calls catches a font_path override that silently
-- replaces the framework's otherwise-correct default.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local C=require('game.map.thief.config')
local labels={}
local methods={show=function(s)s.shown=true end,hide=function(s)s.shown=false end,
 set_text=function(s,value)s.text=value end,set_normal_image=function(s,art)s.normal_image=art end}
local function frame(_,data)return setmetatable(data,{__index=methods})end
class={panel={builder=frame},button={builder=frame},text={builder=function(_,data)
 local label=frame(nil,data);labels[#labels+1]=label;return label
end}}
local p={};local s={status='playing',player=p};p.thief=s
game={player={self=p},ui_base_parent={l10={}}}
local view=require('界面.难度选择').new(game.ui_base_parent.l10,function()end)
view:update(s,{phase='mode',states={s},mode_left=C.flow.match.mode_seconds})
assert(#labels>30,'Production difficulty labels were not collected')
local critical={view.permission,view.detail_title,view.confirm.caption,
 view.metric_values[1],view.metric_labels[1],view.mechanic_status[1]}
for _,label in ipairs(critical)do
 local found=false;for _,candidate in ipairs(labels)do if candidate==label then found=true;break end end
 assert(found,'Right-side detail/confirm label missing from native font verification')
end

local calls,next_id={},100
local base={init=function()end,set_control_size=function()end,set_position=function()end,destroy=function()end}
class={ui_base=base,panel=setmetatable({},{__index=base})}
function class.panel:builder()
 return {_id=10,set_normal_image=function()end,rebuild=function()return true end,
  destroy=function()end,set_control_size=function()end,set_position=function()end}
end
function extends(parent)return function(definition)return setmetatable(definition,{__index=parent})end end
package.loaded['ui.base.controls.class']=true;package.loaded['ui.base.controls.panel']=true
function load_fdf()end
local function record(api,id,path,size)calls[#calls+1]={api=api,id=id,path=path,size=size}end
local function modern(id,path,size)record('DzFrameSetFont',id,path,size)end
local function fallback(id,path,size)record('FrameSetTextFont',id,path,size)end
japi={CreateFrameByTagName=function()next_id=next_id+1;return next_id end,
 FrameSetTextFont=fallback,FrameSetText=function()end,RegisterFrameEvent=function()end,DestroyFrame=function()end}
ui={};log={error=error}
dofile('map/script/ui/base/controls/text.lua')
for _,use_modern in ipairs({true,false})do
 japi.DzFrameSetFont=use_modern and modern or nil
 for i,spec in ipairs(labels)do
  local data={_name='difficulty-font-'..i,_base='TEXT',_type='text',children={}}
  for _,key in ipairs({'x','y','w','h','text','font_size','font_path','shadow','align'})do data[key]=spec[key] end
  local actual=setmetatable(data,{__index=class.text}):build()
  local c=assert(calls[#calls])
  assert(c.id==actual._id and c.path==[[resource\fonts.ttf]],'Wrong effective difficulty font: '..tostring(c.path))
  assert(c.api==(use_modern and 'DzFrameSetFont' or 'FrameSetTextFont'),'Expected native font API was not called')
  assert(c.size==math.floor(.5+spec.font_size)/1000,'Production difficulty font size was not applied')
  if spec==view.detail_title or spec==view.confirm.caption then
   local old=actual._id;assert(actual:rebuild());c=calls[#calls]
   assert(c.id==actual._id and c.id~=old and c.path==[[resource\fonts.ttf]],'Rebuilt detail/confirm must retain bundled TTF')
  end
 end
end
print(('PASS: %d production difficulty labels, including detail and confirm, apply bundled TTF through both native font APIs and rebuild'):format(#labels))
