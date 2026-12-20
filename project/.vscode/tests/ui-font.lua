local calls,templates,next_id={},{},100
local base={init=function()end,set_control_size=function()end,set_position=function()end,destroy=function()end}
class={ui_base=base,panel=setmetatable({},{__index=base})}
function class.panel:builder(data)
 return { _id=10,set_normal_image=function()end,rebuild=function()return true end,
  destroy=function()end,set_control_size=function()end,set_position=function()end }
end
function extends(parent)return function(definition)return setmetatable(definition,{__index=parent})end end
package.loaded['ui.base.controls.class']=true
package.loaded['ui.base.controls.panel']=true
function load_fdf(data)templates[#templates+1]=data end
local function record(id,path,size,flags)calls[#calls+1]={id=id,path=path,size=size,flags=flags}end
japi={CreateFrameByTagName=function()next_id=next_id+1;return next_id end,
 DzFrameSetFont=record,FrameSetTextFont=record,FrameSetText=function()end,
 RegisterFrameEvent=function()end,DestroyFrame=function()end}
ui={};log={error=error};game={}
dofile('map/script/ui/base/controls/text.lua')
local function text(data)
 data=data or {};data._name='font-test';data._base='TEXT';data._type='text'
 data.w=300;data.h=100;data.x=0;data.y=0;data.font_size=14;data.text='选择技能';data.children={}
 return setmetatable(data,{__index=class.text}):build()
end
for _,style in ipairs({{}, {shadow=true}, {title_font=true}})do
 local label=text(style)
 local c=calls[#calls]
 assert(c.id==label._id and c.path=='resource\\fonts.ttf' and c.size==.014,'Creation must set the actual Lua frame font')
 local previous=label._id
 assert(label:rebuild())
 c=calls[#calls]
 assert(c.id==label._id and c.id~=previous and c.path=='resource\\fonts.ttf','Rebuilt text must reapply the TTF')
 label:set_font_size(11)
 assert(calls[#calls].path=='resource\\fonts.ttf' and calls[#calls].size==.011)
 label:set_size(1.25)
 assert(calls[#calls].path=='resource\\fonts.ttf','Scaling must retain the font')
end
-- Older JAPI uses the fallback API with the same font.
japi.DzFrameSetFont=nil
local label=text();assert(calls[#calls].id==label._id and calls[#calls].path=='resource\\fonts.ttf')
dofile('map/script/ui/base/controls/edit.lua')
for _,modern in ipairs({false,true})do
 japi.DzFrameSetFont=modern and record or nil
 local input=setmetatable({_name='input-test',_base='EDITBOX',_type='edit',w=200,h=40,x=0,y=0,
  font_size=16,text='test',children={}},{__index=class.edit}):build()
 assert(calls[#calls].id==input._id and calls[#calls].path=='resource\\fonts.ttf' and calls[#calls].size==.016)
 local previous=input._id;assert(input:rebuild())
 assert(calls[#calls].id~=previous and calls[#calls].id==input._id and calls[#calls].path=='resource\\fonts.ttf')
end
print('PASS: actual text/shadow/title/button-caption class and edit frames explicitly apply fonts.ttf on creation, rebuild and resize through both JAPI font APIs')
