local noop=function()end
local now,reads,value=0,0,24
local oldclock=os.clock;os.clock=function()return now end
local reports={}
game={};japi={GetFps=function()reads=reads+1;return value end}
log={debug=function(s)reports[#reports+1]=s end}
package.preload['jass.storm']=function()return {}end
dofile('map/script/game/util/fps.lua')
for _=1,10000 do assert(game.GetFps()==24)end
assert(reads==1,'Native FPS must be cached')
now=1;value=12;assert(game.GetFps()==12 and reads==2)
now=2;value=0/0;assert(game.GetFps()==12)
for i=1,30 do game.record_fps(i<=15 and 20 or 60)end
assert(#reports==1 and reports[1]:find('avg=40.0',1,true) and reports[1]:find('below30=15',1,true))
assert(reports[1]:find('foreground=0 background=0 unknown=30',1,true))
local focused=true;japi.IsWindowActive=function()return focused end
for i=1,30 do focused=i<=10;game.record_fps(focused and 60 or 16) end
assert(reports[2]:find('foreground=10 background=20 unknown=0',1,true))
assert(reports[2]:find('below30=20',1,true),'Background samples remain in the report rather than concealing low FPS')
os.clock=oldclock
-- Real logging module must submit one complete error rather than each stack line.
local calls,payload=0,nil
local backend={path='logs\\test.log',trace=noop,debug=noop,info=noop,warn=noop,error=function(s)calls=calls+1;payload=s end}
package.preload['jass.log']=function()return backend end
package.preload['jass.common']=function()return {GetPlayerId=function()return 0 end,GetLocalPlayer=noop}end
string.split=function(s,p)local out={};for v in s:gmatch('[^'..p..']+')do out[#out+1]=v end;return out end
util={mapPath=function(s)return s end};game={clock=function()return 123 end,player={self={sendMsg=noop}}}
local oldprint=print;print=noop
dofile('map/script/game/util/log.lua');log.level=99;log.error('failure\nline1\nline2')
print=oldprint
assert(calls==1 and payload:find('line1\nline2',1,true) and payload:find('stack traceback:',1,true))
print('PASS: real FPS cache/invalid samples/30-sample mean and low-FPS count; one backend call preserves full multiline error and stack')
