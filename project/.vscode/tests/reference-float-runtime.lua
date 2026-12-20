package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief'
H.begin(M)
local s=H.p.thief
s.opening_talent.options={'thief','bag'}
M.action(H.p,'choose_talent',s.opening_talent.token,1)
local floats,steals={},{}
game.instance:event_path('float-runtime')('UI飘字')(function(_,data)floats[#floats+1]=data end)
game.instance:event_path('steal-runtime')('小偷-偷钱飘字')(function(_,data)steals[#steals+1]=data end)
local target=M.create(s,{['名字']='test',['最大生命值']=1e12,['攻击力']=1},s.hero:get_point())
s.vars['偷钱暴击概率']=100
local before=s.gold
local paid=M.combat.steal(s,target,1,'attack')
assert(s.gold-before==paid and steals[#steals].amount==paid and steals[#steals].crit)
assert(steals[#steals].unit==s.hero and not steals[#steals].skill)
M.combat.steal(s,target,.5)
assert(steals[#steals].unit==target and steals[#steals].skill)
local A=require 'game.map.thief.auxiliary'
s.hero:set('生命',s.hero:get('生命上限')-5)
A.heal(s,100)
assert(floats[#floats].type=='治疗' and floats[#floats].num==5,'Only actual healing gets displayed')
local count=#floats;A.heal(s,100);assert(#floats==count,'Overheal must not create a false gain')
s.stats.combo=100
M.combat.attack(s,target,false)
local combo=false
for _,data in ipairs(floats)do if data.type=='上浮文本' and data.text:find('连击!')then combo=true;assert(data.player==s.player and data.target==target)end end
assert(combo,'Real combo emits the reference status animation')
M.rules.transact(s,{gold=1e9,diamonds=1e6},'test')
local id=M.artifact_stock_order[1]
H.set_fail(true);count=#floats
M.action(H.p,'artifact',id);assert(#floats==count,'Failed physical delivery cannot announce an artifact')
H.set_fail(false);M.action(H.p,'artifact',id)
assert(floats[#floats].type=='获得神器' and floats[#floats].text==M.config.artifacts[id].name)
print('PASS: real combat gold payload equals paid amount, crit and skill anchors, capped heal delta, actual combo and artifact delivery success/failure')
