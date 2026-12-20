-- Real timer/event modules in a deterministic native host; no in-game FPS claim.
local baseline=arg[1]=='--baseline'
local prefix=baseline and '.vscode/backups/performance-20261101/' or ''
local calls={start=0,finish=0,destroy=0}
local ticks,errors,logs,commands={},{},{},{}
local cpu=0
local noop=function()end
local native={CreateTimer=function()return {}end,TimerStart=function(_,_,_,f)ticks[#ticks+1]=f end}
local japi={timer_start=function()calls.start=calls.start+1;return {}end,
 timer_end=function()calls.finish=calls.finish+1;return .001 end,
 timer_destroy=function()calls.destroy=calls.destroy+1 end}
local game={instance={},call_stack={},_total_event_count=0,config={['低帧率阈值']=30},GetFps=function()return 20 end}
local env=setmetatable({game=game,japi=japi,os={clock=function()return cpu end},
 log={debug=function(...)logs[#logs+1]={...}end},
 error_handle=function(msg)errors[#errors+1]=msg end,
 require=function(name)
  if name=='jass.common'then return native end
  if name=='jass.japi'then return japi end
  if name=='jass.debug'then return {handle_ref=noop}end
  if name=='jass.runtime'then return {error_handle=function(msg)errors[#errors+1]=msg end}end
  error('Unexpected runtime dependency: '..name)
 end},{__index=_G})
for _,name in ipairs({'timer','trigger','event'})do
 local path=(name=='trigger'and ''or prefix)..'map/script/game/core/'..name..'.lua'
 assert(loadfile(path,'t',env))()
end
local function tick(n)for _=1,n do for _,f in ipairs(ticks)do f()end end end
local function reset_calls()for k in pairs(calls)do calls[k]=0 end end
local function assert_calls(n)
 assert(calls.start==n and calls.finish==n and calls.destroy==n,'Native timing objects must pair start/end/destroy')
end

local timer_hits=0
local timer=game.loop(10,function()timer_hits=timer_hits+1 end)
reset_calls();tick(10000);timer:remove()
assert(timer_hits==10000 and #game.call_stack==0)
assert_calls(baseline and 10000 or 0)
local normal_timer_calls=calls.start
game._performance_data={};timer=game.loop(10,function()end,false,'profiled-timer')
reset_calls();tick(10);timer:remove();assert_calls(10)
assert(game._performance_data['profiled-timer'].count==10)
game._performance_data=nil

local obj={}
local order={}
local t1=game.event_register(obj,'order')(function()order[#order+1]=1 end)
local t2=game.event_register(obj,'order')(function()order[#order+1]=2;return false end)
local t3=game.event_register(obj,'order')(function()order[#order+1]=3 end)
game.event_notify(obj,'order');assert(table.concat(order)== '321')
order={};assert(game.event_dispatch(obj,'order')==false and table.concat(order)=='32','Dispatch must short-circuit on false')
t2:disable();order={};assert(game.event_dispatch(obj,'order')==nil and table.concat(order)=='31');t2:enable()
t3:remove();tick(1);order={};game.event_notify(obj,'order');assert(table.concat(order)=='21')
local args
game.event_register(obj,'args')(function(_,...)args={count=select('#',...),...}end)
game.event_notify(obj,'args',nil,2,nil);assert(args.count==3 and args[1]==nil and args[2]==2)
local event_hits=0
game.event_register(obj,'load')(function()event_hits=event_hits+1 end)
reset_calls();for _=1,20000 do game.event_notify(obj,'load')end
assert(event_hits==20000 and #game.call_stack==0);assert_calls(baseline and 20000 or 0)
local normal_event_calls=calls.start
game._performance_data={}
reset_calls();game.event_notify(obj,'load');assert_calls(1)
local records=0;for _,row in pairs(game._performance_data)do records=records+row.count;assert(row.type=='event')end
assert(records==1)
game._performance_data=nil

game.event_register(obj,'nested')(function()game.event_notify(obj,'load')end)
game.event_notify(obj,'nested');assert(#game.call_stack==0)
game.event_register(obj,'error')(function()error('event sentinel')end)
game.event_notify(obj,'error');assert(#errors==1 and errors[1]:find('event sentinel',1,true)and #game.call_stack==0)
local error_timer=game.wait(10,function()error('timer sentinel')end)
tick(1);assert(error_timer.removed and #errors==2 and errors[2]:find('timer sentinel',1,true)and #game.call_stack==0)
local self_removed
self_removed=game.loop(10,function(t)t:remove()end);tick(2);assert(self_removed.removed)
local paused_hits=0
local paused=game.loop(20,function()paused_hits=paused_hits+1 end)
paused:pause();tick(4);assert(paused_hits==0);paused:resume();tick(2);assert(paused_hits==1);paused:remove()
local log_before=#logs
game.event_register(obj,'slow')(function()cpu=cpu+.03 end)
game.event_notify(obj,'slow')
if not baseline then assert(#logs==log_before+1,'Ordinary play retains the slow-callback watchdog')end
-- A profiler may be toggled by a listener while it is running.
game.event_register(obj,'start-profile')(function()game._performance_data={}end)
game.event_notify(obj,'start-profile');game._performance_data=nil
game._performance_data={};game.event_register(obj,'stop-profile')(function()game._performance_data=nil end)
reset_calls();game.event_notify(obj,'stop-profile');assert_calls(1)

-- The actual UI scheduler shares the same optional profiler policy. Its
-- scheduling frame must remain distinct from the overdue slot being drained.
local ui_update
env.ui={register_event=function(data)ui_update=data.on_update end}
env.print=noop;cpu=0
assert(loadfile(prefix..'map/script/ui/base/detail/timer.lua','t',env))()
env.init_ui_timer();ui_update()
local ui_hits=0
local ui_timer=env.ui.loop(10,function()ui_hits=ui_hits+1 end)
reset_calls()
for i=1,10000 do cpu=i*.016;ui_update()end
ui_timer:remove();assert(ui_hits==10000 and #game.call_stack==0);assert_calls(baseline and 10000 or 0)
local normal_ui_calls=calls.start
local function ui_tick()cpu=cpu+.016;ui_update()end
game._performance_data={};ui_timer=env.ui.loop(10,function()end,false,'profiled-ui')
reset_calls();for _=1,10 do ui_tick()end;ui_timer:remove();assert_calls(10)
assert(game._performance_data['profiled-ui'].count==10);game._performance_data=nil
if not baseline then
 local origin=env.ui.timer_frame();cpu=cpu+.004
 local between=env.ui.wait(55,function()end)
 assert(between.timeout_frame==origin+55,'First deadline is relative to UI scheduling frame, not creation CPU time')
 between:remove()
 local observed
 env.ui.wait(1,function()observed={env.ui.clock(),env.ui.timer_frame()}end)
 cpu=cpu+.1;ui_update()
 assert(observed[1]<observed[2]and observed[2]==env.ui.clock(),'Read-only scheduling origin must not change ui.clock slot semantics')
end

local native_objects=normal_timer_calls+normal_event_calls+normal_ui_calls
local result={timerCallbacks=timer_hits,uiTimerCallbacks=ui_hits,eventCallbacks=20000,nativeTimingObjects=native_objects,
 nativeTimingApiCalls=3*native_objects,preciseProfiling='preserved',watchdogClock=baseline and 'native'or 'Lua process clock'}
local path='.vscode/logs/performance-runtime'..(baseline and '-before'or '-after')..'.json'
local f=assert(io.open(path,'wb'));f:write(('{"timerCallbacks":%d,"uiTimerCallbacks":%d,"eventCallbacks":%d,"nativeTimingObjects":%d,"nativeTimingApiCalls":%d,"preciseProfiling":"preserved","watchdogClock":"%s"}\n')
 :format(result.timerCallbacks,result.uiTimerCallbacks,result.eventCallbacks,result.nativeTimingObjects,result.nativeTimingApiCalls,result.watchdogClock));f:close()
print(('PASS: %d game timer + %d UI timer + %d event callbacks, native timing objects=%d; ordering/short-circuit/varargs/errors/lifecycle and explicit profiler retained'):format(timer_hits,ui_hits,20000,result.nativeTimingObjects))
