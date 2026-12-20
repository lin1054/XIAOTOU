local H=dofile('.vscode/tests/inmatch-fixture.lua')
for i=2,4 do H.add_player(i) end
local M=require 'game.map.thief';H.play(M)
local R,C,I=M.rules,M.config,M.interaction
local regions=require 'data.region_config'
for _,s in ipairs(M.states) do
 local r=regions['主线任务'..s.id];local x,y=s.main_shop:get_point():get()
 assert(x==(r[1]+r[3])/2 and y==(r[2]+r[4])/2)
 for _,shop in ipairs({s.main_shop,s.artifact_shop}) do
  assert(shop.owner_player==s.player and shop.pathing==false)
  assert(shop.thief_custom_shop)
 end
 for _,shop in ipairs({s.general_shop,s.tech_shop,s.kill_shop_unit,s.main_shop,s.artifact_shop}) do
  for _,ability in ipairs({'Asid','Asud','Apit','Aneu','Ane2'}) do
   assert(not (shop.removed_abilities and shop.removed_abilities[ability]),'Do not strip initialized neutral shop abilities at runtime: '..ability)
  end
 end
 local count=0
 for _,entry in pairs(s.products) do if entry.store==s.artifact_shop then
  count=count+1;assert(entry.action=='blind_box' or entry.action=='artifact' and s.artifact_stock[entry.id])
  if entry.action=='artifact' then assert(entry.skill.tooltip_artifact and entry.skill.tooltip_artifact_id==entry.id and entry.skill.thief_state==s) end
 end end
 assert(count==#M.artifact_stock_order+1)
end
local s=M.states[1]
local function find(action)
 for uuid,p in pairs(s.products) do if p.action==action then return uuid,p end end
end
local main=find('challenge');M.action(s.player,'shop_buy',main)
assert(s.challenge~='running','Locked main challenge cannot be started from store')
R.building(s,'mine');H.advance(150);M.action(s.player,'shop_buy',main)
assert(s.challenge=='running','Unlocked main challenge starts through store')
local auto=find('auto');M.action(s.player,'shop_buy',auto);assert(s.auto)
H.advance(150);M.action(s.player,'shop_buy',auto);assert(not s.auto and s.challenge=='cooldown')
local uuid,p=find('artifact');s.diamonds=0;M.action(s.player,'shop_buy',uuid)
assert(not s.artifacts[p.id],'Unaffordable purchase rejected')
s.diamonds=1e9;H.advance(150);local before=s.diamonds
M.action(M.states[2].player,'shop_buy',uuid);assert(s.diamonds==before and not s.artifacts[p.id])
M.action(s.player,'shop_buy',uuid)
assert(s.artifacts[p.id]==1 and s.diamonds==before-C.artifacts[p.id].price)
assert(s.inventory[#s.inventory].physical.owner==s.hero)
local blind=find('blind_box');before=s.diamonds;local price=R.blind_price(s)
M.action(s.player,'shop_buy',blind)
assert(s.blind_bought==1 and s.diamonds==before-price)
local added,removed=0,0
local add=s.artifact_shop.add_sell;local remove=s.artifact_shop.remove_skill
function s.artifact_shop:add_sell(...)added=added+1;return add(self,...)end
function s.artifact_shop:remove_skill(...)removed=removed+1;return remove(self,...)end
for i=1,100 do s.gold=s.gold+1;I.refresh_progression_products(s) end
assert(added==0 and removed==0,'Text refresh must reuse shop skills')
package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua')
for _,name in ipairs({'主线商店','神器商店'}) do
 local found=false
 for _,f in ipairs(U.frames) do if f.caption and f.caption.text==name and f.on_button_clicked then
  f.on_button_clicked();local msg=U.messages[#U.messages]
  assert(msg.params[1]=='select_shop' and msg.params[2]==(name=='主线商店' and 'main' or 'artifact'));found=true;break
 end end
 assert(found,'Sidebar shop navigation missing: '..name)
end
print('PASS: four-player main/artifact buildings, owned products, unlock/auto challenge, purchase cost and real inventory, blind box, stable refresh and sidebar navigation')
