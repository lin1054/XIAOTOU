package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');H.play(M);local s=M.states[1]
s.hero:remove_skill(s.talent_icon.name);s.talent_icon=nil
s.talent='rebirth';s.talent_results={'thief','accumulate'};M.refresh(s)
assert(#s.talent_icon.tooltip_sections==2)
local V=require '界面.技能提示框'
local Description=require 'game.map.thief.description'
local refresh_timers={}
ui={loop=function(ms,fn)local t={interval=ms,fn=fn,remove=function(self)self.removed=true end};refresh_timers[#refresh_timers+1]=t;return t end}
local frames={}
local methods={show=function(s)s.shown=true;s.is_show=true end,hide=function(s)s.shown=false;s.is_show=false end,
 set_text=function(s,v)s.text=v end,set_normal_image=function(s,v)s.normal_image=v end,
 set_font_size=function(s,size,path)s.font_size=size;s.font_path=path end,
 set_position=function(s,x,y)s.x,s.y=x,y end,set_real_position=function(s,x,y)s.x,s.y=x,y end,
 set_control_size=function(s,w,h)s.w,s.h=w,h end}
local function builder(_,data)local f=setmetatable(data,{__index=methods});frames[#frames+1]=f;return f end
class={panel={builder=builder},text={builder=builder}}
local root=class.panel:builder(V.definition())
root:set_object(nil,s.talent_icon)
assert(root.shown and root.w==536 and root.x==1372 and root.y+root.h==800)
assert(#root.cards==2 and root.cards[1].y==0 and root.cards[2].y==root.cards[1].h+18)
assert(root.cards[1].title.text=='[天赋]全职小偷' and root.cards[2].title.text=='[天赋]日积月累')
assert(root.cards[1].icon.normal_image~=root.cards[2].icon.normal_image)
assert(root.cards[1].h<root.cards[2].h,'Longer talent description must grow its own frame')
assert(root.cards[1].tip.text:find('|cff76ef5210|r',1,true),'Talent numbers retain green highlight')
local native={type='skill',point=15,['目标类型']='单位目标',sub_title='法术'}
function native:get_title()return '主动技能' end
function native:get_tip()return '对目标造成伤害。' end
function native:get_art()return 'active.blp' end
function native:get_cost()return 7.5 end
function native:get_max_cast_cd()return 9 end
root:set_object(nil,native)
local p=root.cards[1];assert(p.shown and not root.cards[2].shown)
local function plain(t)return t:gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]',''):gsub('|n','\n') end
local all=plain(p.tip.text):gsub('\n','')
for _,value in ipairs({'魔法消耗 7.5','单位目标','法术','触发几率 15%','冷却时间 9 秒'}) do assert(all:find(value,1,true),'Missing metadata '..value) end
local raw='造成|cff76ef521234.5%|r法术伤害。|n|n'..string.rep('范围内目标受到伤害，保留完整说明。',15)
root:set_object(nil,{title='长说明',tip=raw,art='long.blp'})
local height=root.h
assert(plain(p.tip.text):gsub('\n','')==plain(raw):gsub('\n',''),'Wrapping cannot truncate rich text')
assert(p.tip.text:find('|cff76ef521234.5%|r',1,true),'Color tags and decimal runs cannot split')
for line in (plain(p.tip.text)..'\n'):gmatch('(.-)\n') do
 local width=0;for _,cp in utf8.codes(line) do width=width+(cp<128 and (cp==32 and .6 or 1.4) or 2) end
 assert(width<=38.001,'Tooltip text exceeds its content width')
end
root:set_object(nil,{title='短说明',tip='一句话',art='short.blp'})
assert(root.h<height and not plain(p.tip.text):find('魔法消耗',1,true),'New tooltip must shrink and clear old metadata')
assert(p.tip.y+p.tip.h+16==p.h and p.edges[2].y==p.h-2 and p.edges[3].h==p.h-4)
local follow={};function follow:set_tooltip_follow(t,anchor)self.tooltip=t;self.anchor=anchor end
root:set_object(follow,native,'top');assert(follow.tooltip==root and follow.anchor=='top')
native.skill_book_target={get_art=function()return 'book.blp' end}
root:set_object(nil,native);assert(p.icon.normal_image=='book.blp')
assert(plain(p.tip.text):find('技能书',1,true) and not plain(p.tip.text):find('魔法消耗',1,true))
local count=#frames;for _=1,50 do root:set_object(nil,native) end;assert(#frames==count,'Hover refresh must reuse all frames')
root:hide();assert(not root.shown,'Mouse-leave path must be able to hide the whole stack')

for _,id in ipairs(M.config.skill_order) do
 s.skill_levels[id]=2
 local tip=plain(Description.skill(s,id))
 for _,marker in ipairs({'〔','〕','「','」','↑','↓','攻击力*'}) do assert(not tip:find(marker,1,true),'Unresolved formula in '..id..': '..tip) end
end
s.skills={blizzard=true};s.skill_levels={blizzard=2};s.vars['流星雨伤害']=25;s.vars['流星雨施法间隔']=2
M.refresh(s);s.hero:set('单位攻击',100);s.equipment.haste=200;s.skill_flat_cooldown=0;s.stats.flat_cd=0
local icon=s.learned_icons.blizzard;root:set_object(nil,icon)
local function tooltip_text()
 local card=root.cards[1]
 return plain(card.tip.text..(card.enhancements.shown and card.enhancements.text or '')):gsub('\n','')
end
local rendered=tooltip_text()
assert(rendered:find('冷却：3秒',1,true) and rendered:find('4波',1,true) and rendered:find('2000',1,true),'Learned skill tooltip evaluates real damage, wave count and effective cooldown')
local timer=root.refresh_timer;assert(timer and timer.interval==200,'Dynamic hover starts one 200ms UI refresh')
local frame_count=#frames;local seed,gold=s.seed,s.gold
s.hero:set('单位攻击',200);s.skill_levels.blizzard=3;s.vars['流星雨施法间隔']=4
timer.fn(timer);rendered=tooltip_text()
assert(rendered:find('冷却：2秒',1,true) and rendered:find('5波',1,true) and rendered:find('6000',1,true),'An open tooltip refreshes when attributes, skill levels and enhancements change')
local upgrade=Description.enhancement(s,M.config.enhancements['流星雨_强化效果1'])
for _,text in ipairs({'流星雨等级：3 → 4','单次伤害：6000 → 8000','释放波次：5 → 6'}) do
 assert(upgrade:find(text,1,true),'Level-up choice must explain the actual improvement: '..text..' / '..upgrade)
end
assert(s.skill_levels.blizzard==3 and s.vars['流星雨施法间隔']==4,'Choice preview cannot apply an upgrade')
local area=s.stats.area;s.stats.area=25;s.vars['流星雨范围']=50;s.hexes['范围卷轴[流星雨]']=true
assert(not Description.level_upgrade(s,'blizzard',1):find('伤害范围',1,true) and rendered:find('半径400码',1,true),'Meteor range is fixed by the new spec and does not grow with level')
s.stats.area=area;s.vars['流星雨范围']=nil;s.hexes['范围卷轴[流星雨]']=nil
for _,id in ipairs(M.config.skill_order) do
 local before=s.skill_levels[id]
 local preview=Description.level_upgrade(s,id,1)
 assert(preview:find('[提升效果]',1,true) and not preview:find('〔',1,true),'All 9 skills need evaluated level improvements: '..id)
 local _,changes=preview:gsub(' → ','');assert(changes>=2,'Each level-up must describe more than the level itself: '..id)
 assert(s.skill_levels[id]==before,'Preview cannot mutate '..id)
end
local spikes=Description.level_upgrade(s,'spikes',1)
assert(spikes:find('技能附加护甲：200 → 350',1,true),spikes)
s.skill_levels.fire=4;s.skill_levels.dark=5
assert(not Description.level_upgrade(s,'fire',1):find('箭矢数量',1,true),'Capped arrow counts cannot claim a further increase')

for _=1,50 do timer.fn(timer) end
assert(#frames==frame_count and root.refresh_timer==timer and seed==s.seed and gold==s.gold,'Refresh reuses frames and the timer without modifying gameplay or RNG')
local selected,other,unselected
for _,key in ipairs(M.config.sorted(M.config.enhancements)) do
 local d=M.config.enhancements[key]
 if d.owner=='流星雨' and d.cap>=2 and not selected then
  for _,eligible in ipairs(M.rules.pool(s,'enhancement')) do if eligible==key then selected=key end end
 elseif d.owner~='流星雨' and not other then other=key end
end
assert(selected and other)
for _,key in ipairs(M.config.sorted(M.config.enhancements)) do if key~=selected and M.config.enhancements[key].owner=='流星雨' then unselected=key;break end end
for owned=1,2 do
 s.choices={};assert(M.rules.enqueue(s,'enhancement'));local q=s.choices[1];q.options={selected}
 assert(M.rules.choose(s,q.id,1));s.enhancement_counts[other]=1
 timer.fn(timer);rendered=tooltip_text()
 assert(rendered:find('[强化效果]',1,true) and rendered:find('· ',1,true),'Chosen effects appear as a concise bulleted section')
 local card=root.cards[1];local footer=card.enhancements
 assert(footer.shown and footer.font_size==10 and footer.font_size<card.tip.font_size,'Enhancements use a smaller font independently of the main skill description')
 assert(footer.y>=card.tip.y+card.tip.h+14 and footer.y+footer.h+16==card.h,'The smaller effect list stays below the main description inside the frame')
 assert(footer.text:find('|cff40ffd0·|r',1,true) and footer.text:find('|cffb7c9e2',1,true) and footer.text:find('|cff76ef52',1,true),'Bullets and headers are cyan, text is light blue and all effect numbers are green')
 assert(not card.tip.text:find('[强化效果]',1,true),'Only the separate smaller text field renders the effect list')
 assert(not rendered:find(M.config.enhancements[selected].name,1,true) and not rendered:find('×',1,true) and not rendered:find('每次：',1,true),'The concise section hides enhancement names and count labels')
 assert(not rendered:find(M.config.enhancements[other].name,1,true) and not rendered:find(M.config.enhancements[unselected].name,1,true),'Other skills and unselected enhancements must not appear')
 local effect=plain(Description.render(s,{text=M.config.enhancements[selected].text})):gsub('\n','')
 if owned>1 then effect=effect:gsub('%d+%.?%d*',function(n)return Description.number(tonumber(n)*owned) end) end
 assert(rendered:find(effect,1,true),'Selected enhancement includes its evaluated effect description')
end
s.enhancement_counts[selected]=0;timer.fn(timer);assert(not tooltip_text():find('[强化效果]',1,true),'No empty enhancement section is shown')
assert(not root.cards[1].enhancements.shown and root.cards[1].enhancements.text=='','Removing the final enhancement clears and hides its text field')
root:hide();timer.fn(timer);assert(timer.removed and not root.refresh_timer and not root.shown,'Leaving the icon stops refresh without reopening the tooltip')
root:set_object(nil,icon);timer=root.refresh_timer;icon.removed=true;timer.fn(timer)
assert(timer.removed and not root.shown,'Removing a hovered skill closes its tooltip')
for key,d in pairs(M.config.enhancements) do s.enhancement_counts[key]=d.cap end
for _,id in ipairs(M.config.skill_order) do
 root:set_object(nil,{title=M.config.skills[id].name,tip=Description.skill(s,id),art=M.config.skills[id].art})
 assert(root.h<=800,'All selected enhancements must fit the tooltip area: '..id..' / '..root.h)
 local footer=root.cards[1].enhancements
 assert(footer.shown and footer.font_size<=10,'Each skill uses the smaller enhancement list: '..id)
 local rows=plain(Description.selected_enhancements(s,id))
 for line in rows:gmatch('[^\n]+') do assert(line=='[强化效果]' or line:sub(1,#'· ')=='· ','Each effect starts with a middle dot: '..line) end
end
root:set_object(nil,{title='普通说明',tip='没有强化',art='short.blp'})
assert(not root.cards[1].enhancements.shown and root.cards[1].tip.font_size==13,'Hovering another skill restores the main font and hides the previous list')
local file=assert(io.open('map/script/界面/tooltip.lua','rb'));local code=file:read('a');file:close()
assert(code:find('UI.register_tooltip("skill", skill_hover.definition())',1,true))
assert(code:find('UI.register_tooltip("skill_icon", skill_hover.definition())',1,true))
print('PASS: skill hover uses adaptive frames, live numeric descriptions for all 9 skills, damage/level/effective-CD updates every 200ms, no gameplay mutation, stale/hidden cleanup and stable controls')
