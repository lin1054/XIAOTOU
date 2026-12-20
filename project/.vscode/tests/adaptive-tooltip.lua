-- Real match descriptions with lightweight UI frames; run from the project root.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.play(M)
local s,C,I=M.states[1],M.config,M.interaction
local Description=require 'game.map.thief.description'
-- Use the real framework sorter, including the parent descriptor inspected by
-- text.build. Lightweight frame stubs previously missed reserved-field clashes.
local saved_class,saved_extends=class,extends
local class_module='ui.base.controls.class'
local saved_class_module=package.loaded[class_module]
class={ui_base={}}
extends=function()return function(definition)return definition end end
package.loaded[class_module]=true
dofile('map/script/ui/base/controls/panel.lua')
local framework_sort=level_sortpairs
class,extends=saved_class,saved_extends
package.loaded[class_module]=saved_class_module
local timers,frames,key_events={},{},{}
ui={loop=function(ms,fn)
 local t={interval=ms,fn=fn,remove=function(self)self.removed=true end}
 timers[#timers+1]=t;return t
end,register_event=function(events)key_events[#key_events+1]=events end,
is_holding=function()return false end,is_chat_open=function()return false end,
is_window_active=function()return true end}
local function plain(text)
 return tostring(text or ''):gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]',''):gsub('|n','\n')
end
local function compact(text)return plain(text):gsub('%s','') end
local function contains_lines(rendered,source,message)
 rendered=compact(rendered)
 for line in plain(source):gmatch('[^\n]+')do
  local expected=compact(line):gsub('%[强化效果%]','强化效果')
  assert(rendered:find(expected,1,true),message..': '..expected)
 end
end
local methods={
 show=function(f)f.shown=true;f.is_show=true end,
 hide=function(f)f.shown=false;f.is_show=false end,
 set_text=function(f,v)f.text=v end,
 get_text=function(f)return f.text end,
 set_normal_image=function(f,v)f.normal_image=v end,
 set_alpha=function(f,v)f.alpha=v end,
 set_font_size=function(f,v,p)f.font_size=v;f.font_path=p end,
 set_color=function(f,...)f.color={...}end,
 set_align=function(f,v)f.align=v end,
 set_position=function(f,x,y)f.x,f.y=x,y end,
 set_real_position=function(f,x,y)f.x,f.y=x,y end,
 get_real_position=function(f)return f.x or 0,f.y or 0 end,
 set_control_size=function(f,w,h)f.w,f.h=w,h end,
 set_width=function(f,w)f.w=w end,set_height=function(f,h)f.h=h end,
 get_width=function(f)return f.w or 0 end,
 get_height=function(f)
  local _,n=plain(f.text):gsub('\n','');return (n+1)*(f.font_size or 13)*2
 end,
 set_level=function(f,v)f.control_level=v end,
 destroy=function(f)f.removed=true;f:hide()end,
 set_tooltip_follow=function(f,target,anchor)
  f.followed,f.anchor=target,anchor;target.x,target.y=1920-target.w,math.max(0,800-target.h)
 end,
}
local function builder(_,data)
 for _ in framework_sort(data) do end
 local f=setmetatable(data,{__index=methods})
 f.children={};if data.parent then data.parent.children[#data.parent.children+1]=f end
 for key,value in pairs(data)do
  if type(value)=='table'and value.type and not value._id and key~='parent'then
   value.parent=f;f[key]=builder(nil,value)
  end
 end
 frames[#frames+1]=f;return f
end
class={panel={builder=builder,hide=methods.hide},text={builder=builder},button={builder=builder},texture={builder=builder},ui_base=methods}
local function visible(f)
 if f.is_show==false or f.removed then return false end
 return not f.parent or visible(f.parent)
end
local function shown_text(root)
 local out={}
 local function visit(f)
  if not visible(f)then return end
  if type(f.text)=='string'then out[#out+1]=f.text end
  for _,child in ipairs(f.children or {})do visit(child)end
 end
 visit(root);return table.concat(out,'|n')
end
local function adapt(skill)
 if not skill.get_title then function skill:get_title()return self.title or self.name or '' end end
 if not skill.get_art then function skill:get_art()return self.art or '' end end
 if not skill.get_tip then function skill:get_tip()return self.tip or self.describe or '' end end
 if not skill.get_name then function skill:get_name()return self.name or '' end end
 if not skill.get_cost then function skill:get_cost()return self.cost or 0 end end
 if not skill.get_max_cast_cd then function skill:get_max_cast_cd()return self.cool or 0 end end
 return skill
end
local function bounds(root)
 assert(root.h>0 and root.h<=800,'Tooltip page exceeds 800px: '..tostring(root.h))
 assert(root.w>0 and root.w<=800,'Tooltip must fit the game viewport')
 local previous=0
 for _,card in ipairs(root.cards or {})do if visible(card)then
  assert(card.y>=previous and card.y+card.h<=root.h+.01,'Visible cards overlap or leave the root bounds')
  previous=card.y+card.h
  for _,row in ipairs(card.rows or {})do if visible(row)then
   assert(row.y>=0 and row.y+row.h<=card.h+.01,'A body row leaves its card')
   assert((row.font_size or 13)>=9,'Descriptions cannot become unreadably small')
  end end
 end end
end
local function all_pages(root,body_only)
 local out={};local n=#(root.pages or {})
 if n==0 then n=1 end
 for page=1,n do
  if root.set_page then root:set_page(page)end
  bounds(root)
  if body_only then
   for _,card in ipairs(root.cards or {})do if visible(card)then
    for _,row in ipairs(card.rows or {})do if visible(row)then out[#out+1]=row.text or ''end end
   end end
  else out[#out+1]=shown_text(root)end
 end
 if root.set_page then root:set_page(1)end
 return table.concat(out,'|n')
end
local A=require '界面.自适应提示框'
local root=class.panel:builder(A.definition('skill'))

-- Costs use their own field below the title; names, levels and shortcuts survive.
local paid=adapt{title='技能选择（220木材）[F]',tip='免费次数：0|n本次消耗：220木材。',art='choice.blp'}
root:set_object(nil,paid)
local priced=root.cards[1]
assert(plain(priced.title.text)=='技能选择[F]' and plain(priced.cost_label.text)=='消耗：220木材')
assert(visible(priced.cost_label) and priced.cost_label.y>=priced.title.y+priced.title.h)
assert(priced.cost_label.y>=priced.category.y+priced.category.h,'Cost occupies its own row below the header subtitle')
assert(priced.header.normal_image==[[UI\thief\tooltip-gold-header.tga]]and root.w==620,'All cards use the reference gold theme and width')
local cost_timer=assert(root.refresh_timer,'A priced tooltip refreshes while its cost changes')
local cost_frames=#frames
paid.title='技能选择（440木材）[F]';cost_timer.fn(cost_timer)
assert(plain(priced.cost_label.text)=='消耗：440木材' and not priced.title.text:find('木材',1,true))
paid.title='技能选择（免费3次）[F]';cost_timer.fn(cost_timer)
assert(plain(priced.cost_label.text)=='可用免费次数：3次' and plain(priced.title.text)=='技能选择[F]')
paid.title='技能选择（选择中）[F]';cost_timer.fn(cost_timer)
assert(not visible(priced.cost_label) and priced.cost_label.text=='' and not root.refresh_timer,'Paid/free to pending clears cost and its timer')
assert(priced.title.text:find('选择中',1,true) and #frames==cost_frames,'Cost changes preserve state and reuse controls')
root:set_object(nil,adapt{title='强化 3/12 - 100金币／2钻石',tip='升级效果',art='research.blp'})
assert(plain(priced.title.text)=='强化 3/12' and plain(priced.cost_label.text)=='消耗：100金币／2钻石','Multi-resource prices are detached without changing progress')
root:set_object(nil,adapt{title='商品 - 500黄金(|cffffcc00G|r)',tip='购买说明',art='shop.blp'})
assert(plain(priced.title.text)=='商品(G)' and plain(priced.cost_label.text)=='消耗：500黄金','Native colored shortcuts stay beside the name')
root:set_object(nil,adapt{title='攻击力+200 Lv3',tip='普通属性',art='attack.blp'})
assert(plain(priced.title.text)=='攻击力+200 Lv3' and not visible(priced.cost_label),'Effect values and item levels are not costs')

-- Artifact routing uses identity/type/state, never arbitrary description words.
for _,which in ipairs({'skill','skill_icon','item','store'})do
 local expected=which=='skill_icon' and 'skill' or which
 assert(A.route({name='ordinary'},which)=='adaptive_'..expected,'Ordinary '..which..' must use its adaptive renderer')
 local artifact={name='小偷_神器_crown'}
 assert(A.is_artifact(artifact)and A.route(artifact,which)=='adaptive_'..expected,'Artifacts use the unified gold '..which..' route')
end
for _,artifact in ipairs({{artifact=true},{item={artifact=true}},
 {item={item_type={['小偷神器']=true}}},
 {item={is_type=function(_,name)return name=='小偷神器'end}},
 {item={thief_uid=7,thief_state={inventory={{uid=7,artifact=true}}}}}})do
 assert(A.is_artifact(artifact),'Artifact state/type must be recognized')
 assert(A.route(artifact,'adaptive_item')=='adaptive_item','Explicit adaptive artifact routes stay on the gold card')
end
assert(not A.is_artifact({name='普通装备',title='克制神器',tip='可获得神器奖励。'}),'Text mentioning artifacts must not exclude a normal tooltip')

local short=adapt{title='短说明',tip='生命值+1540',art='short.blp',sub_title='装备'}
root:set_object(nil,short)
bounds(root);local short_height=root.h
assert(compact(shown_text(root)):find('短说明',1,true)and compact(shown_text(root)):find('装备',1,true),'Header title/category are visible')
assert(root.cards[1].icon.normal_image=='short.blp','Header shows the actual icon')
local raw='造成|cff76ef521234.5%|r法术伤害。|n|n'..string.rep('范围内目标受到伤害，保留完整说明。',15)
root:set_object(nil,adapt{title='长说明',tip=raw,art='long.blp'})
assert(root.h>short_height,'Longer content must expand the card')
assert(compact(all_pages(root,true)):find(compact(raw),1,true),'Wrapping/pagination cannot truncate rich text')
assert(all_pages(root):find('|cff76ef521234.5%|r',1,true),'Color tags and decimal percentages remain intact')
root:set_object(nil,short)
assert(root.h==short_height and not compact(shown_text(root)):find('长说明',1,true),'Short content restores compact height without stale text')
local cards_before=#frames
for _=1,30 do root:set_object(nil,short)end
assert(#frames==cards_before,'Repeated hover reuses every allocated control')

-- Values come from a real purchased/upgraded match item, not synthetic skill levels.
s.gold=1e9;s.diamonds=1e9
assert(I.buy(s,'gem'));local equipment=s.inventory[#s.inventory]
assert(I.use_item(s,equipment.uid));assert(I.use_item(s,equipment.uid))
local physical=equipment.physical
setmetatable(physical.skill,{__index=game.data.skill[physical.name]})
physical.skill.item=physical;physical.skill.level=1;physical.data=game.data.item[physical.name]
function physical:is_type(name)
 for _,kind in ipairs(self.data.item_type or {})do if kind==name then return true end end
 return false
end
adapt(physical.skill)
local itemroot=class.panel:builder(A.definition('item'))
itemroot:set_object(nil,physical.skill)
local equipment_text=compact(all_pages(itemroot))
assert(physical._thief_level==3 and equipment_text:find('Lv3',1,true),'Equipment shows its real upgrade level rather than skill.level=1')
contains_lines(equipment_text,physical.skill.tip,'Equipment effect/upgrade costs/instructions remain complete')
assert(A.route(physical.skill,'item')=='adaptive_item'and not A.is_artifact(physical.skill))
root:set_object(nil,{title='信息提示',tip='按F打开成长选择。',sub_title='信息说明'})
assert(compact(all_pages(root)):find('信息说明',1,true),'Plain information tables share the adaptive layout')

-- Shared shop ownership, cost and access requirements remain available.
function H.p:is_self()return true end
local allowed=false
function H.p:can_control()return allowed end
function H.p:get_resource()return 999 end
local other=H.add_player(2)
function other:get_name()return '玩家2'end
function other:is_self()return false end
local product=adapt{title='科技研究',tip='提升攻击速度15%。',art='research.blp',
 owner_player=other,pay='黄金',price=123}
function product:get_pay_price()return self.pay,self.price end
function product:get_sell_require()return false,'需要完成前置研究'end
game.get_resource_art=game.get_resource_art or function(name)return name..'.blp'end
local store=class.panel:builder(A.definition('store'))
store:set_object(nil,product)
local shop_text=compact(all_pages(store))
for _,fragment in ipairs({'123','黄金','需要完成前置研究','[玩家2]未开启单位共享,无法操作'})do
 assert(shop_text:find(compact(fragment),1,true),'Shop tooltip lost '..fragment)
end
allowed=true;store:set_object(nil,product)
shop_text=compact(all_pages(store))
assert(shop_text:find('[玩家2]已共享操作',1,true)and not shop_text:find('未开启',1,true),'Shared access status replaces the denied state')

-- Composite talents stay inside the entire 800px area, including card gaps.
s.talent='rebirth';s.talent_results={'thief','accumulate'};s.talent_icon=nil;M.refresh(s)
root:set_object(nil,adapt(s.talent_icon));bounds(root)
local talents_text=compact(all_pages(root))
assert(talents_text:find('全职小偷',1,true)and talents_text:find('日积月累',1,true),'Composite talents retain all sections: '..talents_text)
assert(#root.cards>=2,'Composite talent sections remain independently framed')

-- Actual live skill descriptions are reevaluated without mutating gameplay.
s.skills={blizzard=true};s.skill_levels={blizzard=2};s.vars['流星雨伤害']=25;s.vars['流星雨施法间隔']=2
M.refresh(s);s.hero:set('单位攻击',100);s.equipment.haste=120;s.skill_flat_cooldown=0;s.stats.flat_cd=0
local icon=adapt(s.learned_icons.blizzard)
root:set_object(nil,icon)
local first=compact(all_pages(root));local timer=assert(root.refresh_timer,'Dynamic skill must install a refresh timer')
assert(timer.interval==200,'Live descriptions refresh every 200ms')
assert(first:find('2000',1,true),'First live tooltip uses the actual attack-based damage')
local seed,gold,diamonds=s.seed,s.gold,s.diamonds
s.hero:set('单位攻击',200);s.skill_levels.blizzard=3;s.vars['流星雨施法间隔']=4
timer.fn(timer)
local live=compact(all_pages(root))
assert(live:find('6000',1,true)and not live:find('2000',1,true),'An open tooltip updates evaluated damage/levels')
local count=#frames
for _=1,30 do timer.fn(timer)end
assert(#frames==count and root.refresh_timer==timer,'Periodic updates reuse the same controls and timer')
assert(s.seed==seed and s.gold==gold and s.diamonds==diamonds,'Presentation cannot spend resources or advance the gameplay RNG')
root:hide();timer.fn(timer)
assert(timer.removed and not root.refresh_timer and root.is_show==false,'Hiding stops refresh without reopening the tooltip')
root:set_object(nil,icon);timer=assert(root.refresh_timer);icon.removed=true;timer.fn(timer)
assert(timer.removed and root.is_show==false,'A removed hovered skill closes its tooltip')
icon.removed=nil
root:set_object(nil,icon);timer=assert(root.refresh_timer);root:destroy();timer.fn(timer)
assert(timer.removed and not root.refresh_timer,'Destroying stops pending dynamic refresh')
root=class.panel:builder(A.definition('skill'))

-- All selected effects from all thirteen real skills remain legible and reachable.
for id,d in pairs(C.enhancements)do s.enhancement_counts[id]=d.cap end
for _,id in ipairs(C.skill_order)do
 s.skill_levels[id]=s.skill_levels[id]or 2
 local tip=Description.skill(s,id)
 root:set_object(nil,adapt{title=C.skills[id].name,tip=tip,art=C.skills[id].art})
 local full=compact(all_pages(root,true))
 contains_lines(full,tip,'A skill lost content with every enhancement selected: '..id)
 bounds(root)
end

-- Very long content is complete across bounded pages; page navigation is reversible.
local long_rows={}
for i=1,100 do long_rows[#long_rows+1]='第'..i..'条：|cff76ef52'..i..'.5%|r高级属性增加，完整显示这一行。'end
local enormous=table.concat(long_rows,'|n')
root:set_object(nil,adapt{title='超长说明',tip=enormous,art='long.blp'})
assert(#root.pages>1 and type(root.set_page)=='function','Oversized descriptions need reachable bounded pages')
local reachable=compact(all_pages(root,true))
for _,line in ipairs(long_rows)do assert(reachable:find(compact(line),1,true),'A long description row is unreachable: '..line)end
root:set_page(#root.pages);assert(root.page==#root.pages);root:set_page(1);assert(root.page==1)
local has_up,has_down=false,false
for _,events in ipairs(key_events)do
 local callback=events.on_key_down or events.on_key_press or events.on_key_pressed
 if callback then
  local before=root.page;callback(34);if root.page~=before then has_down=true end
  callback(33);if root.page==1 then has_up=true end
 end
end
assert(has_up and has_down,'PageDown and PageUp can reach long content and return')

-- Load the actual public tooltip entry points and verify their chosen instances.
local registered,entry_error={}
japi=require 'jass.japi'
japi.GetWindowWidth=function()return 1920 end;japi.GetWindowHeight=function()return 1080 end
japi.FrameClearAllPoints=function()end;japi.FrameGetTooltip=function()return 0 end
game.ui_base_parent={tooltip={children={}}}
error_handle=function(err)entry_error=debug.traceback(err,2);return entry_error end
UI=setmetatable({},{__newindex=function(t,key,value)
 if key=='register_tooltip'then
  rawset(t,key,function(name,definition)registered[name]=definition;return value(name,definition)end)
 else rawset(t,key,value)end
end})
assert(loadfile('map/script/界面/tooltip.lua'))()
local caller=class.panel:builder{x=1250,y=900,w=54,h=54,is_show=true}
local ordinary=caller:extooltip(physical.skill,'item','top')
assert(not entry_error,entry_error)
assert(ordinary==registered.adaptive_item and ordinary.adaptive_kind=='item'and #ordinary.cards>0,'The real inventory/ground item entry uses the adaptive instance')
local artifact=adapt{name='小偷_神器_test',title='测试神器',tip='保留原有神器提示。',art='artifact.blp',data={},
 item={data={},get_sell_price=function()return '黄金',0 end}}
local original=caller:extooltip(artifact,'item','top')
assert(not entry_error,entry_error)
assert(original==registered.adaptive_item and original.adaptive_kind=='item','Real artifact entry uses the gold item renderer')
artifact.tooltip_class='adaptive_item'
assert(caller:extooltip(artifact,'skill','top')==registered.adaptive_item,'Explicit tooltip_class preserves the unified artifact route')
artifact.item.skill=artifact
assert(caller:skill_tooltip(artifact,'top')==registered.adaptive_item,'Public skill hover routes artifact item skills to gold cards')
artifact.tooltip_class=nil
assert(caller:store_tooltip(artifact,'top')==registered.adaptive_store,'Public store hover includes artifacts')
assert(caller:item_tooltip(artifact.item,'top')==registered.adaptive_item,'Public inventory/ground hover includes artifacts')
local shop_entry=adapt{title='实际商品入口',tip='正常商品说明',art='store.blp',tooltip_class='store'}
assert(caller:extooltip(shop_entry,'skill','top')==registered.adaptive_store,'The public route is applied after resolving tooltip_class')
caller:only_tip('普通信息说明','top',360)
assert(not entry_error,entry_error)
assert(compact(shown_text(registered.adaptive_skill)):find('普通信息说明',1,true),'Plain information uses the new adaptive entry')
caller:remove_tooltip()
for _,kind in ipairs({'adaptive_skill','adaptive_item','adaptive_store'})do
 assert(registered[kind].is_show==false and not registered[kind].refresh_timer,'remove_tooltip hides and stops '..kind)
end

-- Optional actual control-tree dump for a clearly labelled layout preview.
if arg[1]then
 local function json(v)
  if v==nil then return 'null'elseif type(v)=='boolean'or type(v)=='number'then return tostring(v)
  elseif type(v)=='string'then return '"'..v:gsub('\\','\\\\'):gsub('"','\\"'):gsub('\r','\\r'):gsub('\n','\\n'):gsub('\t','\\t')..'"'
  elseif type(v)=='table'then
   local out={}
   if #v>0 then for i=1,#v do out[#out+1]=json(v[i])end;return '['..table.concat(out,',')..']'end
   for k,value in pairs(v)do out[#out+1]=json(tostring(k))..':'..json(value)end
   table.sort(out);return '{'..table.concat(out,',')..'}'
  end
  error('Unsupported preview value')
 end
 local function snapshot(label)
  local out={label=label,root={w=root.w,h=root.h},frames={}}
  local function visit(f,parent)
   if not visible(f)then return end
   local node={id=#out.frames+1,parent=parent}
   for _,k in ipairs({'x','y','w','h','font_size','text','normal_image','alpha','is_show','align'})do
    local v=f[k];if type(v)=='number'or type(v)=='string'or type(v)=='boolean'then node[k]=v end
   end
   out.frames[#out.frames+1]=node
   for _,child in ipairs(f.children or {})do visit(child,node.id)end
  end
  visit(root,0);return out
 end
 local d=C.artifacts.IC01
 root:set_object(nil,adapt{name='小偷_神器_IC01',title=d.name,tip=d.text,thief_state=s,
  art=[[ReplaceableTextures\CommandButtons\BTNChestOfGold.blp]]})
 local diamond=snapshot('神器 · 永恒钻石')
 root:set_object(nil,physical.skill);local equipment=snapshot('普通装备 · 贪婪宝石Lv3')
 root:set_object(nil,adapt{title='技能选择（220木材）[F]',tip='免费次数：0|n本次消耗：220木材。|n本次3选1，候选包含新技能、辅助技能与专属强化。',
  art=[[ReplaceableTextures\CommandButtons\BTNSelectHeroOn.blp]]})
 local file=assert(io.open(arg[1],'wb'));file:write(json({label='实际控件布局预览，非魔兽实机截图',snapshots={diamond,equipment,snapshot('技能选择 · 消耗独立行')}}));file:close()
end
local tech_id
for id,d in pairs(C.tech)do if d.name=='铁剑术'then tech_id=id;break end end
assert(tech_id)
local tech_state=M.rules.new(1);tech_state.gold=1e9
local tech=adapt{tooltip_technology_id=tech_id,thief_state=tech_state,thief_product=true,title='旧标题',tip='旧正文'}
local card=A.sections(tech,'store')[1]
assert(card.title=='铁剑术' and card.subtitle=='当前等级  0 / 5' and card.level==nil)
assert(card.blocks[1].title=='下一级提升  Lv.1' and card.blocks[1].text:find('|cff76ef52',1,true))
assert(card.blocks[2].title=='研究状态' and card.footer=='点击研究一级')
assert(not card.blocks[1].text:find('消耗',1,true) and card.cost:find('700',1,true))
store:set_object(nil,tech);bounds(store)
tech_state.gold=0;card=A.sections(tech,'store')[1]
assert(card.blocks[2].text:find('还缺：700金币',1,true) and card.blocks[2].text:find('|cffff8877',1,true) and card.footer==nil)
tech_state.tech[tech_id]=C.tech[tech_id].cap;card=A.sections(tech,'store')[1]
assert(card.blocks[1].title=='已满级 · 本级效果' and card.cost==nil)
print('PASS: gold tooltips, bounded pages, live effects and technology level/effect/cost/status separation with shortage/full-level states')

