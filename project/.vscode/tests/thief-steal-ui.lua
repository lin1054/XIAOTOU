package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local handler,calls=nil,{}
local owner={}
game={player={self=owner},instance={}}
local float={format=function(n)return string.format('%.12g',n)end,show=function(data)calls[#calls+1]=data end}
package.loaded['界面.预置.参考漂浮文字']=float
package.loaded['jass.message']={unit_overhead=function()return 100 end}
function game.instance:event_path() return function(name)
 assert(name=='小偷-偷钱飘字');return function(fn)handler=fn end
end end
dofile('map/script/界面/预置/偷钱收益.lua')
local position={get=function()return 100,200,0 end}
local hero={handle={},get_point=function()return position end,get_real_size=function()return 1.5 end,get_high=function()return 25 end}
handler(nil,{player={},unit=hero,amount=7.7});assert(#calls==0)
handler(nil,{player=owner,unit=hero,amount=7.7})
handler(nil,{player=owner,unit=hero,amount=2,crit=true,skill=true})
assert(#calls==2 and calls[1]~=calls[2],'Independent attacks must not merge')
assert(calls[1].text=='+7.7' and calls[1].point==position and calls[1].z==175)
assert(calls[1].size==11 and calls[1].duration==2000 and calls[1].speed==60)
assert(calls[2].text=='+2(暴)' and calls[2].size==8.5 and calls[2].duration==1000 and calls[2].speed==90)
hero.is_alive=function()return false end
handler(nil,{player=owner,unit=hero,amount=3,skill=true});assert(#calls==3,'Paid gold on lethal hit remains visible')
hero.removed=true;handler(nil,{player=owner,unit=hero,amount=3});assert(#calls==3)
print('PASS: reference steal appearance, decimal amounts, local ownership, real overhead height, crit marker, skill/attack timing and lethal-hit visibility')