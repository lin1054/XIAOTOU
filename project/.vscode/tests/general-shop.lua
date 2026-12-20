local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';H.begin(M);local s=M.states[1];local C,R,I=M.config,M.rules,M.interaction
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
local function entry(id)
 for uuid,p in pairs(s.products)do if p.id==id then return p,uuid end end
 error('Missing product: '..id)
end
local slots={gem=9,swallow=10,gloves=11,summon=12}
local count=0
for id,slot in pairs(slots)do
 local p=entry(id);assert(p.store==s.general_shop and s.general_shop.skills[slot]==p.skill,'General shop row mapping: '..id)
 assert(p.skill.owner_player==H.p)
end
for _,p in pairs(s.products)do if p.store==s.general_shop then
 count=count+1;assert(p.id~='exchange' and p.action~='exchange','Manual gold exchange product was removed')
end end
assert(count==4)
for _,slot in ipairs({1,2,3,4,5,6,7,8})do assert(not s.general_shop.skills[slot],'Unused slots stay empty')end
local swallow,token=entry('swallow')
assert(swallow.skill.title:find('20钻石',1,true) and swallow.skill.tip:find('需要持有贪婪宝石Max',1,true))
local diamonds=s.diamonds;M.action(H.p,'shop_buy',token)
assert(not s.special and s.diamonds==diamonds,'Missing max gem cannot start or debit the challenge')
s.gold=1e12;s.diamonds=1e12
local function buy_max_gem()
 local _,uuid=entry('gem');H.advance(130,10);M.action(H.p,'shop_buy',uuid)
 local gem=s.inventory[#s.inventory];assert(gem.id=='gem' and gem.physical.owner==s.hero)
 for _=2,C.equipment.gem.cap do assert(I.use_item(s,gem.uid))end
 M.refresh(s);return gem
end
local gem=buy_max_gem();assert(swallow.skill.tip:find('可以发起吞噬挑战',1,true))
diamonds=s.diamonds;H.advance(130,10);M.action(H.p,'shop_buy',token)
assert(s.special and s.special.kind=='swallow' and s.diamonds==diamonds-C.challenge.swallow_cost,'Shop button enters the existing synchronized swallow challenge')
assert(swallow.skill.tip:find('吞噬挑战进行中',1,true))
M.action(H.p,'shop_buy',token);assert(s.diamonds==diamonds-C.challenge.swallow_cost,'Repeated native clicks cannot charge twice')
assert(R.fail_challenge(s));M.refresh(s)
assert(s.diamonds==diamonds and s.swallowed==0 and not gem.physical.removed,'Failed challenge refunds costs and keeps the max gem')
H.advance(130,10);M.action(H.p,'shop_buy',token)
local steal=s.stats.steal;local boss=s.challenge_units[1];boss:kill()
assert(s.swallowed==1 and gem.physical.removed and #s.inventory==0 and s.stats.steal==steal+C.challenge.swallow_reward+C.equipment.gem.steal[10])
assert(swallow.skill.title:find('1/1',1,true) and not I.buy(s,'gem'))
assert(swallow.skill.tip:find('已达吞噬上限',1,true) and not swallow.skill.title:find('钻石',1,true))
diamonds=s.diamonds;H.advance(130,10);M.action(H.p,'shop_buy',token);assert(s.diamonds==diamonds and not s.special)
print('PASS: general shop top-row gem/swallow, one side gear and chest, no exchange product, synchronized swallow conditions/costs/duplicates/consumption/refunds/cap and live tips')
