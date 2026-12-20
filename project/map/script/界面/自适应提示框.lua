-- 金色悬停卡片：装备/神器/技能共用只读数据、分页控件和本地刷新计时器。
local Legacy=require '界面.技能提示框'
local Artifact=require '界面.提示框神器数据'
local A={wrap=Legacy.wrap}
local WIDTH,LIMIT,PAD,GAP=620,800,24,12
local GRAY=[[ReplaceableTextures\TeamColor\TeamColor08.blp]]
local GOLD=[[ReplaceableTextures\TeamColor\TeamColor04.blp]]
local HEADER=[[UI\thief\tooltip-gold-header.tga]]
local SECTION=[[UI\thief\tooltip-gold-section.tga]]
local BODY=[[UI\thief\tooltip-gold-body.tga]]
local active_root,keys_registered
local function call(object,method,key,...)
 if not object then return end
 if type(object[method])=='function' then return object[method](object,...) end
 return object[key]
end
local function has_type(types,name)
 if type(types)=='string' then return types==name end
 if type(types)~='table' then return false end
 if types[name] then return true end
 for _,v in ipairs(types) do if v==name then return true end end
 return false
end
function A.is_artifact(object)
 if type(object)~='table' then return false end
 local visited={}
 local function inspect(o)
  if type(o)~='table' or visited[o] then return false end
  visited[o]=true
  if o.tooltip_artifact or o.artifact==true then return true end
  if type(o.name)=='string' and o.name:find('^小偷_神器_') then return true end
  local types=o.item_type or o.data and o.data.item_type
  if has_type(types,'小偷神器') or has_type(types,'神器') then return true end
  if type(o.is_type)=='function' then
   for _,name in ipairs({'小偷神器','神器'}) do
    local ok,result=pcall(o.is_type,o,name)
    if ok and result then return true end
   end
  end
  if o.thief_uid and o.thief_state then
   for _,entry in ipairs(o.thief_state.inventory or {}) do
    if entry.uid==o.thief_uid and entry.artifact then return true end
   end
  end
  return inspect(o.item) or inspect(o.skill)
 end
 return inspect(object)
end
function A.route(object,which)
 local ordinary={skill='adaptive_skill',skill_icon='adaptive_skill',item='adaptive_item',store='adaptive_store'}
 return ordinary[which] or which
end
local function trim(value)
 return tostring(value or ''):gsub('\r',''):gsub('|n','\n'):gsub('^%s+',''):gsub('%s+$','')
end
local function plain(value)
 return tostring(value or ''):gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]','')
end
-- Only detach delimited resource prices; levels, effect values and progress stay
-- in the title. Gameplay titles remain untouched for the native command button.
local function expense(value)
 local value=plain(value);local found=false
 if not value:find('%d') then return false end
 for _,resource in ipairs({'木材','金币','黄金','钻石','杀敌','魔法','法力'}) do
  value=value:gsub(resource,function()found=true;return ''end)
 end
 value=value:gsub('万',''):gsub('亿',''):gsub('／',''):gsub('[%d%.,%s/+-]','')
 return found and value==''
end
local function title_and_cost(title)
 local cost,free
 local function detach(value)
  if not cost and expense(value) then cost=trim(value);return '' end
  if not cost and not free then free=plain(value):match('^免费(%d+)次$');if free then return '' end end
 end
 title=tostring(title or '')
 title=title:gsub('（(.-)）',function(value)return detach(value) or '（'..value..'）'end)
 title=title:gsub('%((.-)%)',function(value)return detach(value) or '('..value..')'end)
 local name,price=title:match('^(.-)%s+%-%s+(.+)$')
 if price then
  local amount,hotkey=price:match('^(.-)(%b())$')
  if not amount then amount,hotkey=price:match('^(.-)(%[[^%]]+%])$') end
  if expense(price) then title=name;cost=cost or trim(price)
  elseif amount and expense(amount) then title=name..hotkey;cost=cost or trim(amount) end
 end
 return trim(title),cost and ('消耗：'..plain(cost)) or free and ('可用免费次数：'..free..'次') or nil
