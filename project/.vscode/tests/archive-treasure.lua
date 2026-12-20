package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local other=H.add_player(2)
local storm=require 'jass.storm'
local files,read={},storm.load
storm.load=function(k) return files[k] or read(k) end
storm.save=function(k,v) files[k]=v end
local M=require 'game.map.thief'
local s=H.play(M,5);local second=other.thief
local archive=require 'game.map.thief.archive'
local treasure=require 'game.map.thief.treasure'
assert(#treasure.options==2 and s.archive.wins==0)
M.stand(s,true);M.wave=20;M.remaining=1;M.phase='waves';M.tick()
assert(M.phase=='boss_warning' and M.boss_warning==5)
for i=1,4 do M.tick();assert(M.phase=='boss_warning') end
M.tick();assert(M.phase=='boss' and M.boss_left==150 and #M.stage_bosses==2)
local a,b=table.unpack(M.stage_bosses)
a:kill();a:emit('单位-死亡');assert(M.phase=='boss' and not s.cleared)
b:kill();b:emit('单位-死亡');assert(M.phase=='treasure' and M.treasure_left==900 and s.cleared and second.cleared)
assert(M.base:has_restriction('隐藏') and s.treasure.chest.show_name=='存档宝藏箱' and s.archive.wins==1)
local selected
game.instance:event_path('test-archive')('小偷-打开存档宝藏')(function(_,p) selected=p end)
s.treasure.chest:emit('单位-被选择',s.treasure.chest,other);assert(not selected)
s.treasure.chest:emit('单位-被选择',s.treasure.chest,s.player);assert(selected==s.player)
assert(not s.stand,'Victory releases a rooted hero')
M.action(s.player,'home');assert(s.hero:get_point():distance(s.home)<1)
M.action(s.player,'stand');assert(s.stand);M.action(s.player,'stand');assert(not s.stand)
s.hero:set_point_mover2(H.point(12000,10000))
local gold=s.gold
M.action(s.player,'buy_skill');assert(s.gold==gold and M.combat.steal(s,nil,50)==0)
assert(not treasure.start(M,s,'AY04') and not treasure.start(M,s,'AY01'),'Retired challenges cannot bypass route selection')
assert(treasure.start(M,s,'tower'));local first=s.treasure.enemy
assert(s.hero:get_point():distance(s.battle)<300 and first and first.thief_owner==s.id and not treasure.start(M,s,'public'))
first:kill();first:emit('单位-死亡')
assert(s.treasure.floor==1 and not s.treasure.enemy and s.gold==gold)
M.tick();local expired=assert(s.treasure.enemy)
for i=1,59 do M.tick();assert(s.treasure.enemy==expired) end
M.tick();assert(expired.removed and not s.treasure.enemy);expired:emit('单位-死亡');assert(s.treasure.floor==1)
assert(not treasure.start(M,s,'public') and treasure.start(M,s,'tower'))
assert(treasure.start(M,second,'public') and M.public_boss~=s.treasure.enemy)
local public=M.public_boss
for i=1,60 do M.tick() end
assert(not M.public_boss and public.removed and not second.treasure.enemy)
archive.record(s,'equipment.d5')
-- Test reconnect/reload with the same backing store, including a torn latest write.
local function reread() local next_state=M.rules.new(1);next_state.player=s.player;archive.load(next_state);return next_state end
local reopened=reread();assert(reopened.archive.wins==1 and archive.value(reopened,'equipment.d5')==1)
local profile=s.archive.local_profile
local newest=profile.base..(profile.revision%2==1 and 'a.txt' or 'b.txt')
local copy=files[newest];files[newest]=copy:sub(1,-5)
local recovered=reread();assert(recovered.archive.local_profile.revision==profile.revision-1 and recovered.archive.wins==1)
files[newest]=copy
-- Existing synchronized records are applied by their delta. No network is needed for this contract.
local server={['局外力量']='12',['thief.wins']='7'};game.myserver={thief_records_ready=true}
function s.player:GetGameRecordData(k) return server[k] or '' end
function s.player:SaveGameRecordData(k,v) server[k]=v end
local old=s.stats.strength;archive.load(s);archive.load(s);assert(s.stats.strength==old+12 and s.archive.wins==7)
server['局外力量']='15';archive.load(s);assert(s.stats.strength==old+15)
archive.record(s,'trophy.d5');assert(server['thief.trophy.d5']=='1')
while M.treasure_left>20 do M.tick() end
assert(treasure.start(M,s,'tower'));local left=s.treasure.enemy
local chest=s.treasure.chest
while M.treasure_left>1 do M.tick() end;assert(M.phase=='treasure' and not M.ended)
M.tick();assert(M.ended and s.status=='victory' and second.status=='victory' and chest.removed and left.removed)
left:emit('单位-死亡');assert(server['thief.trophy.d5']=='1' and not s.treasure and not treasure.start(M,s,'AY03'))
print('PASS: multiplayer final boss, both postgame routes, ownership, timed challenges, duplicate callbacks, reload/recovery, synchronized bonus updates and exact 900-second close')

