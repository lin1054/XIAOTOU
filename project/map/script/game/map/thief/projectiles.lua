-- 普攻弹道共用现有追踪投射物与命中结算，不额外造成伤害。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local storm=require 'jass.storm'
local MonsterModels=require 'game.map.thief.monster_models'
local P={}
local arrow=[[Abilities\Weapons\Arrow\ArrowMissile.mdl]]
local gold=[[Objects\InventoryItems\PotofGold\PotofGold.mdl]]
-- 原表部分英雄共用弹道或引用未导入素材，使用独立的原生模型区分外观。
local hero_models={
 AB02=[[Abilities\Weapons\ChimaeraAcidMissile\ChimaeraAcidMissile.mdl]],
 AB03=[[Abilities\Weapons\Axe\AxeMissile.mdl]],
 AB04=gold,
 AB08=[[Abilities\Weapons\DemonHunterMissile\DemonHunterMissile.mdl]],
 AB14=[[Abilities\Weapons\Arrow\ArrowMissile.mdl]],
 AB17=[[Abilities\Weapons\FarseerMissile\FarseerMissile.mdl]],
 AB18=[[Abilities\Weapons\WardenMissile\WardenMissile.mdl]],
 AB19=[[Abilities\Weapons\GargoyleMissile\GargoyleMissile.mdl]],
 AB20=[[Abilities\Weapons\NagaArrowMissile\NagaArrowMissile.mdl]],
}
local resolved={}
local function model(path,fallback)
 if not path or path=='' then return fallback end
 if path:find('\\',1,true) then return path end
 -- 自定义素材需确实存在；缺失时使用游戏自带模型，避免发射透明弹道。
 if resolved[path]==nil then resolved[path]=storm.load(path)~=nil end
 return resolved[path] and path or fallback
end
function P.apply(u,path,speed,arc)
 speed=speed and speed>0 and speed or 1500;arc=arc or 0
 local signature=(path or 'melee')..':'..speed..':'..arc
 if u.thief_projectile_signature==signature then return end
 if u.thief_projectile_weapon then u:remove_weapon(u.thief_projectile_weapon);u.thief_projectile_weapon=nil end
 if path then
  local name='小偷弹道:'..signature
  if not game.weapon.get(name) then
   game.weapon.new({name=name,melee=false,attack_range=0,missile_model=path,missile_speed=speed,missile_arc=arc})
  end
  u.thief_projectile_weapon=u:add_weapon(name,10)
 end
 u.thief_projectile_signature=signature
end
function P.hero(s)
 if s.support_mode then P.apply(s.hero,nil);return end
 local id=s.evolutions[#s.evolutions]
 local raw=id and C.heroes[id].raw or C.plan.units['单位类型'].H000
 local path=id and (hero_models[id] or raw['英雄投射物']) or raw['投射物']
 path=s.learning_missile_model or path
 P.apply(s.hero,model(path,gold),raw['投射物速率'] or 1700,raw['投射物弧度'])
end
function P.unit(u,raw)
 local ranged=raw['武器类型']~='近战' and (raw['投射物'] and raw['投射物']~='' or raw['武器类型']=='箭矢')
 P.apply(u,ranged and MonsterModels.effect(raw['投射物'],arrow) or nil,raw['投射物速率'],raw['投射物弧度'])
end
function P.style(raw,style)
 for _,key in ipairs({'投射物','投射物速率','投射物弧度','武器类型','thief_reference_id','模型大小','图标','高度','飞行高度'}) do raw[key]=style[key] end
end
function P.launch(s,target,on_hit)
 local h=s.hero
 if not R.active(s) or s.support_mode or h.removed or not h:is_alive() or not target or target.removed or not target:is_alive() then return end
 local wp=h:get_weapon();local start=h:get_launch_point()
 return game.mover.target({
  -- 与框架普攻弹道一致：回调自行结算伤害，显式声明不关联技能对象。
  source=h,start=start,target=target,path=true,skill=false,
  model=model(wp.missile_model,arrow),speed=wp.missile_speed and wp.missile_speed>0 and wp.missile_speed or 1700,
  size=h:get_real_size(),height=start:distance(target:get_point())*(wp.missile_arc or 0),
  life_time=5,max_distance=5000,
  on_finish=function(self)
   if self.thief_hit then return end;self.thief_hit=true
   if R.active(s) and not s.support_mode and not h.removed and not target.removed and target:is_alive() then on_hit(target) end
  end,
 })
end
return P
