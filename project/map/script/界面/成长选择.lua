-- 成长候选只负责本地展示，选择仍携带队列token交给原有同步逻辑。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local Description=require 'game.map.thief.description'
local V={}
local BLACK=[[core\黑.blp]]
local GOLD=[[ReplaceableTextures\TeamColor\TeamColor04.blp]]
local QUALITY_BORDERS={[[UI\thief\quality-1.tga]],[[UI\thief\quality-2.tga]],[[UI\thief\quality-3.tga]]}
local titles={skill='普通技能',auxiliary='辅助技能',enhancement='专属强化',upgrade='普通强化',rare='超稀有属性',evolution='英雄进化',hex='符文',chest='伐木宝箱',reward_chest='宝箱奖励'}
local function panel(parent,x,y,w,h,image)
 return class.panel:builder{parent=parent,x=x,y=y,w=w,h=h,normal_image=image or BLACK,is_show=true}
end
local function label(parent,x,y,w,h,value,size,align)
 return class.text:builder{parent=parent,x=x,y=y,w=w,h=h,text=value or '',font_size=size or 12,align=align or 'topleft',shadow=true,is_show=true}
end
local function button(parent,x,y,w,h,value,fn)
 return class.button:builder{parent=parent,x=x,y=y,w=w,h=h,normal_image=[[uicustom\通用按钮6.tga]],
  message_stop=true,is_show=true,caption={type='text',x=4,y=0,w=w-8,h=h,text=value,font_size=12,align='center'},on_button_clicked=fn}
end
function V.description(s,d,kind)
 return kind=='enhancement' and Description.enhancement(s,d) or Description.render(s,d)
end
function V.highlight(str)
 -- 在纯文本分页之后染色，颜色代码不参与宽度计算，也不会被换行截断。
 return Description.highlight(str)
