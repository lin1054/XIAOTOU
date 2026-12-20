-- Compare the real renderer against its pre-optimization snapshot. Counts are
-- deterministic work/allocations, not a claim about live-game FPS.
local source_path='map/script/界面/预置/血条.lua'
-- Optional: lua perf-ui.lua --baseline <pre-change health-bar source>
local baseline_path=arg[1]=='--baseline'and assert(arg[2],'Pass a baseline source path')
local function read(path)
 local f=assert(io.open(path,'rb'));local source=f:read('a');f:close();return source
end
local function fixture(source)
 local now,fps,wall_extra=0,60,0
 local frames,timers,events,units={},{},{},{}
 local stats={timer_wakes=0,attr_reads=0,render_calls=0,errors=0,fps_reads=0}
 local methods={}
 function methods:set_text(v)self.text=v end
 function methods:show()self.is_show=true end
 function methods:hide()self.is_show=false end
 function methods:set_width(v)self.w=v end
 function methods:set_normal_image(v)self.normal_image=v end
 function methods:set_color(v)self.color=v end
 function methods:set_font_size(v)self.font_size=v end
 function methods:unbind_world()self.world_unit=nil end
 function methods:bind_unit_overhead(u)self.world_unit=u;self:show()end
 local function build(_,data)
  data._id=#frames+1;data.is_show=data.is_show~=false
  setmetatable(data,{__index=methods});frames[#frames+1]=data
  local update=data.set_unit_data
  if update then
   data.set_unit_data=function(self,u,gt)
    stats.render_calls=stats.render_calls+1
    u.draws[#u.draws+1]=now
    update(self,u,gt)
   end
  end
  for k,v in pairs(data)do if type(v)=='table'and v.type then v.parent=data;data[k]=build(nil,v)end end
  return data
 end
 local unit_methods={}
 local env=setmetatable({},{__index=_G})
 env.os=setmetatable({clock=function()return (now+wall_extra)/1000 end},{__index=os})
 env.math=setmetatable({range=function(n,a,b)return math.max(a,math.min(b,n))end},{__index=math})
 env.class={texture={builder=build},text={builder=build}}
 env.log={error=error}
 env.error_handle=function()stats.errors=stats.errors+1 end
 env.game={unit={__index=unit_methods},player={self={}},ui_hp_bar_parent={l1={},l2={},l3={},l4={}},instance={},
  GetFps=function()stats.fps_reads=stats.fps_reads+1;return fps end,config={['低帧率阈值']=20},clock=function()return now end}
 function env.game.instance:event_path()return function(name)return function(fn)events[name]=fn end end end
 env.ui={timer_frame=function()return now end,loop_path=function()return function(interval,callback)
  local t={interval=0,timeout=interval,last_wakeup=now+wall_extra,next=now+interval,callback=callback}
  function t:remove()if self.removed then return end;self.removed=true;if self.on_remove then self:on_remove()end end
  function t:set_remaining(ms)self.next=now+ms end
  timers[#timers+1]=t;return t
 end end}
 assert(load(source,'@'..source_path,'t',env))()
 local function unit(kind,label)
  local owner={is_player=function()return true end,get_show_name=function()return '玩家1'end,get_title=function()return '称号',4294967295 end}
  local u=setmetatable({kind=kind or'normal',thief_overhead=label,draws={},alive=true,attr={['生命']=100,['生命上限']=100,['护盾']=0,['魔法']=50,['魔法上限']=100}},{__index=unit_methods})
  function u:is_hero()return self.kind=='hero'end
  function u:is_type(name)return self.kind=='boss'and name=='首领'or self.kind=='elite'and name=='精英'end
  function u:is_alive()return self.alive end
  function u:get(k)stats.attr_reads=stats.attr_reads+1;return self.attr[k]or 0 end
  function u:get_data(_,fallback)return fallback end
  function u:get_level()return 10 end
  function u:get_owner()return owner end
  function u:get_show_name()return 'BOSS'end
  function u:has_restriction()return false end
  function u:get_controller()return {is_self=function()return false end,is_ally=function()return false end}end
  units[#units+1]=u;u:UI_add_hp_bar();return u
 end
 local function advance(ms,step)
  local finish=now+ms
  while now<finish do
   now=math.min(finish,now+(step or 16))
   local n=#timers
   for i=1,n do
    local t=timers[i]
    if not t.removed and t.next<=now then
     stats.timer_wakes=stats.timer_wakes+1;t.interval=now-t.last_wakeup;t.last_wakeup=now
     xpcall(t.callback,env.error_handle,t)
     if not t.removed then t.next=now+t.timeout end
    end
   end
  end
 end
 local function live_timers()local n=0;for _,t in ipairs(timers)do if not t.removed then n=n+1 end end;return n end
 local function death(u)u.alive=false;events['单位-死亡'](nil,u)end
 return {unit=unit,advance=advance,stats=stats,frames=frames,timers=timers,units=units,live_timers=live_timers,
  death=death,fps=function(value)fps=value end,walltime=function(value)wall_extra=value end}
end

local optimized=fixture(read(source_path))
for i=1,200 do optimized.unit()end
assert(optimized.live_timers()==1,'Two hundred bars must share one actual UI timer')
assert(#optimized.frames==1000,'Ordinary monsters must not allocate empty text controls')
optimized.advance(1024)
assert(optimized.stats.timer_wakes==16 and optimized.stats.attr_reads==10200)
assert(optimized.stats.render_calls==3400)
assert(optimized.stats.errors==0)
local pressure={after={timers=optimized.live_timers(),controls=#optimized.frames,wakes=optimized.stats.timer_wakes,reads=optimized.stats.attr_reads}}
if baseline_path then
 local baseline=fixture(read(baseline_path))
 for i=1,200 do baseline.unit()end
 baseline.advance(1024)
 assert(baseline.stats.render_calls==optimized.stats.render_calls,'Optimization must preserve refresh work/times')
 assert(optimized.stats.attr_reads*2==baseline.stats.attr_reads,'Remove only duplicate, unused HP attribute reads')
 for i,u in ipairs(baseline.units)do
  local other=optimized.units[i]
  assert(table.concat(u.draws,',')==table.concat(other.draws,','),'Normal bar scheduling changed')
  assert(u._ui_hp_bar.life_texture.w==other._ui_hp_bar.life_texture.w)
 end
 pressure.before={timers=baseline.live_timers(),controls=#baseline.frames,wakes=baseline.stats.timer_wakes,reads=baseline.stats.attr_reads}
end
for _,u in ipairs(optimized.units)do u:UI_remove_hp_bar()end
assert(optimized.live_timers()==0,'No shared clock remains after the last bar is removed')

-- A registration between render frames uses the UI scheduler's cached frame
-- base, while interpolation still uses the original actual creation timestamp.
local between=fixture(read(source_path))
between.walltime(15);local between_unit=between.unit();between.walltime(0)
between.advance(56)
assert(table.concat(between_unit.draws,',')=='0,56','First deadline must use timer_frame, not os.clock between frames')
between_unit:UI_remove_hp_bar();assert(between.live_timers()==0)

-- Staggered creation, hero/boss speeds, FPS reduction/recovery, fog/offscreen
-- suppression and pooling must retain the old scheduling and visible state.
local function scenario(H)
 local normal=H.unit()
 H.advance(17,17)
 local hero=H.unit('hero');local boss=H.unit('boss','挑战BOSS')
 H.advance(23,23)
 local elite=H.unit('elite','精英怪')
 H.advance(160)
 normal.attr['生命']=50;normal.attr['护盾']=20
 H.fps(10);H.advance(180)
 H.fps(60);H.advance(720)
 local before=H.stats.attr_reads
 normal._ui_hp_bar:hide();H.advance(160)
 local after=H.stats.attr_reads
 normal._ui_hp_bar:show();H.advance(200)
 normal.remain_progress=60;H.advance(64)
 assert(normal._ui_hp_bar.remain_texture.is_show and math.abs(normal._ui_hp_bar.remain_texture.w-57.6)<1e-8)
 local bar=elite._ui_hp_bar;local label=bar.monster_label
 H.death(elite);assert(not bar.is_show and not bar.world_unit)
 local pooled=H.unit('elite');assert(pooled._ui_hp_bar==bar)
 assert(not label.is_show and label.text=='','Pool reuse must clear the previous monster label')
 pooled.thief_overhead='金币怪';pooled.thief_resource_expires=60000;H.advance(64)
 assert(label.is_show and label.text:find('剩余 ',1,true))
 local state={}
 for i,u in ipairs(H.units)do
  state[i]={draws=table.concat(u.draws,','),width=u._ui_hp_bar and u._ui_hp_bar.life_texture.w}
 end
 for _,u in ipairs(H.units)do u:UI_remove_hp_bar()end
 assert(H.live_timers()==0 and H.stats.errors==0)
 return state,after-before
end
local new,new_hidden=scenario(fixture(read(source_path)))
if baseline_path then
 local old,old_hidden=scenario(fixture(read(baseline_path)))
 for i,row in ipairs(old)do
  assert(row.draws==new[i].draws,'Due/FPS/hidden/reuse timing changed for unit '..i)
  assert(row.width==new[i].width,'Animated bar widths changed for unit '..i)
 end
 assert(new_hidden<old_hidden,'Hidden bars still avoid all HP attribute reads')
end

-- One broken renderer cannot starve its siblings, and a unit created during an
-- update is initialized immediately but never included before its own due time.
local H=fixture(read(source_path));local a=H.unit();local b=H.unit();local c
local update=a._ui_hp_bar.set_unit_data
a._ui_hp_bar.set_unit_data=function(self,u,gt)
 if not c then c=H.unit('boss','late spawn')end
 error('intentional renderer failure')
end
H.advance(64)
assert(H.stats.errors==1 and #b.draws==2 and c and #c.draws==1,'One error must not block other/new bars: '..H.stats.errors..'/'..#b.draws..'/'..tostring(c and #c.draws))
a._ui_hp_bar.set_unit_data=update;H.advance(64)
assert(#a.draws==2 and #b.draws==3 and #c.draws==2)
c.removed=true;H.advance(64);assert(c._ui_hp_bar==nil and c._ui_hp_bar_timer==nil)
a:UI_remove_hp_bar();b:UI_remove_hp_bar();assert(H.live_timers()==0)

local external=fixture(read(source_path))
local x=external.unit();local y=external.unit('boss','BOSS')
local x_bar,y_bar=x._ui_hp_bar,y._ui_hp_bar
external.timers[1]:remove()
assert(not x._ui_hp_bar and not y._ui_hp_bar and not x._ui_hp_bar_timer and not y._ui_hp_bar_timer,'External clock removal must release every per-unit token')
assert(not x_bar.world_unit and not y_bar.world_unit and not x_bar.is_show and not y_bar.is_show)
x:UI_add_hp_bar();assert(external.live_timers()==1 and x._ui_hp_bar,'Health bars can restart after a hot-reload-style cleanup')
x:UI_remove_hp_bar();assert(external.live_timers()==0)

if pressure.before then
 print(('PASS: 200 ordinary HP bars: UI timers %d -> %d, logical controls %d -> %d, 1024ms timer wakes %d -> %d, HP reads %d -> %d; identical refresh times')
  :format(pressure.before.timers,pressure.after.timers,pressure.before.controls,pressure.after.controls,pressure.before.wakes,pressure.after.wakes,pressure.before.reads,pressure.after.reads))
else
 print(('PASS: 200 ordinary HP bars use %d UI timer, %d logical controls, %d timer wakes and %d HP reads per 1024ms; 3400 initial/refresh renders')
  :format(pressure.after.timers,pressure.after.controls,pressure.after.wakes,pressure.after.reads))
end
print('PASS: staggered/hero/BOSS due times, low-FPS reduction/recovery, hidden bars, animated HP/shield/progress, lazy labels, pool reuse, independent errors, reentrant creation and full cleanup')