end
local function item_and_level(object)
 local item=object.item or object.type=='item' and object
 local level=item and item._thief_level
 if item and not level and item.thief_state then
  for _,entry in ipairs(item.thief_state.inventory or {}) do
   if entry.physical==item or entry.uid==item.thief_uid then level=entry.level;break end
  end
 end
 local state=object.thief_state
 if not level and state and object.thief_skill_id then
  level=state.skill_levels and state.skill_levels[object.thief_skill_id]
 end
 return item,level or object.tooltip_level or object.level
end
local function category(object,kind,item)
 if object.tooltip_category then return object.tooltip_category end
 if item or kind=='item' then return '装备' end
 if kind=='store' or object.thief_product then return '商店商品' end
 if object.skill_book_target then return '技能书' end
 local name=object.name or ''
 if name:find('^小偷_辅助_') then return '辅助技能' end
 if name:find('^小偷_进化_') then return '进化技能' end
 if name:find('^小偷_天赋') then return '开局天赋' end
 return object.sub_title or '技能'
end
local function add_block(section,title,body,small)
 body=trim(body)
 if body~='' then section.blocks[#section.blocks+1]={title=title,text=body,small=small} end
end
local function store_details(object,section)
 local player=game and game.player and game.player.self
 local owner=object.owner_player
 if player and owner and owner~=player then
  local name=call(owner,'get_name','name') or '其他玩家'
  if type(player.can_control)=='function' and player:can_control(owner) then
   add_block(section,'操作权限','|cff84e2ff['..name..']已共享操作|r');player=owner
  else add_block(section,'操作权限','|cffffce84['..name..']未开启单位共享,无法操作|r') end
 end
 local pay,price=object.pay,object.price
 if type(object.get_pay_price)=='function' then pay,price=object:get_pay_price(player) end
 if pay and type(price)=='number' and price>0 then
  section.cost=section.cost or ('消耗：'..tostring(price)..tostring(pay))
 end
 if type(object.get_sell_require)=='function' then
  local first,second=object:get_sell_require(player)
  local requirement=type(second)=='string' and second or type(first)=='string' and first
  if requirement and requirement~='' then add_block(section,'购买条件',requirement) end
 end
end
function A.sections(object,kind)
 local source=Legacy.sections(object)
 local item,level=item_and_level(object)
 local out={}
 for _,original in ipairs(source) do
  local section={}
  for k,v in pairs(original) do section[k]=v end
  section.category=section.category or category(object,kind,item)
  section.level=section.level or level
  section.quality=section.quality or object.tooltip_quality or object.quality or object.data and object.data.equip_quality
  section.badge=section.badge or object.tooltip_badge
  section.blocks={}
  if item then
   section.title=call(item,'get_title','title') or section.title
   section.tip=call(item,'get_tip','describe') or section.tip
   section.art=call(item,'get_ui_art','art') or section.art
  end
  local cost
  section.title,cost=title_and_cost(section.title)
  section.cost=section.cost or object.tooltip_cost or cost
  if type(section.cost)=='function' then section.cost=section.cost(object) end
  if not section.cost and not object.skill_book_target then
   local mana=call(object,'get_cost','cost')
   if type(mana)=='number' and mana>0 then section.cost='消耗：'..mana..'魔法' end
  end
  local tip=tostring(not item and section.body_tip or section.tip or '')
  if section.numeric_color and not tip:find('|[cC]%x%x%x%x%x%x%x%x') then
   tip=tip:gsub('(%d+%.?%d*%%?)','|cff76ef52%1|r')
  end
  local divider=tip:find('|n|n|cff40ffd0[强化效果]|r|n',1,true)
  local main=divider and tip:sub(1,divider-1) or tip
  local extra=divider and tip:sub(divider+4) or ''
  if item and has_type(item.item_type or item.data and item.data.item_type,'小偷装备') then
   local first,rest=trim(main):match('^(.-)\n(.*)$')
   local attribute=first or main
   if not attribute:find('|[cC]%x%x%x%x%x%x%x%x') then attribute='|cff7eddd5'..attribute..'|r' end
   add_block(section,'基础属性',attribute)
   if rest then add_block(section,'升级与操作',rest) end
  else add_block(section,item and '装备说明' or kind=='store' and '商品说明' or section.category=='信息说明' and '说明' or '技能效果',main) end
  if extra~='' then add_block(section,'强化效果',extra:gsub('^|cff40ffd0%[强化效果%]|r|n',''),true) end
  if not item and section.metadata then
   local metadata={}
   for _,line in ipairs(section.metadata) do
    if plain(line)~=plain(section.category) and not (section.cost and plain(line):find('^魔法消耗 ')) then metadata[#metadata+1]=line end
   end
   if #metadata>0 then add_block(section,'技能信息',table.concat(metadata,'|n')) end
  end
  if item then
   if item.pawnable~=false and type(item.get_sell_price)=='function' then
    local pay,price=item:get_sell_price(game and game.player and game.player.self)
    if type(price)=='number' and price>0 then add_block(section,'出售价格',tostring(pay or '')..' '..price) end
   end
   local cleanup=item._remove_timer or item._life_timer
   if cleanup and type(cleanup.get_remaining)=='function' then
    add_block(section,'剩余时间',string.format('%.1f秒',math.max(0,cleanup:get_remaining()/1000)))
   end
  elseif kind=='store' or object.thief_product then store_details(object,section) end
  section.subtitle=section.subtitle or section.category
  if object.tooltip_technology_id and object.thief_state then
   local info=require('game.map.thief.technology').info(object.thief_state,object.tooltip_technology_id)
   local status=info.status
   section.title=info.name;section.category='科技研究';section.badge='科技';section.level=nil
   section.subtitle='当前等级  '..status.level..' / '..status.cap
   section.cost=not status.complete and ('研究消耗：'..info.cost) or nil
   local access={}
   for _,block in ipairs(section.blocks) do if block.title=='操作权限' then access[#access+1]=block end end
   section.blocks={}
   local effect=info.effect
   if not effect:find('|[cC]%x%x%x%x%x%x%x%x') then effect=effect:gsub('([%+%-]?%d+%.?%d*%%?)','|cff76ef52%1|r') end
   add_block(section,status.complete and '已满级 · 本级效果' or ('下一级提升  Lv.'..(status.level+1)),effect)
   local color=status.available and '|cff76ef52' or status.complete and '|cffffd878' or '|cffff8877'
   local state=color..status.reason..'|r'
   if info.missing_text~='' then state=state..'|n|cffff8877还缺：'..info.missing_text..'|r' end
   add_block(section,'研究状态',state)
   local requirements={}
   if info.requirement then requirements[#requirements+1]=info.requirement end
   if info.prerequisite then requirements[#requirements+1]='前置科技：'..info.prerequisite end
   add_block(section,'解锁条件',table.concat(requirements,'|n'),true)
   if info.note then add_block(section,'说明',info.note,true) end
   for _,block in ipairs(access)do section.blocks[#section.blocks+1]=block end
   section.footer=status.available and '点击研究一级' or nil
  elseif A.is_artifact(object) then Artifact.apply(section,object,kind,item)
  elseif item and section.blocks[1] and section.blocks[1].title=='基础属性' then
   section.attributes=table.remove(section.blocks,1).text
  end
  out[#out+1]=section
 end
 return out
end
local function panel(parent,x,y,w,h,image,alpha)
 return class.panel:builder{parent=parent,x=x,y=y,w=w,h=h,normal_image=image or '',alpha=alpha or 1,is_show=true}
end
local function label(parent,x,y,w,h,size,align)
 return class.text:builder{parent=parent,x=x,y=y,w=w,h=h,text='',font_size=size,
  font_path=[[resource\fonts.ttf]],align=align or 'auto_newline',shadow=true,is_show=true}
end
local function border(parent,inset,image)
 return {panel(parent,inset,inset,1,1,image),panel(parent,inset,inset,1,1,image),
  panel(parent,inset,inset,1,1,image),panel(parent,inset,inset,1,1,image)}
end
local function resize_border(edges,inset,w,h)
 edges[1]:set_position(inset,inset);edges[1]:set_control_size(w-inset*2,1)
 edges[2]:set_position(inset,h-inset-1);edges[2]:set_control_size(w-inset*2,1)
 edges[3]:set_position(inset,inset);edges[3]:set_control_size(1,h-inset*2)
 edges[4]:set_position(w-inset-1,inset);edges[4]:set_control_size(1,h-inset*2)
end
local function make_card(root)
 local p=panel(root,0,0,WIDTH,160,BODY)
 p.header=panel(p,1,1,WIDTH-2,140,HEADER)
 p.edges=border(p,0,GOLD)
 for _,edge in ipairs(p.edges) do edge:set_alpha(.45) end
 p.icon_rim=panel(p,24,20,74,74,GRAY)
 p.icon=panel(p,27,23,68,68)
 p.icon_mask=panel(p,23,19,76,76);p.icon_mask:hide()
 -- level is the framework's numeric draw order, never a child-control slot.
 p.level_label=label(p,27,66,66,24,10,'right')
 p.title=label(p,112,22,390,34,16)
 p.category=label(p,112,62,390,24,10)
 p.cost_label=label(p,112,90,390,24,11);p.cost_label:hide()
 p.badge=label(p,WIDTH-112,24,88,28,11,'right')
 p.attributes=label(p,PAD,112,WIDTH-PAD*2,26,13);p.attributes:hide()
 p.footer_rule=panel(p,PAD,150,WIDTH-PAD*2,1,GOLD,.22);p.footer_rule:hide()
 p.footer=label(p,PAD,162,WIDTH-PAD*2,24,10);p.footer:hide()
 p.rows={}
 return p
end
-- 每行独立恢复当前颜色，跨页时不丢失前一行开启的颜色标记。
local function colored_lines(text,cells)
 local result,active={},''
 for _,line in ipairs(A.wrap(text,cells)) do
  local rendered=active..line
  local i=1
  while i<=#line do
   local at=line:find('|',i,true)
   if not at then break end
   local tail=line:sub(at)
   local color=tail:match('^|[cC]%x%x%x%x%x%x%x%x')
   if tail:sub(1,2)=='||' then i=at+2
   elseif color then active=color;i=at+10
   elseif tail:match('^|[rR]') then active='';i=at+2
   else i=at+1 end
  end
  result[#result+1]=rendered..'|r'
 end
 return result
end
local function layout_section(section,width,font,small)
 local has_art=section.art and section.art~=''
 local title_x=has_art and 112 or PAD
 local title_width=width-title_x-112
 local title=colored_lines(section.title or '',math.floor(title_width/16))
 local subtitle=colored_lines(section.subtitle or section.category or '',math.floor((width-title_x-PAD)/10))
 local subtitle_y=22+#title*32+6
 local cost=section.cost and section.cost~='' and colored_lines(section.cost,math.floor((width-title_x-PAD)/11)) or {}
 local cost_y=subtitle_y+#subtitle*22+6
 local attribute_y=math.max(112,#cost>0 and cost_y+#cost*24+16 or subtitle_y+#subtitle*22+18)
 local attributes=section.attributes and colored_lines(section.attributes,math.floor((width-PAD*2)/font)) or {}
 local header=math.max(112,#cost>0 and cost_y+#cost*24+20 or subtitle_y+#subtitle*22+20)
 if #attributes>0 then header=math.max(header,attribute_y+#attributes*font*2+22)end
 local footer=section.footer and colored_lines(section.footer,math.floor((width-PAD*2)/10)) or {}
 local tail=#footer>0 and 26+#footer*22 or PAD
 local rows={}
 for i,block in ipairs(section.blocks) do
  rows[#rows+1]={role='heading',text='|cffffffff'..block.title..'|r',font=11,height=38}
  local size=block.small and small or font
  local lines=colored_lines(block.text,math.floor((width-PAD*2)/size))
  for n,line in ipairs(lines) do
   rows[#rows+1]={role=block.small and 'enhancement' or 'body',text=line,font=size,
    height=size*2+(n==1 and 10 or 0)+(n==#lines and 12 or 0),inset=n==1 and 10 or 0}
  end
 end
 local height=header+tail
 for _,row in ipairs(rows) do height=height+row.height end
 return {data=section,title=title,subtitle=subtitle,subtitle_y=subtitle_y,cost=cost,cost_y=cost_y,
  attributes=attributes,attribute_y=attribute_y,attribute_font=font,footer=footer,tail=tail,
  header=header,title_x=title_x,title_width=title_width,rows=rows,height=height}
end
local function paginate(data,width)
 local font,small=13,10
 local function layouts()
  local records,total={},0
  for _,section in ipairs(data) do
   local record=layout_section(section,width,font,small);records[#records+1]=record;total=total+record.height
  end
  return records,total+math.max(0,#records-1)*GAP
 end
 local records,total=layouts()
 while total>LIMIT and (font>10 or small>9) do
  if font>10 then font=font-1 else small=small-1 end
  records,total=layouts()
 end
 if total<=LIMIT then return {{fragments=records,height=total}} end
 local capacity=LIMIT-36
 local pages,current={}, {fragments={},height=0}
 local function flush()
  if #current.fragments>0 then pages[#pages+1]=current;current={fragments={},height=0} end
 end
 local function append(record)
  local gap=#current.fragments>0 and GAP or 0
  if current.height+gap+record.height>capacity then flush();gap=0 end
  current.fragments[#current.fragments+1]=record;current.height=current.height+gap+record.height
 end
 for _,record in ipairs(records) do
  if record.height<=capacity then append(record)
  else
   flush()
   local part
   local function fragment()
    part={};for key,value in pairs(record)do part[key]=value end
    part.rows={};part.height=record.header+record.tail;part.continuation=true
   end
   fragment()
   for _,row in ipairs(record.rows) do
    if part.height+row.height>capacity and #part.rows>0 then append(part);flush();fragment() end
    part.rows[#part.rows+1]=row;part.height=part.height+row.height
   end
   append(part)
  end
 end
 flush()
 return pages
end
local function render_card(p,record,width)
 local d=record.data;p.data=d
 p:set_control_size(width,record.height)
 p.header:set_control_size(width-2,record.header-1)
 resize_border(p.edges,0,width,record.height)
 p.title:set_position(record.title_x,22);p.title:set_control_size(record.title_width,#record.title*32)
 p.title:set_text('|cffffffff'..table.concat(record.title,'|n'))
 p.category:set_position(record.title_x,record.subtitle_y)
 p.category:set_control_size(width-record.title_x-PAD,math.max(22,#record.subtitle*22))
 p.category:set_text('|cfff4eed1'..table.concat(record.subtitle,'|n'))
 p.cost_label:set_position(record.title_x,record.cost_y)
 p.cost_label:set_control_size(width-record.title_x-PAD,math.max(1,#record.cost*24))
 if #record.cost>0 then p.cost_label:set_text('|cfff4e58a'..table.concat(record.cost,'|n'));p.cost_label:show()
 else p.cost_label:set_text('');p.cost_label:hide() end
 p.icon:set_normal_image(d.art or '')
 if d.art and d.art~='' then p.icon:show();p.icon_rim:show() else p.icon:hide();p.icon_rim:hide() end
 if d.icon_mask and d.icon_mask~='' then p.icon_mask:set_normal_image(d.icon_mask);p.icon_mask:show() else p.icon_mask:hide() end
 if d.level and d.art and d.art~='' then p.level_label:set_text('|cffffffffLv'..tostring(d.level)..'|r');p.level_label:show() else p.level_label:set_text('');p.level_label:hide() end
 p.badge:set_position(width-112,24);p.badge:set_text('|cfff4e9b7'..tostring(d.badge or d.category or '技能')..'|r')
 p.attributes:set_position(PAD,record.attribute_y)
 p.attributes:set_font_size(record.attribute_font,[[resource\fonts.ttf]])
 p.attributes:set_control_size(width-PAD*2,math.max(1,#record.attributes*record.attribute_font*2))
 if #record.attributes>0 then p.attributes:set_text(table.concat(record.attributes,'|n'));p.attributes:show()
 else p.attributes:set_text('');p.attributes:hide()end
 local y=record.header
 for i,row in ipairs(record.rows) do
  local control=p.rows[i]
  if not control then
   local band=panel(p,1,y,width-2,row.height,SECTION)
   control=label(p,PAD,y,width-PAD*2,row.height,row.font);control.band=band;p.rows[i]=control
  end
  control.role=row.role
  control:set_font_size(row.font,[[resource\fonts.ttf]])
  control:set_position(PAD,y+(row.role=='heading' and 7 or row.inset or 0))
  control:set_control_size(width-PAD*2,row.font*2)
  control:set_text(row.text);control:show()
  if row.role=='heading' then
   control.band:set_position(1,y);control.band:set_control_size(width-2,row.height);control.band:show()
  else control.band:hide()end
  y=y+row.height
 end
 for i=#record.rows+1,#p.rows do local row=p.rows[i];row:set_text('');row:hide();row.band:hide()end
 p.footer_rule:set_position(PAD,y+5);p.footer_rule:set_control_size(width-PAD*2,1)
 p.footer:set_position(PAD,y+16);p.footer:set_control_size(width-PAD*2,math.max(1,#record.footer*22))
 if #record.footer>0 then p.footer:set_text('|cfff2ebcf'..table.concat(record.footer,'|n'));p.footer:show();p.footer_rule:show()
 else p.footer:set_text('');p.footer:hide();p.footer_rule:hide()end
 p:show()
end
local function stop_timer(root)
 if root.refresh_timer then root.refresh_timer:remove();root.refresh_timer=nil end
end
local function hide(root)
 stop_timer(root);root.hover_context=nil;root._current_source=nil;root.page=1
 if active_root==root then active_root=nil end
 if class.panel.hide then class.panel.hide(root) else root.is_show=false end
end
local function render_page(root)
 local page=root.pages[root.page];local width=root.w;local y=0
 root.cards=root.cards or {}
 for i,record in ipairs(page.fragments) do
  local p=root.cards[i]
  if not p then p=make_card(root);root.cards[i]=p end
  render_card(p,record,width);p:set_position(0,y);y=y+record.height+GAP
 end
 for i=#page.fragments+1,#root.cards do root.cards[i]:hide() end
 local footer=#root.pages>1 and 36 or 0
 root:set_control_size(width,page.height+footer)
 root.page_label=root.page_label or label(root,PAD,0,width-PAD*2,28,10,'center')
 root.page_label:set_position(PAD,page.height+4);root.page_label:set_control_size(width-PAD*2,28)
 if footer>0 then root.page_label:set_text('|cffbfc5cb'..root.page..' / '..#root.pages..'  ·  PageUp / PageDown 翻页|r');root.page_label:show() else root.page_label:set_text('');root.page_label:hide() end
 local context=root.hover_context
 if context and context.parent and context.anchor then context.parent:set_tooltip_follow(root,context.anchor)
 else root:set_real_position(1920-width-12,math.max(0,LIMIT-root.h)) end
 root:show();active_root=root
end
local function set_page(root,index)
 if not root.pages then return end
 root.page=math.max(1,math.min(#root.pages,index));render_page(root)
end
local function set_object(root,parent,object,anchor)
 local kind=root.adaptive_kind or 'skill'
 if root._current_source~=object then root.page=1;root._current_source=object end
 root.hover_context={parent=parent,skill=object,anchor=anchor}
 local width=math.max(360,math.min(640,tonumber(object.tooltip_width) or WIDTH))
 root.w=width
 local data=A.sections(object,kind)
 root.pages=paginate(data,width)
 root.page=math.max(1,math.min(#root.pages,root.page or 1))
 render_page(root)
 local dynamic=object.dynamic_tooltip or kind=='item' or kind=='store' or object.item~=nil
 for _,section in ipairs(data) do if section.cost then dynamic=true;break end end
 if not dynamic then stop_timer(root)
 elseif not root.refresh_timer then
  root.refresh_timer=ui.loop(200,function(timer)
   local context=root.hover_context
   local current=context and context.skill
   if root.is_show==false or root.removed or not current then stop_timer(root);return end
   if current.removed or current.item and current.item.removed or current.owner and current.owner.removed or context.parent and context.parent.removed then
    root:hide();return
   end
   set_object(root,context.parent,current,context.anchor)
  end)
 end
 return true
end
function A.definition(kind)
 if not keys_registered and ui and type(ui.register_event)=='function' then
  keys_registered=true
  ui.register_event{on_key_down=function(key)
   local root=active_root
   if not root or root.is_show==false or root.removed or not root.pages or #root.pages<2 or key~=33 and key~=34 then return end
   local japi=require 'jass.japi'
   if japi.GetChatState and japi.GetChatState() or japi.IsWindowActive and not japi.IsWindowActive() then return end
   root:set_page(root.page+(key==33 and -1 or 1))
   return true
  end}
 end
 return {normal_image='',_type='',w=WIDTH,h=160,alpha=1,adaptive_kind=kind or 'skill',
  set_object=set_object,set_page=set_page,hide=hide}
end
return A
