local H=dofile('.vscode/tests/inmatch-fixture.lua')
local M=require 'game.map.thief';local P=require 'game.map.thief.projectiles'
H.play(M);local s=M.states[1];local h=s.hero
assert(not h:get_weapon():is_melee() and h:get_weapon().missile_speed==1700)
assert(h:get_weapon().missile_model==M.config.plan.units['单位类型'].H000['投射物'])
local original=h.thief_projectile_weapon;M.refresh(s)
assert(h.thief_projectile_weapon==original,'Refreshing must not stack projectile weapons or change attack range')
local models={};local paths={h:get_weapon().missile_model}
for _,id in ipairs(M.config.hero_order) do
 s.evolutions={id};M.refresh(s)
 local wp=h:get_weapon();assert(not wp:is_melee() and wp.missile_speed>0)
 assert(not models[wp.missile_model],'Every evolved hero must have a distinct projectile: '..id)
 models[wp.missile_model]=id;paths[#paths+1]=wp.missile_model
 assert(#h._weapons==1 and h:get('攻击距离')==M.config.hero.range,'Evolution must replace only its own weapon and preserve range')
end
s.evolutions={'AB01','AB09'};M.refresh(s)
assert(h:get_weapon().missile_model==M.config.heroes.AB09.raw['英雄投射物'],'The latest evolution controls the projectile')
h:kill();h:revive(s.home);M.refresh(s);assert(not h:get_weapon():is_melee())
s.support_mode=true;M.refresh(s);assert(h:get_weapon():is_melee() and #h._weapons==0,'Support sheep drops the hero projectile')
local raw={['名字']='projectile test',['最大生命值']=100,['攻击力']=10,['投射物']='missing-custom.mdx',['投射物速率']=900,['武器类型']='箭矢'}
local ranged=M.create(s,raw,h:get_point());assert(not ranged:get_weapon():is_melee() and ranged:get_weapon().missile_speed==900)
assert(ranged:get_weapon().missile_model:find('ArrowMissile',1,true),'Missing custom assets use a visible native fallback')
P.style(raw,{['武器类型']='近战'});P.unit(ranged,raw);assert(ranged:get_weapon():is_melee())
for id,d in pairs(M.config.plan.units['怪物']) do
 local u=H.unit(H.enemy,id,h:get_point());P.unit(u,d)
 if d['武器类型']=='近战' then assert(u:get_weapon():is_melee()) end
 if not u:get_weapon():is_melee() then paths[#paths+1]=u:get_weapon().missile_model;assert(u:get_weapon().missile_speed>0) end
end
-- Exercise the actual multi-attack path; the fixture advances flight time explicitly.
s.support_mode=false;s.evolutions={'AB01'};s.heroes={};s.skills={};s.auxiliary={};s.artifact_names={}
s.stats.multishot_bonus=2;s.stats.multishot_damage=50;s.stats.combo=0;M.refresh(s)
h:set_point_mover2(H.point(10000,10000))
local function enemy(x,y)
 return M.create(s,{['名字']='multi target',['最大生命值']=1e9,['攻击力']=1},H.point(x,y))
end
local primary=enemy(10400,10000);local extras={enemy(10400,10100),enemy(10400,10200),enemy(10400,10300)}
local first=#H.projectiles+1;local attack=h:get('攻击');M.combat.attack(s,primary,false)
assert(#H.projectiles==first+2,'Three selected extra targets each receive one projectile')
local fired=h:get_weapon().missile_model
for i,u in ipairs(extras) do
 assert(not u.last_damage,'Multi-attack cannot damage a target before impact')
 local shot=H.projectiles[first+i-1];assert(shot.target==u and shot.source==h and shot.model==fired and shot.speed==1700)
end
s.evolutions={'AB09'};M.refresh(s);assert(h:get_weapon().missile_model~=fired)
extras[3]:kill()
local steal=M.combat.steal;local steals=0
M.combat.steal=function(...) steals=steals+1;return steal(...) end
H.advance(400,10)
assert(steals==2,'Only the two live targets trigger multi-arrow steal on impact')
for i=1,2 do
 local u=extras[i];assert(#u.damage_events==1 and u.last_damage.thief_tag=='multi' and u.last_damage.thief_secondary and not u.last_damage.common_attack)
 assert(u.last_damage.damage==attack*1.5,'Multi-arrow retains its launch-time damage snapshot')
 H.projectiles[first+i-1]:on_finish();assert(#u.damage_events==1,'Repeated finish callbacks cannot hit twice')
end
assert(not extras[3].last_damage and #H.projectiles==first+2,'Dead targets are skipped and secondary hits do not launch recursive multi-attacks')
M.combat.steal=steal
local current=enemy(10400,10400);local called=0;local shot=P.launch(s,current,function() called=called+1 end)
assert(shot.model==h:get_weapon().missile_model and shot.model~=fired,'The next volley uses the evolved hero model')
current:remove();shot:on_finish();assert(called==0,'Removed targets cannot receive hits')
local ended=enemy(10400,10500);shot=P.launch(s,ended,function() called=called+1 end)
local status=s.status;s.status='victory';shot:on_finish();assert(called==0,'Settlement blocks in-flight secondary hits');s.status=status
-- Phantom quiver retains the shared multi-arrow path.
s.skills={};s.artifact_names['幻影箭袋']=true;s.attacks=10
local count=0;for _,u in ipairs(H.units) do if u.owner==H.enemy and u~=primary and not u.removed and u:is_alive() and u:get_point():distance(primary:get_point())<=800 then count=count+1 end end
first=#H.projectiles+1;M.combat.attack(s,primary,false)
assert(#H.projectiles-first+1==math.min(count,45),'Phantom quiver emits one real projectile per available extra target')
print('PASS: real multi-arrow fan-out, hero model/speed snapshots, delayed damage/steal, one hit, dead/removed/settled guards, nonrecursive secondary hits, phantom quiver')
-- Optional: verify models against the installed game's MPQs, without modifying them.
if arg[1] and arg[2] then
 local tool,game_dir=arg[1],arg[2]
 package.path=tool..'/script/?.lua;'..tool..'/script/?/init.lua;'..package.path
 package.cpath=tool..'/bin/?.dll;'..package.cpath
 local ok,fs=pcall(require,'bee.filesystem');if not ok then require('filesystem');fs=_G.fs end
 local storm=require 'ffi.stormlib';local archives={}
 for _,name in ipairs({'War3Patch.mpq','War3xLocal.mpq','War3x.mpq','war3.mpq'}) do
  archives[#archives+1]=assert(storm.open(fs.path(game_dir..'/'..name),true))
 end
 for _,path in ipairs(paths) do
  local found=false;local asset=path:gsub('%.mdl$','.mdx')
  for _,archive in ipairs(archives) do if archive:load_file(asset) then found=true;break end end
  local f=io.open('resource/'..path,'rb');if f then f:close();found=true end
  assert(found,'Projectile model does not exist in game or project: '..path)
 end
 for _,archive in ipairs(archives) do archive:close() end
 print('PASS: all configured projectile models exist in the installed game or project resources')
end
print('PASS: initial and 20 distinct hero projectiles, evolution replacement, range preservation, revive/support, ranged monster data and missing-model fallback')
