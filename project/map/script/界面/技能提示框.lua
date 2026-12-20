-- 技能悬停提示：金边半透明底、顶部图标/名称、完整说明自适应高度。
-- tooltip_sections 用于复合天赋；同一提示容器内按原顺序上下排列。
local V={}
local WIDTH,PAD,GAP,FONT,BOTTOM=536,16,18,13,800
local GOLD=[[ReplaceableTextures\TeamColor\TeamColor04.blp]]
local function tokens(text)
 local out,i={},1
 text=tostring(text or ''):gsub('\r',''):gsub('|n','\n')
 while i<=#text do
  local tail=text:sub(i);local code=tail:match('^|[cC]%x%x%x%x%x%x%x%x') or tail:match('^|[rR]')
  if code then out[#out+1]={text=code,width=0};i=i+#code
  elseif tail:sub(1,2)=='||' then out[#out+1]={text='||',cp=124,width=1.4};i=i+2
  else
   local cp=utf8.codepoint(text,i);local nexti=utf8.offset(text,2,i) or #text+1
   out[#out+1]={text=text:sub(i,nexti-1),cp=cp,width=cp==10 and 0 or cp<128 and (cp==32 and .6 or 1.4) or 2};i=nexti
  end
 end
 return out
end
function V.wrap(text,cells)
 local list=tokens(text);local lines,line,width={},'',0
 local function closing(cp) return cp and ('，。；：、！？）》】'):find(utf8.char(cp),1,true) end
 for index,token in ipairs(list) do
  if token.cp==10 then lines[#lines+1]=line;line='';width=0
  elseif not token.cp then line=line..token.text
  else
   local reserve=0;local j=index+1
   while list[j] and not list[j].cp do j=j+1 end
   if list[j] and closing(list[j].cp) then reserve=list[j].width end
   if token.text:match('^%d$') or (token.text=='+' or token.text=='-') and list[j] and list[j].text:match('^%d$') then
    local run=0
    while list[j] do
     local nexttoken=list[j]
     if nexttoken.cp then
      if not nexttoken.text:match('^[%d%.%%]$') and nexttoken.text~='万' and nexttoken.text~='亿' then break end
      run=run+nexttoken.width
     end
     j=j+1
    end
    if list[j] and closing(list[j].cp) then run=run+list[j].width end
    if token.width+run<=cells then reserve=math.max(reserve,run) end
   end
   if width+token.width+reserve>cells and width>0 then lines[#lines+1]=line;line='';width=0 end
   line=line..token.text;width=width+token.width
  end
 end
 if line~='' or #lines==0 then lines[#lines+1]=line end
 return lines
end
local function panel(parent,x,y,w,h,image)
 return class.panel:builder{parent=parent,x=x,y=y,w=w,h=h,normal_image=image or '',is_show=true}
end
local function text(parent,x,y,w,size)
 return class.text:builder{parent=parent,x=x,y=y,w=w,h=1,text='',font_size=size,font_path=[[resource\fonts.ttf]],align='auto_newline',shadow=true,is_show=true}
end
local function card(parent)
 local p=panel(parent,0,0,WIDTH,152,[[UI\new\black_alpha.tga]])
 p.edges={panel(p,0,0,WIDTH,2,GOLD),panel(p,0,150,WIDTH,2,GOLD),panel(p,0,2,2,148,GOLD),panel(p,WIDTH-2,2,2,148,GOLD)}
 p.icon=panel(p,PAD,PAD,56,56)
 p.icon_mask=panel(p,PAD-4,PAD-4,64,64);p.icon_mask:hide()
 p.title=text(p,84,PAD,WIDTH-84-PAD,15)
 p.tip=text(p,PAD,84,WIDTH-PAD*2,FONT)
 p.enhancements=text(p,PAD,84,WIDTH-PAD*2,10);p.enhancements:hide()
 return p
end
local function value(skill,method,key)
 if type(skill[method])=='function' then return skill[method](skill) end
 return skill[key]
end
local function sections(skill)
 if type(skill.tooltip_sections)=='table' and #skill.tooltip_sections>0 then return skill.tooltip_sections end
 local title=value(skill,'get_title','title') or ''
 local tip=value(skill,'get_tip','tip') or ''
 local art=value(skill,'get_art','art') or ''
 local meta={};local book=skill.skill_book_target
 if book then art=value(book,'get_art','art') or art;meta[#meta+1]='|cff2adfec技能书|r' end
 local cost=value(skill,'get_cost','cost');local cool=value(skill,'get_max_cast_cd','cool')
 if type(cost)=='number' and cost>0 and not book then meta[#meta+1]='|cff5cd6d6魔法消耗 '..cost..'|r' end
 if skill['目标类型'] and skill['目标类型']~='' then meta[#meta+1]='|cffd6be5c'..skill['目标类型']..'|r' end
 local subtitle=skill.sub_title or skill.item and (skill.item.filter_type or '无分类')
 if subtitle and subtitle~='' then meta[#meta+1]=subtitle end
 if type(skill.point)=='number' and skill.point>0 then meta[#meta+1]='|cff8dd65c触发几率 '..skill.point..'%|r' end
 if type(cool)=='number' and cool>0 then meta[#meta+1]='|cff8dd65c冷却时间 '..cool..' 秒|r' end
 local body_tip=tip
 if #meta>0 then tip=tip..(tip~='' and '|n|n' or '')..table.concat(meta,'|n') end
 return {{title=title,tip=tip,body_tip=body_tip,metadata=meta,art=art,icon_mask=skill.icon_mask}}
end
local function set_object(self,parent,skill,anchor)
 self.hover_context={parent=parent,skill=skill,anchor=anchor}
 local data=sections(skill);self.cards=self.cards or {}
 local y=0
 for i,d in ipairs(data) do
  local p=self.cards[i]
  if not p then p=card(self);self.cards[i]=p end
  local title=V.wrap(d.title or '',math.floor(p.title.w/15))
  p.title:set_control_size(p.title.w,#title*30);p.title:set_text(table.concat(title,'|n'))
  p.icon:set_normal_image(d.art or '')
  if d.icon_mask and d.icon_mask~='' then p.icon_mask:set_normal_image(d.icon_mask);p.icon_mask:show() else p.icon_mask:hide() end
  local tip=d.tip or ''
  if d.numeric_color and not tip:find('|[cC]%x%x%x%x%x%x%x%x') then tip=tip:gsub('(%d+%.?%d*%%?)','|cff76ef52%1|r') end
  local extra='';local divider=tip:find('|n|n|cff40ffd0[强化效果]|r|n',1,true)
  if divider then extra=tip:sub(divider+4);tip=tip:sub(1,divider-1) end
  local top=PAD+math.max(56,p.title.h)+12
  local font,small=FONT,10
  local lines,extra_lines,h
  local function layout()
   lines=V.wrap(tip,math.floor(p.tip.w/font))
   extra_lines=extra~='' and V.wrap(extra,math.floor(p.enhancements.w/small)) or {}
   h=top+#lines*font*2+(#extra_lines>0 and 14+#extra_lines*small*2 or 0)+PAD
  end
  layout()
  while h>BOTTOM and (font>10 or small>9) do
   if font>10 then font=font-1 else small=small-1 end
   layout()
  end
  p.tip:set_font_size(font,[[resource\fonts.ttf]])
  p.tip:set_position(PAD,top);p.tip:set_control_size(WIDTH-PAD*2,#lines*font*2)
  p.tip:set_text(table.concat(lines,'|n'))
  p.enhancements:set_text(table.concat(extra_lines,'|n'))
  if #extra_lines>0 then
   p.enhancements:set_font_size(small,[[resource\fonts.ttf]])
   p.enhancements:set_position(PAD,top+p.tip.h+14)
   p.enhancements:set_control_size(WIDTH-PAD*2,#extra_lines*small*2);p.enhancements:show()
  else p.enhancements:hide() end
  p:set_control_size(WIDTH,h);p:set_position(0,y);p:show()
  p.edges[2]:set_position(0,h-2);p.edges[3]:set_control_size(2,h-4)
  p.edges[4]:set_control_size(2,h-4)
  y=y+h+GAP
 end
 for i=#data+1,#self.cards do self.cards[i]:hide() end
 self:set_control_size(WIDTH,y-GAP)
 if parent and anchor then parent:set_tooltip_follow(self,anchor)
 else self:set_real_position(1920-WIDTH-12,math.max(0,BOTTOM-self.h)) end
 self:show()
 if skill.dynamic_tooltip and not self.refresh_timer then
  self.refresh_timer=ui.loop(200,function(timer)
   local context=self.hover_context
   if self.is_show==false or self.removed or not context or not context.skill.dynamic_tooltip then
    timer:remove();self.refresh_timer=nil;return
   end
   local current=context.skill
   if current.removed or current.owner and current.owner.removed or context.parent and context.parent.removed then
    self:hide();timer:remove();self.refresh_timer=nil;self.hover_context=nil;return
   end
   set_object(self,context.parent,current,context.anchor)
  end)
 end
end
function V.definition()
 return {normal_image='',_type='',w=WIDTH,h=152,alpha=1,set_object=set_object}
end
-- 通用卡片与原神器提示共用原始说明，避免复制或改写技能数据。
V.sections=sections
return V
