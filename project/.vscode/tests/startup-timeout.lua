local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require('game.map.thief');local C=M.config
M.start();local s=M.states[1]
H.advance((C.flow.match.mode_seconds-1)*1000)
assert(M.phase=='mode' and M.mode_left==1 and not s.hero and not M.base)
H.advance(1000)
assert(M.phase=='talent' and M.mode=='idle' and M.difficulty==C.flow.match.default_difficulty and not s.hero)
local gold=s.gold;H.advance(3000)
assert(M.elapsed==0 and s.gold==gold and not s.hero,'No gameplay time or income before talent choice')
s.opening_talent.options={'bag','thief'};M.action(s.player,'choose_talent',s.opening_talent.token,1)
assert(M.phase=='idle' and s.hero_ready and s.slots==C.flow.initial.slots+1 and M.elapsed==0)
local preparation_remaining=M.remaining
H.advance(1000);assert(M.elapsed==1)
assert(M.phase=='idle' and M.mode=='idle' and M.wave==0 and s.wave==0 and s.elapsed==1)
H.advance(2000)
assert(M.phase=='idle' and M.mode=='idle' and M.elapsed==3 and s.elapsed==3 and M.wave==0 and s.wave==0,'Idle clock advances without starting normal waves')
assert(M.remaining==preparation_remaining and s.remaining==preparation_remaining,'Idle mode must preserve the unused preparation countdown')
print('PASS: immediate difficulty countdown, timeout selects idle first, talent still required, hero and idle clock start afterward')
