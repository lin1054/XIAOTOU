package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local H=dofile('.vscode/tests/inmatch-fixture.lua')
local original=H.enemy.create_unit
function H.enemy:create_unit(...)
 local u=original(self,...);u.removed_abilities={}
 function u:remove_ability(id)self.removed_abilities[id]=true end
 return u
end
local M=require 'game.map.thief';H.begin(M);local s=M.states[1];local R,C=M.rules,M.config
s.opening_talent.options={'thief','bag'};M.action(H.p,'choose_talent',s.opening_talent.token,1)
M.spawn_timer:remove();M.phase='waves';M.wave=1;M.remaining=100000;M.elapsed=199;s.elapsed=199
H.advance(1000);assert(#s.resource_units==0 and s.resource_cooldowns.gold==400,'Cooldown automatically schedules one delayed batch')
M.resource_tick(s);assert(not M.resource(s,'gold'),'Auto tick and manual input cannot schedule the same cooldown twice')
H.advance(1000);assert(#s.resource_units==15,'Gold, wood and kill batches arrive at the configured first cooldown')
local resource=s.resource_units[1];assert(resource.thief_resource_expires==game.clock()+60000)
local levels=s.resource_levels.gold;H.advance(58000);assert(not resource.removed and s.resource_levels.gold==levels)
H.advance(2000);assert(resource.removed and resource.thief_skip_rewards,'Automatic resource batches expire after 60 seconds')
for _,id in ipairs({'gba2','gba3'}) do
 local u=M.create(s,C.plan.units['怪物'][id],s.hero:get_point())
 assert(u:get('移动速度')==0 and u:has_restriction('定身') and u.removed_abilities.Amov,'Both chest sizes lose native movement capability')
end
s.choices={};R.enqueue(s,'skill');local ordinary=s.choices[1];R.enqueue(s,'evolution');R.enqueue(s,'reward_chest')
local evo=R.kind_offer(s,'evolution');local old=evo.id
assert(R.reroll(s,old) and evo.id~=old and not R.choose_evolution(s,old,1),'Evolution reroll validates its own token behind other rewards')
assert(not R.choose_chest(s,evo.id,1),'Dedicated actions reject the other window token')
assert(R.choose_evolution(s,evo.id,1) and #s.evolutions==1 and s.choices[1]==ordinary,'Hero choice settles independently')
assert(not R.choose_evolution(s,evo.id,1),'Repeated hero selection cannot award twice')
local chest=R.chest_offer(s);chest.options={'upgrade'}
assert(R.choose_chest(s,chest.id,1) and R.upgrade_offer(s) and s.choices[1]==ordinary)
assert(not R.choose_chest(s,chest.id,1),'Repeated chest selection cannot award twice')
print('PASS: automatic resource timing/count/lifetime, duplicate prevention, native chest movement disabled and independent hero/chest token settlement')

package.loaded['ui.client.util']=nil;package.loaded['ui.server.util']=nil
local U=dofile('.vscode/tests/inmatch-ui.lua');s=U.player.thief;s.choices={};game.thief.phase='waves'
R.enqueue(s,'skill');ordinary=s.choices[1];R.enqueue(s,'reward_chest');R.enqueue(s,'evolution')
local views=setmetatable({},{__index=function(_,role) for _,f in ipairs(U.frames) do if f.role==role then return f end end end})
U.loops[1]();assert(views['evolution-choice'].shown and (not views['chest-choice'] or not views['chest-choice'].shown) and not views['growth-choice'].shown,'Evolution opens automatically in an independent panel')
local function click(panel,action)
 local card;for _,f in ipairs(U.frames) do if f.parent==panel and f.icon and f.shown then card=card or f end end
 assert(card);local before=#U.messages;card.on_button_clicked();card.on_button_clicked()
 assert(#U.messages==before+1 and U.messages[#U.messages].params[1]==action,'Window dispatches its own synchronized action once')
 return U.messages[#U.messages].params
end
local choice=click(views['evolution-choice'],'choose_evolution');assert(R.choose_evolution(s,choice[2],choice[3]));U.loops[1]()
assert(views['chest-choice'].shown and not views['evolution-choice'].shown and not views['growth-choice'].shown)
choice=click(views['chest-choice'],'choose_chest');assert(R.choose_chest(s,choice[2],choice[3]));U.loops[1]()
assert(not views['chest-choice'].shown and s.choices[1]==ordinary,'Automatic windows never consume the unrelated skill offer')
print('PASS: evolution and chest auto-open distinct UI instances with independent pending state, correct actions and no overlapping choice windows')
