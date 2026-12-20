package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local frames,loops,messages,events,keys={},{},{},{},{}
local methods={show=function(s)s.shown=true end,hide=function(s)s.shown=false end,set_text=function(s,v)s.text=v end}
local function builder(_,data)
 local f=setmetatable(data,{__index=methods});f.shown=data.is_show~=false
 for k,v in pairs(data) do if type(v)=='table' and v.type then v.parent=f;f[k]=builder(nil,v) end end
 frames[#frames+1]=f;return f
end
class={panel={builder=builder},text={builder=builder},button={builder=builder}}
package.preload['ui.client.util']=function()return {send_message=function(info)messages[#messages+1]=info end}end
local chat,active=false,true
japi={GetChatState=function()return chat end,IsWindowActive=function()return active end};KEY={F6=117}
ui={register_event=function(e)keys=e end,loop=function(_,fn)loops[#loops+1]=fn end}
local R=require 'game.map.thief.rules';local C=require 'game.map.thief.config';local s=R.new(1)
s.hero={is_alive=function()return not s.dead end,get=function()return 1000 end}
game={player={self={thief=s}},ui_base_parent={l10={}},wait=function(_,fn)fn()end,clock=function()return 2000 end,instance={}}
function game.instance:event_path()return function(name)return function(fn)events[name]=fn end end end
local V=dofile('map/script/界面/技能测试.lua')
assert(#frames==0 and #loops==0,'Closed skill test must not allocate startup frames or timers')
local root
local function find(caption)for _,f in ipairs(frames)do if f.caption and f.caption.text==caption then return f end end;error('Missing '..caption)end
keys.on_key_down(KEY.F6);keys.on_key_up(KEY.F6);assert(#frames==0,'Opening talent is required')
s.opening_talent.options={'thief','bag'};assert(R.choose_talent(s,s.opening_talent.token,1))
local waiting_hero=s.hero;s.hero=nil
keys.on_key_down(KEY.F6);keys.on_key_up(KEY.F6)
assert(#frames==0 and #loops==0,'Selected talent without a created hero cannot open skill testing')
s.hero=waiting_hero
events['小偷-打开技能测试'](nil,{});assert(#frames==0,'Foreign-player UI events are ignored')
keys.on_key_down(KEY.F6)
for _,f in ipairs(frames)do if f.role=='skill-test' then root=f end end
assert(root.shown and #loops==1);keys.on_key_down(KEY.F6);assert(root.shown,'Held F6 cannot toggle repeatedly');keys.on_key_up(KEY.F6)
local count=0
for _,f in ipairs(frames)do
 if f.parent==root then
  assert(f.x>=0 and f.y>=0 and f.x+f.w<=root.w and f.y+f.h<=root.h,'Controls must stay within the panel')
  if f.caption and f.w==150 and f.caption.text~='资源拉满' then count=count+1 end
 end
 if f.font_size then assert(f.font_path==[[resource\fonts.ttf]],'All labels and button captions explicitly use fonts.ttf') end
end
assert(count==9,'All ordinary skills must be selectable')
local resource_button=find('资源拉满');local before=s.gold
resource_button.on_button_clicked()
assert(messages[#messages].params[1]=='skill_test' and messages[#messages].params[2]=='full_resources' and s.gold==before,'Resource fill must use the synchronized action rather than local mutation')
local resource_sent=#messages;resource_button.on_button_clicked();assert(#messages==resource_sent,'Resource-fill duplicate clicks are debounced')
messages={}
find('仅测此技能').on_button_clicked();assert(messages[1].params[1]=='skill_test' and messages[1].params[2]=='solo' and messages[1].params[3]=='cut')
local sent=#messages;find('仅测此技能').on_button_clicked();assert(#messages==sent,'Duplicate clicks are debounced')
local selected
for _,f in ipairs(frames)do if f.caption and f.caption.text:find('神圣新星',1,true) then selected=f end end
selected.on_button_clicked();assert(#messages==sent,'Selection is local and does not mutate gameplay')
find('叠加学习').on_button_clicked();assert(messages[#messages].params[3]=='light' and not next(s.skills))
find('生成5个木桩').on_button_clicked();assert(messages[#messages].params[2]=='targets' and messages[#messages].params[3]==5)
find('手动触发').on_button_clicked();assert(messages[#messages].params[2]=='cast' and messages[#messages].params[3]=='light')
for _,caption in ipairs({'等级 +1','等级 -1','持续普攻木桩','停止普攻','重置技能冷却','回满生命魔法','生成单木桩','清理木桩',
 '刀片 -1','刀片 +1','轨道 -1','轨道 +1','重置伤害统计','恢复原技能并清理'})do
 local n=#messages;find(caption).on_button_clicked();assert(#messages==n+1)
end
s.skill_test={targets={},total=5000,last=250,hits=20,started=0};s.notice=string.rep('较长的操作反馈',20);V.update()
local stat_found=false
for _,f in ipairs(frames)do
 if f.text and f.text:find('DPS',1,true)then stat_found=true;assert(f.text:find('2500',1,true))end
 if f.parent==root and f.y==128 then local _,n=f.text:gsub('|n','');assert(n<=5,'Description pages contain at most six lines')end
 if f.parent==root and f.y==438 then local _,n=f.text:gsub('|n','');assert(n<=3,'Long operation feedback remains inside its area')end
end
assert(stat_found)
if arg[1] then
 local function quote(v)return '"'..tostring(v):gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','')..'"' end
 local out={'{"w":1000,"h":620,"frames":['};local first=true
 for _,f in ipairs(frames)do
  local x,y=f.x or 0,f.y or 0;local parent=f.parent;local visible=f.shown
  while parent and parent~=root do x=x+(parent.x or 0);y=y+(parent.y or 0);visible=visible and parent.shown;parent=parent.parent end
  if parent==root and visible and (f.text or f.caption) then
   if not first then out[#out+1]=',' end;first=false
   local text=(f.text or ''):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('|n','\n')
   out[#out+1]='{"x":'..x..',"y":'..y..',"w":'..f.w..',"h":'..f.h..',"button":'..tostring(f.caption~=nil)..
    ',"text":'..quote(text)..',"size":'..(f.font_size or 14)..',"align":'..quote(f.align or 'topleft')..'}'
  end
 end
 out[#out+1]=']}';local file=assert(io.open(arg[1],'wb'));file:write(table.concat(out));file:close()
end
local n=#frames;for _=1,100 do V.update()end;assert(#frames==n,'Refresh must reuse existing frames')
s.dead=true;sent=#messages;find('手动触发').on_button_clicked();assert(#messages==sent);s.dead=false
find('×').on_button_clicked();assert(not root.shown and s.skill_test,'Closing does not modify or restore gameplay')
chat=true;keys.on_key_down(KEY.F6);assert(not root.shown);chat=false
active=false;keys.on_key_down(KEY.F6);assert(not root.shown);active=true
keys.on_key_down(KEY.F6);keys.on_key_up(KEY.F6);assert(root.shown)
s.status='victory';V.update();assert(not root.shown)
C.skill_test_enabled=false;dofile('map/script/界面/技能测试.lua');assert(#frames==n,'Config switch disables construction of the test UI')
print('PASS: nine-skill F6 panel, bounded/paged fonts.ttf text, synchronized operations, input guards, damage display and stable frame count')
