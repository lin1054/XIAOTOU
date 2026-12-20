-- Exercise the real pooled health-bar renderer, including reuse by an ordinary unit.
local frames,events,timers={},{},{}
local methods={}
function methods:set_text(v) self.text=v end
function methods:show() self.is_show=true end
function methods:hide() self.is_show=false end
function methods:set_width(w) self.w=w end
function methods:set_normal_image(v) self.normal_image=v end
function methods:unbind_world() self.world_unit=nil end
function methods:bind_unit_overhead(u) self.world_unit=u;self:show() end
local function build(_,data)
 data._id=#frames+1;data.is_show=data.is_show~=false
 setmetatable(data,{__index=methods});frames[#frames+1]=data
 for k,v in pairs(data) do if type(v)=='table' and v.type then v.parent=data;data[k]=build(nil,v) end end
 return data
end
class={texture={builder=build},text={builder=build}}
local unit_methods={}
game={unit={__index=unit_methods},player={self={}},ui_hp_bar_parent={l1={},l2={},l3={},l4={}},instance={},
 GetFps=function()return 60 end,config={['低帧率阈值']=20},clock=function()return 0 end}
function game.instance:event_path() return function(name)return function(fn) events[name]=fn end end end
ui={loop_path=function()return function(interval,fn)
 local t={interval=interval,callback=fn}
 function t:remove() if not self.removed then self.removed=true;if self.on_remove then self.on_remove() end end end
 timers[#timers+1]=t;return t
end end}
log={error=error}
math.range=function(n,a,b)return math.max(a,math.min(b,n)) end
dofile('map/script/界面/预置/血条.lua')
local function unit(value)
 local u=setmetatable({thief_overhead=value,alive=true},{__index=unit_methods})
 function u:is_hero()return false end
 function u:is_type()return false end
 function u:is_alive()return self.alive end
 function u:get(k)return k=='护盾' and 0 or 100 end
 function u:get_data(_,fallback)return fallback end
 function u:get_controller()return {is_self=function()return false end,is_ally=function()return false end} end
 return u
end
local resource=unit('|cffffd878金币怪|r|n击杀获得金币');resource:UI_add_hp_bar()
local bar=resource._ui_hp_bar;local label=bar.monster_label
assert(label and label.parent==bar and label.is_show and label.text==resource.thief_overhead)
assert(label.font_size==11 and label.h>=40 and label.y+label.h<=0,'Two-line label stays above HP bar')
resource.thief_overhead='上限怪|n击杀提高出怪上限'
local timer=resource._ui_hp_bar_timer;timer.callback(timer);assert(label.text==resource.thief_overhead)
resource.thief_resource_expires=60000;timer.callback(timer);assert(label.text:find('剩余 60 秒',1,true))
game.clock=function()return 1000 end;timer.callback(timer);assert(label.text:find('剩余 59 秒',1,true),'Resource lifetime countdown refreshes over the health bar')
local allocated=#frames
resource.alive=false;events['单位-死亡'](nil,resource)
assert(not resource._ui_hp_bar and not bar.is_show and not bar.world_unit,'Death returns bar to pool')
local ordinary=unit();ordinary:UI_add_hp_bar()
assert(ordinary._ui_hp_bar==bar and #frames==allocated,'Reuse does not allocate labels')
assert(label.text=='' and not label.is_show,'Ordinary unit never inherits resource introduction')
ordinary.thief_overhead='木材怪|n击杀获得木材';timer=ordinary._ui_hp_bar_timer;timer.callback(timer)
assert(label.is_show and label.text==ordinary.thief_overhead)
ordinary.removed=true;timer.callback(timer)
assert(timer.removed and not bar.is_show and not bar.world_unit,'Removal releases projection and label')
print('PASS: actual monster label rendering, two-line placement, refresh, death/removal, pooled reuse without stale text or extra allocations')
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');H.play(M);local s=M.states[1]
for _,row in ipairs({{'ga01','金币怪'},{'ga02','木材怪'},{'ga03','杀敌怪'},{'ga04','上限怪'}}) do
 local u=M.create(s,M.config.plan.units['怪物'][row[1]],H.point(0,0))
 assert(u.thief_overhead:find(row[2],1,true) and u.thief_overhead:find('击杀',1,true),'Resource category and purpose must be present before health-bar display')
end
local special=M.create(s,{['名字']='[特殊怪]偷家猎人',['最大生命值']=100},H.point(0,0))
assert(special.thief_overhead:find('优先攻击基地',1,true))
local normal=M.create(s,M.config.waves[1],H.point(0,0));assert(normal.thief_overhead==nil,'Ordinary waves stay uncluttered')
print('PASS: four resource introductions, special-monster purpose and ordinary-wave exclusion')
