local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');local s=H.begin(M,1,'normal')
local create=s.player.create_unit;local attempts=0
function s.player:create_unit(...)
 attempts=attempts+1
 if attempts==2 then error('injected native CreateUnit failure') end
 return create(self,...)
end
s.opening_talent.options={'thief','bag'}
local ok,err=pcall(M.action,s.player,'choose_talent',s.opening_talent.token,1)
assert(not ok and err:find('injected native CreateUnit failure',1,true) and M.startup_error)
assert(not M.startup_creating and M.phase=='talent' and not s.hero_ready)
local units,timers=#H.units,#H.timers
H.advance(3000);M.complete_startup();M.action(s.player,'choose_talent',s.opening_talent.token,1)
assert(attempts==2 and #H.units==units and #H.timers==timers,'A partial native failure must not recreate shops, heroes or timers')
assert(s.notice:find('初始化失败',1,true) and M.elapsed==0)
print('PASS: partial startup native failure reports the original error and prevents duplicate automatic world initialization')
