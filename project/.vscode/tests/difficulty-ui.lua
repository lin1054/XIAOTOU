local U=dofile('.vscode/tests/inmatch-ui.lua')
local C=require('game.map.thief.config');local R=require('game.map.thief.rules')
local first=#U.frames+1
local sent={};local v=require('界面.难度选择').new(game.ui_base_parent.l10,function(...)sent[#sent+1]={...}end)
local p=U.player;local s=p.thief;local m={phase='mode',states={s},mode_left=45}
s.hero=nil;s.talent=nil
game.thief=m
v:update(s,m)
assert(v.root.shown and v.can_choose and #v.cards==C.difficulty_count)
assert(v.map.normal_image==[[UI\thief\difficulty-village.tga]] and v.map.w/v.map.h==1.5)
for i,b in ipairs(v.cards) do
 assert(b.parent==v.map and b.difficulty==i and b.role=='difficulty-route-node')
 for j=1,i-1 do local a=v.cards[j];assert((a.x-b.x)^2+(a.y-b.y)^2>=68^2,'Route nodes cannot overlap') end
end
v.cards[3].on_button_mouse_enter(v.cards[3]);assert(v.cards[3].normal_image:find('hover',1,true))
v:update(s,m);assert(v.cards[3].normal_image:find('hover',1,true),'Periodic updates preserve hovered state')
v.cards[3].on_button_mouse_leave(v.cards[3]);assert(v.cards[3].normal_image==[[UI\thief\difficulty-node.tga]])
v.cards[9].on_button_clicked();assert(#sent==0 and v.difficulty==9)
assert(v.detail_title.text:find('09',1,true) and v.mechanic_status[1].text:find('已开启',1,true))
assert(v.metric_values[1].text==string.format('%.2f',1+C.difficulties['难度9']['最大生命值加成']/100):gsub('0+$',''):gsub('%.$','')..'倍')
v.confirm.on_button_clicked();v.confirm.on_button_clicked()
assert(#sent==1 and sent[1][1]=='mode' and sent[1][2]==9 and sent[1][3]=='normal')
v.pending_until=0;v.idle.on_button_clicked();assert(v.mode=='idle' and not v.cards[1].shown)
v.confirm.on_button_clicked();assert(sent[2][2]==C.flow.match.default_difficulty and sent[2][3]=='idle')
local other={thief=R.new(2)};other.thief.player=other;other.thief.talent=true
m.states={other.thief,s};v.pending_until=0;v:update(s,m);assert(not v.can_choose)
local n=#sent;v.confirm.on_button_clicked();assert(#sent==n,'Non-host cannot submit')
other.leaved=true;v:update(s,m);assert(v.can_choose,'Host migration follows server eligibility')
other.leaved=nil;other.thief.talent=nil;v:update(s,m)
assert(v.timer.text:find('45 秒',1,true),'Difficulty countdown does not wait for talent selection')
m.states={s};m.mode_left=7;v:update(s,m);assert(v.timer.text:find('7 秒',1,true))
v.pending_until=0;v.normal.on_button_clicked();v.cards[1].on_button_clicked()
assert(v.metric_values[1].text=='0.9倍' and v.metric_values[3].text==math.max(C.flow.match.preparation_base-1,C.flow.match.preparation_min)..'秒')
assert(v.wave_summary.text==C.wave_count..' 波' and v.main_summary.text==C.main_count..' 关')
assert(v.mechanic_status[1].text:find('难度'..C.flow.boss_skill_difficulty..'起',1,true),'Inactive mechanics show the real activation threshold')
local count=#U.frames;for i=1,100 do v:update(s,m) end;assert(#U.frames==count,'Refresh must reuse controls')
for i=first,#U.frames do
 local f=U.frames[i]
 if f.parent and f.parent.w then assert(f.x>=0 and f.y>=0 and f.x+f.w<=f.parent.w and f.y+f.h<=f.parent.h,'Control outside parent') end
 if f.text then assert(f.font_path==[[resource\fonts.ttf]]) end
end
m.phase='waves';v:update(s,m);assert(not v.root.shown)
s.talent=nil;m.phase='mode';v:update(s,m);assert(v.root.shown and not s.hero,'Difficulty precedes talent and hero creation')
m.phase='talent';v:update(s,m);assert(not v.root.shown,'Talent selection follows difficulty')
m.phase='mode';m.mode_left=45;v:update(s,m);v.cards[1].on_button_clicked()
-- Export the actual layout for the standalone visual preview renderer.
if arg[1] then
 local function quote(str)return '"'..str:gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','\\r'):gsub('\t','\\t')..'"'end
 local rows={}
 for i=first,#U.frames do
  local f=U.frames[i];local x,y=f.x,f.y;local visible=f.shown;local a=f.parent
  while a and a~=game.ui_base_parent.l10 do x=x+(a.x or 0);y=y+(a.y or 0);visible=visible and a.shown;a=a.parent end
  if visible and f~=v.root then rows[#rows+1]=string.format('{"x":%g,"y":%g,"w":%g,"h":%g,"art":%s,"text":%s,"size":%g,"align":%s}',
   x-v.body.x,y-v.body.y,f.w,f.h,quote(f.normal_image or ''),quote(f.text or ''),f.font_size or 0,quote(f.align or 'topleft')) end
 end
 local out=assert(io.open(arg[1],'wb'));out:write('['..table.concat(rows,',')..']');out:close()
end
print('PASS: difficulty preview/confirm, debounce, host migration, timeout display, idle, configuration values, bounded layout and reuse')
