local H=dofile('.vscode/tests/inmatch-fixture.lua')
H.add_player(2)
local M=require 'game.map.thief'
local P=require 'game.map.thief.progression'
local A=require 'game.map.thief.archive'
M.start()
local s=M.states[1];local other=M.states[2]
H.advance((M.config.flow.match.mode_seconds+M.config.flow.coop.idle_pick_seconds)*1000)
assert(M.phase=='idle' and s.hero_ready and other.hero_ready and M.elapsed==0)
assert(s.profile.mode=='session' and not P.action(s,'sign'))
P.reward(s,50,'boss')
local part
for i=1,3 do if P.get(s,'part'..i)>0 then part=i end end
assert(part)
local server={}
game.myserver={thief_records_ready=true}
function s.player:GetGameRecordData(k) return server[k] or '' end
function s.player:SaveGameRecordData(k,v) server[k]=v end
A.load(s);A.load(s)
assert(s.profile.mode=='cloud' and P.get(s,'coins')==50 and P.get(s,'weapon')==1 and P.get(s,'part'..part)>0,'Late sync retains the first weapon')
assert(not P.action(s,'sign') and not P.action(s,'market',1),'No local date in multiplayer')
game.myserver.thief_server_epoch=20000*86400-28800+86395
A.load(s);assert(P.action(s,'sign') and not P.action(s,'sign'))
s.elapsed=s.elapsed+6;assert(P.action(s,'sign') and not P.action(s,'sign'),'Daily rewards follow elapsed time across midnight')
local nextState=M.rules.new(1);nextState.player=s.player
A.load(nextState)
P.reward(nextState,100,'task')
local current=server['thief.coop.v1'];local balance=P.get(s,'coins');local strength=s.stats.strength
assert(#current<500)
assert(not P.action(s,'shop',1) and s.archive.save_failed and server['thief.coop.v1']==current)
assert(s.stats.strength==strength and P.get(s,'coins')==balance,'A stale client cannot spend or apply a purchase')
server['thief.coop.v1']='v1.1.invalid'
local bad=M.rules.new(1);bad.player=s.player;A.load(bad)
assert(bad.archive.save_failed and not P.action(bad,'sign'))
P.flush(bad);assert(server['thief.coop.v1']=='v1.1.invalid')
print('PASS: idle auto-selection, late sync, trusted time, midnight sign-in, stale and corrupt record guards')
