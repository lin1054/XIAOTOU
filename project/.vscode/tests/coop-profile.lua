local H=dofile('.vscode/tests/inmatch-fixture.lua')
local files={};local storm=require 'jass.storm'
storm.save=function(k,v) files[k]=v end
storm.load=function(k) return files[k] end
local M=require 'game.map.thief'
local s=H.play(M,1)
local P=require 'game.map.thief.progression'
local A=require 'game.map.thief.archive'
assert(#P.shop==24 and #P.nodes==45)
P.reward(s,500,'test');local start=P.get(s,'coins')
local str=s.stats.strength
M.action(s.player,'meta','node',2);assert(P.get(s,'coins')==start)
M.action(s.player,'meta','node',1);assert(s.stats.strength>str and P.get(s,'coins')<start)
A.load(s);local once=s.stats.strength;A.load(s);assert(s.stats.strength==once)
M.action(s.player,'meta','reset');assert(P.get(s,'coins')==start and s.stats.strength==str)
M.action(s.player,'meta','sign');local signed=P.get(s,'coins')
M.action(s.player,'meta','sign');assert(signed>start and signed==P.get(s,'coins'))
M.action(s.player,'meta','market',1);local paid=P.get(s,'coins')
M.action(s.player,'meta','market',1);assert(paid<signed and paid==P.get(s,'coins'))
local loaded=M.rules.new(1);loaded.player=s.player;A.load(loaded);assert(P.get(loaded,'coins')==paid)
local t=P.get(loaded,'seen')
P.visit(loaded,t+7200);local offline=P.get(loaded,'coins');assert(offline>paid)
P.visit(loaded,t+7200);P.visit(loaded,t-3600);P.visit(loaded,t+7200);assert(P.get(loaded,'coins')==offline)
M.wave=20;M.phase='waves';M.remaining=1
for i=1,6 do M.tick() end
M.stage_bosses[1]:kill();M.action(s.player,'treasure','tower')
for i=1,3 do local u=assert(s.treasure.enemy);u:kill();u:emit('单位-死亡');assert(s.treasure.floor==i);H.advance(1200) end
assert(P.get(s,'coins')>paid)
M.treasure_left=1;M.tick();assert(s.status=='victory' and not s.treasure)
print('PASS: permanent economy, sign-in and stock limits, reload, offline high-water mark and endless tower')
