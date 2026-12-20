package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local loads,applied={},{}
package.preload['jass.storm']=function()return {load=function(path)
 loads[path]=(loads[path] or 0)+1
 if path==[[custom\valid.mdx]]then return 'MDLXvalidated-test' end
 local f=io.open('resource/'..path:gsub(string.char(92),'/'),'rb')
 if f then local b=f:read('a');f:close();return b end
end}end
package.preload['jass.japi']=function()return {SetUnitModel=function(handle,path)handle.model=path;applied[#applied+1]=path end}end
local M=require 'game.map.thief.monster_models'
local function unit()
 return {handle={},values={hp=123,attack=45,reward=7},set_size=function(self,value)self.scale=value end,
  set_high=function(self,value)self.height=value end}
end
local a=unit()
M.apply(a,{thief_reference_id='gw12',['模型']=[[Units/Creeps/tuskar/tuskar]],['模型大小']=1.4})
assert(a.handle.model:lower()==[[units\creeps\tuskar\tuskar.mdx]] and not a.thief_model_fallback)
assert(a.scale==1.4,'Reference scale must be preserved')
M.apply(a,{thief_reference_id='ga01',['模型']=[[Objects\InventoryItems\PotofGold\PotofGold.mdl]],['模型大小']=1.8})
assert(a.handle.model:find('PotofGold',1,true),'Objects model paths cannot fall back to the common unit template')
M.apply(a,{thief_reference_id='gb00',['模型']=[[buildings\undead\HauntedMine\HauntedMine.mdl]]})
assert(a.handle.model:find('HauntedMine',1,true),'Buildings paths are supported')
local model,fallback=M.resolve([[custom/valid.MDX]])
assert(model==[[custom\valid.mdx]] and not fallback,'Nested custom MDX resources are validated and supported')
local loaded=loads[ [[custom\valid.mdx]] ];M.resolve([[custom/valid.mdx]])
assert(loads[ [[custom\valid.mdx]] ]==loaded,'Resource validation is cached')
local count=0
for id,profile in pairs(M.catalog)do
 local raw={thief_reference_id=id,['名字']=profile.name,['模型']=profile.requested}
 local u=unit();M.apply(u,raw)
 assert(u.handle.model:lower()==profile.model:lower(),'Each reference monster has an explicit available presentation: '..id)
 assert(u.scale==profile.scale and u.thief_model_profile==id,'Reference identity/scale are preserved: '..id)
 assert(u.values.hp==123 and u.values.attack==45 and u.values.reward==7,'Presentation cannot mutate combat or rewards')
 assert(u.thief_model_requested==profile.requested and u.thief_model_resolved==u.handle.model)
 count=count+1
end
assert(count==89)
local spider=unit();M.apply(spider,{thief_reference_id='gg01',['模型']='bossmx01.mdx',['模型大小']=.5})
assert(spider.handle.model:find('Spider',1,true) and spider.scale==.5 and spider.thief_model_fallback)
local boss=unit();M.apply(boss,{['名字']='巨型蜘蛛',['模型']='bossmx01.mdx'})
assert(boss.thief_model_profile=='Gc01' and boss.scale==3.5,'A shared missing mesh cannot confuse boss and small-spider scales')
local dragon=unit();M.apply(dragon,{thief_reference_id='gbc5',['高度']=300})
assert(dragon.handle.model:find('FrostWyrm',1,true) and dragon.height==300)
local small=unit();M.apply(small,{thief_reference_id='gba3',['名字']='小宝箱',['模型']='missing-chest.mdx'})
local big=unit();M.apply(big,{thief_reference_id='gba2',['名字']='奖励宝箱',['模型']='missing-chest.mdx'})
assert(small.handle.model=='305.mdx' and big.handle.model=='491.mdx','The existing verified chest assets remain distinct')
local unknown=unit();M.apply(unknown,{['模型']='absent-unit.mdx',['模型大小']=0})
assert(unknown.handle.model==M.default_model and unknown.scale==1 and unknown.thief_model_fallback)
assert(M.normalize('C:/bad/model.mdx')==nil and M.normalize('../bad.mdx')==nil)
local effect,missing=M.effect('missing/subdir/projectile.mdx',[[Abilities\Weapons\Arrow\ArrowMissile.mdl]])
assert(effect:find('ArrowMissile',1,true) and missing,'Unavailable nested custom paths cannot become invisible effects')
effect,missing=M.effect([[Abilities\Spells\Human\Thunderclap\ThunderClapCaster.mdl]])
assert(effect:find('ThunderClapCaster',1,true) and not missing)
assert(M.effect(nil,'absent-fallback.mdx')==M.default_effect,'The final effect fallback is a verified native asset')
print('PASS: 89 explicit monster presentations, original reference scales, mixed-case/native/object/building/custom paths, visible missing-asset fallbacks, existing chests and unchanged gameplay values')