end
function V.wrap(str,cells)
 local lines,line,width={},'',0
 local chars={};for _,cp in utf8.codes(str) do chars[#chars+1]=cp end
 local function cost(cp)
  return cp<128 and (cp==32 and .6 or 1.4) or 2
 end
 for index,cp in ipairs(chars) do
  local ch=utf8.char(cp)
  if ch=='\n' then lines[#lines+1]=line;line='';width=0
  else
   local advance=cost(cp);local nextcp=chars[index+1]
   local reserve=nextcp and ('，。；：、！？）》】'):find(utf8.char(nextcp),1,true) and cost(nextcp) or 0
   if ch:match('%d') or ((ch=='+' or ch=='-') and nextcp and utf8.char(nextcp):match('%d')) then
    local run,j=0,index+1
    while chars[j] do
     local part=utf8.char(chars[j])
     if not part:match('[%d%.%%]') and part~='万' and part~='亿' then break end
     run=run+cost(chars[j]);j=j+1
    end
    if chars[j] and ('，。；：、！？）》】'):find(utf8.char(chars[j]),1,true) then run=run+cost(chars[j]) end
    if advance+run<=cells then reserve=math.max(reserve,run) end
   end
   if width+advance+reserve>cells and line~='' then lines[#lines+1]=line;line='';width=0 end
   line=line..ch;width=width+advance
  end
 end
 if line~='' or #lines==0 then lines[#lines+1]=line end
 return lines
end
local function pages(str,cells)
 local lines=V.wrap(str,cells);local result={}
 for first=1,#lines,6 do
  local group={};for i=first,math.min(first+5,#lines) do group[#group+1]=lines[i] end
  result[#result+1]=table.concat(group,'|n')
 end
 return result
end
local function border(parent,w,h)
 panel(parent,0,0,w,2,GOLD);panel(parent,0,h-2,w,2,GOLD)
 panel(parent,0,2,2,h-4,GOLD);panel(parent,w-2,2,2,h-4,GOLD)
end
local function scale_card(card,scale)
 if (card.hover_scale or 1)==scale then return end
 local w,h=card.w,card.h
 card:set_relative_size(scale,true)
 card:set_position(card.x-(card.w-w)/2,card.y-(card.h-h)/2)
 card.hover_scale=scale
end
function V.new(parent,send,on_close,options)
 options=options or {}
 local view={cards={},pending_until=0}
 local root=panel(parent,420,188,1080,560)
 root.role=options.role or 'growth-choice';view.panel=root
 border(root,1080,560)
 view.title=label(root,28,18,900,36,'选择成长奖励',22)
 view.subtitle=label(root,28,57,990,26,'',12)
 if not options.required then button(root,1008,18,44,32,'×',function()on_close();view:hide()end) end
 local function choose(index)
  local s=game.player.self.thief;local q=(options.offer or R.growth_offer)(s)
  if not s or not R.active(s) or not q or q.id~=view.token or not q.options[index] or os.clock()<view.pending_until then return end
  view.pending_until=os.clock()+.6
  send(options.action or 'choose',view.token,index)
 end
 local capacity=options.role=='evolution-choice' and 5 or 4
 for i=1,capacity do
  local index=i
  local card=class.button:builder{parent=root,x=24,y=88,w=246,h=412,normal_image=BLACK,
   is_show=false,message_stop=true,on_button_clicked=function()choose(index)end}
  card.edges={panel(card,0,0,246,2,GOLD),panel(card,0,410,246,2,GOLD),panel(card,0,2,2,408,GOLD),panel(card,244,2,2,408,GOLD)}
  card.index=label(card,16,14,45,25,tostring(i),12)
  card.icon=panel(card,91,18,64,64,'')
  card.name=label(card,14,90,218,58,'',14,'center')
  card.kind=label(card,14,150,218,24,'',11,'center')
  card.rule=panel(card,18,180,210,1,GOLD)
  card.body=label(card,18,194,210,142,'',11)
  card.page_label=label(card,73,338,100,24,'',11,'center')
  card.previous=button(card,18,336,42,28,'‹',function()card.page=math.max(1,card.page-1);view:render_page(card)end)
  card.next=button(card,186,336,42,28,'›',function()card.page=math.min(#card.pages,card.page+1);view:render_page(card)end)
  card.confirm=button(card,18,374,210,28,'选择',function()choose(index)end)
  card.on_button_mouse_enter=function()card.hovered=true;scale_card(card,1.04)end
  card.on_button_mouse_leave=function()card.hovered=false;scale_card(card,1)end
  view.cards[i]=card
 end
 label(root,28,522,750,25,'点击卡片确认 · 长说明可翻页 · 选择不暂停战斗',12)
 view.refresh=button(root,800,516,250,30,'刷新候选',function()
  if view.token and os.clock()>=view.pending_until then view.pending_until=os.clock()+.6;send('reroll',view.token)end
 end)
 view.refresh:hide();root:hide()
 function view:render_page(card)
  card.body:set_text(V.highlight(card.pages[card.page] or ''))
  card.page_label:set_text(#card.pages>1 and (card.page..' / '..#card.pages) or '完整说明')
  if #card.pages>1 then card.previous:show();card.next:show() else card.previous:hide();card.next:hide() end
 end
 function view:hide()
  for _,card in ipairs(self.cards) do card.hovered=false;scale_card(card,1) end
  self.panel:hide();self.token=nil;self.offer=nil
 end
 function view:update(s,q)
  self.panel:show();self.token=q.id
  local changed=self.offer~=q.id;self.offer=q.id
  if changed then self.pending_until=0 end
  self.title:set_text('|cffffd878'..(q.skill_session and '技能选择' or ('选择'..(titles[q.kind] or q.kind)))..'|r')
  self.subtitle:set_text(options.subtitle or (q.skill_session and ((q.skill_free_used and '已消耗1次免费次数' or ('已消耗'..(q.skill_cost or 0)..'木材'))..' · 选择1项 · 关闭后可从F继续本次选择') or ('待选 '..R.growth_count(s)..' 次 · 本次选择 1 项')))
  local n=math.min(capacity,#q.options);local w=math.min(320,math.floor((1032-(n-1)*16)/math.max(1,n)))
  local start=(1080-n*w-(n-1)*16)/2
  for i,card in ipairs(self.cards) do
   -- 先恢复基础布局再排版，避免周期刷新时重复放大或积累位置偏移。
   scale_card(card,1)
   local id=q.options[i];local d=id and R.description(s,q.kind,id)
   if changed or not d then card.hovered=false end
   if not d then card:hide() else
    card:show();card:set_position(start+(i-1)*(w+16),88);card:set_control_size(w,412)
    card.edges[1]:set_control_size(w,2);card.edges[2]:set_control_size(w,2);card.edges[4]:set_position(w-2,2)
    local kind=q.kind
    if kind=='skill' and type(id)=='string' then if id:sub(1,1)=='@' then kind='enhancement' elseif id:sub(1,1)=='&' then kind='auxiliary' end end
    local quality=tonumber(q.qualities and q.qualities[i] or d.quality or d.raw and d.raw['品质'])
    local themed=kind=='skill' or kind=='auxiliary' or kind=='enhancement'
    card.quality=themed and (quality or 1) or nil
    card:set_normal_image(BLACK)
    card.index:set_text(tostring(i))
    for _,edge in ipairs(card.edges) do edge:set_normal_image(QUALITY_BORDERS[card.quality] or GOLD) end
    card.rule:set_normal_image(GOLD)
    local art=options.art and options.art(s,d,id) or d.art or d.owner and C.skills[C.skill_names[d.owner]] and C.skills[C.skill_names[d.owner]].art
    card.icon:set_normal_image(art or [[ReplaceableTextures\CommandButtons\BTNSelectHeroOn.blp]])
    card.icon:set_position((w-64)/2,18)
    local display_name=kind=='enhancement' and d.owner and ('（强化）'..d.owner) or d.name
    local names=V.wrap(display_name,math.floor((w-28)/13))
    local name=names[1]..(names[2] and '|n'..names[2] or '')..(#names>2 and '…' or '')
    card.name:set_control_size(w-28,58);card.name:set_text('|cffffd878'..name:gsub('（强化）','|cff40ffd0（强化）|cffffd878')..'|r')
    card.kind:set_control_size(w-28,24);card.kind:set_text(titles[kind] or kind)
    local body_inset=options.body_inset or 18
    local body_width=w-2*body_inset
    card.rule:set_control_size(w-36,1);card.body:set_position(body_inset,194);card.body:set_control_size(body_width,142)
    local content=(#names>2 and display_name..'\n\n' or '')..V.description(s,d,kind)
    local font=content:find('[提升效果]',1,true) and 9 or 11
    if card.body.font_size~=font then card.body:set_font_size(font,[[resource\fonts.ttf]]) end
    local cells=math.floor(body_width/font*(options.body_wrap_scale or 1))
    if q.kind=='reward_chest' and d.skill_level and q.skill_id then content=content:gsub('%[随机已学技能%]',C.skills[q.skill_id].name) end
    if changed or card.content~=content or card.cells~=cells then card.pages=pages(content,cells);card.page=1;card.content=content;card.cells=cells end
    card.next:set_position(w-60,336);card.page_label:set_position((w-100)/2,338)
    card.confirm:set_control_size(w-36,28);card.confirm.caption:set_control_size(w-44,28)
    card.confirm.caption:set_text(os.clock()<self.pending_until and '正在提交…' or '选择此项')
    self:render_page(card)
    if card.hovered then scale_card(card,1.04) end
   end
  end
  if q.kind=='evolution' or q.kind=='hex' then
   self.refresh:show();self.refresh.caption:set_text('刷新候选（余'..(q.kind=='evolution' and s.evolution_refreshes or s.hex_refreshes)..'次）')
  else self.refresh:hide() end
 end
 return view
end
return V
