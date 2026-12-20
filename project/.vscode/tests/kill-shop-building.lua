local H=dofile('.vscode/tests/inmatch-fixture.lua')
for i=2,4 do H.add_player(i)end
local M=require 'game.map.thief';H.play(M,1,'idle')
local regions=require 'data.region_config'
for _,s in ipairs(M.states)do
 local shop=assert(s.kill_shop_unit);local x,y=shop:get_point():get();local r=regions['杀敌商店'..s.id]
 assert(x==(r[1]+r[3])/2 and y==(r[2]+r[4])/2)
 assert(shop.owner_player==s.player and shop.pathing==false and shop.XLS_data.name=='杀敌商店')
 assert(#s.kill_products==5 and not shop.skills[4])
 assert(shop.thief_custom_shop and not (shop.removed_abilities and shop.removed_abilities.Aneu))
 for _,slot in ipairs({9,10,11,12})do assert(shop.skills[slot])end
end
local s=M.states[1];s.gold=1e9;s.kills=1000000
local function find(action,id)
 for _,uuid in ipairs(s.kill_products)do local p=s.products[uuid];if p.action==action and (id==nil or p.id==id)then return uuid,p end end
end
local uuid=find('research','KA23');local level=s.tech.KA23 or 0
M.action(s.player,'shop_buy',uuid);assert(s.tech.KA23==level+1)
local refresh=find('kill_refresh_auto');M.action(s.player,'shop_buy',refresh)
assert(s.kill_token and #s.kill_products==5+M.config.flow.shops.kill_options)
local buy,p=find('kill_buy');assert(buy);local count=s.kill_shop_total
local token,index=p.id,p.argument;local id=s.kill_options[index]
local cost=M.rules.kill_price(s,id);local kills=s.kills
M.action(M.states[2].player,'shop_buy',buy);assert(s.kill_shop_total==count)
M.action(s.player,'shop_buy',buy)
assert(s.kill_shop_total==count+1 and s.kills==kills-cost and s.kill_options[index]==false)
M.action(s.player,'shop_buy',buy);assert(s.kill_shop_total==count+1,'Stale product UUID cannot buy again')
assert(not s.products[buy] and #s.kill_products==5 and not find('kill_buy'))
-- The one button chooses the cost on the synchronized side, not from stale UI state.
s.kill_refreshes=0;s.kill_refresh_left=2;M.refresh(s)
local paid=find('kill_refresh_auto');local before=s.kills
M.action(s.player,'shop_buy',paid)
assert(s.kills==before-M.config.flow.shops.kill_refresh_cost and s.kill_refreshes==0 and s.kill_refresh_left==2)
M.tick();M.tick()
assert(s.kill_refreshes==1)
local free,entry=find('kill_refresh_auto');assert(entry.skill.title:find('免费刷新',1,true))
before=s.kills;M.action(s.player,'shop_buy',free);assert(s.kills==before and s.kill_refreshes==0)
print('PASS: four shops at configured shop-region centers, nonblocking/owner binding, fixed upgrades, refresh/random purchase, exact cost, foreign/stale request rejection')

-- Head label uses current local state and reuses its control as the countdown changes.
local labels={};local loop
game.player.self=s.player;game.float_font_parent={}
class={text={builder=function(_,data)
 local label={_id=1,text=data.text}
 function label:bind_unit_overhead(unit)self.unit=unit end
 function label:unbind_world()self.unit=nil end
 function label:destroy()self._id=nil end
 function label:set_text(text)self.text=text end
 function label:update_world_position()end
 labels[#labels+1]=label;return label
end}}
ui={loop=function(_,fn)loop=fn end}
dofile('map/script/界面/预置/杀敌商店.lua')
s.kill_refreshes=0;s.kill_refresh_left=2;loop()
assert(#labels==1 and labels[1].unit==s.kill_shop_unit and labels[1].text:find('2秒',1,true))
s.kill_refresh_left=1;loop();assert(#labels==1 and labels[1].text:find('1秒',1,true))
s.kill_refreshes=1;loop();assert(labels[1].text:find('免费刷新（1次）',1,true))
s.status='victory';loop();assert(not labels[1]._id)
print('PASS: merged paid/free refresh, timed recovery, no payment when free, overhead countdown reuse and settlement cleanup')
