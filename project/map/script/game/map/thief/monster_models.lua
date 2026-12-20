-- Monster presentation only. Missing custom reference assets use explicit,
-- MPQ-verified native equivalents; no inference from the units\ prefix.
local storm=require 'jass.storm'
local japi=require 'jass.japi'
local M={}
-- Requested paths describe the reference; model paths are available alternatives.
M.catalog={
 ["gw01"]={name="食尸鬼(第1波)",requested="units\\undead\\Ghoul\\Ghoul",model="units\\undead\\Ghoul\\Ghoul",scale=1},
 ["gw02"]={name="森林狼(第2波)",requested="units\\creeps\\TimberWolf\\TimberWolf",model="units\\creeps\\TimberWolf\\TimberWolf",scale=1},
 ["gw03"]={name="狗头人(第3波)",requested="units\\creeps\\Kobold\\Kobold",model="units\\creeps\\Kobold\\Kobold",scale=1},
 ["gw04"]={name="豺狼人(第4波)",requested="units\\creeps\\Gnoll\\Gnoll",model="units\\creeps\\Gnoll\\Gnoll",scale=1},
 ["gw05"]={name="鱼人(第5波)",requested="units\\creeps\\Murloc\\Murloc",model="units\\creeps\\Murloc\\Murloc",scale=1},
 ["gw06"]={name="森林巨魔(第6波)",requested="units\\creeps\\ForestTroll\\ForestTroll",model="units\\creeps\\ForestTroll\\ForestTroll",scale=1},
 ["gw07"]={name="半人马(第7波)",requested="units\\creeps\\Centaur\\Centaur",model="units\\creeps\\Centaur\\Centaur",scale=1},
 ["gw08"]={name="萨特(第8波)",requested="units\\creeps\\Satyr\\Satyr",model="units\\creeps\\Satyr\\Satyr",scale=1},
 ["gw09"]={name="熊怪(第9波)",requested="units\\creeps\\Furbolg\\Furbolg",model="units\\creeps\\Furbolg\\Furbolg",scale=1},
 ["gw10"]={name="雪怪(第10波)",requested="units\\creeps\\Wendigo\\Wendigo",model="units\\creeps\\Wendigo\\Wendigo",scale=1},
 ["gw11"]={name="食人魔(第11波)",requested="units\\creeps\\Ogre\\Ogre",model="units\\creeps\\Ogre\\Ogre",scale=1},
 ["gw12"]={name="海象人(第12波)",requested="Units\\Creeps\\tuskar\\tuskar",model="Units\\Creeps\\tuskar\\tuskar",scale=1},
 ["gw13"]={name="鹰身女妖(第13波)",requested="units\\creeps\\Harpy\\Harpy",model="units\\creeps\\Harpy\\Harpy",scale=1},
 ["gw14"]={name="岩石傀儡(第14波)",requested="units\\creeps\\RockGolem\\RockGolem",model="units\\creeps\\RockGolem\\RockGolem",scale=1},
 ["gw15"]={name="亡魂(第15波)",requested="units\\creeps\\Revenant\\Revenant",model="units\\creeps\\Revenant\\Revenant",scale=1},
 ["gw16"]={name="九头蛇(第16波)",requested="Units\\Creeps\\Hydra\\Hydra",model="Units\\Creeps\\Hydra\\Hydra",scale=1},
 ["gw17"]={name="海巨人(第17波)",requested="Units\\Creeps\\SeaGiant\\SeaGiant",model="Units\\Creeps\\SeaGiant\\SeaGiant",scale=1},
 ["gw18"]={name="娜迦战士(第18波)",requested="units\\naga\\NagaMyrmidon\\NagaMyrmidon",model="units\\naga\\NagaMyrmidon\\NagaMyrmidon",scale=1},
 ["gw19"]={name="雷霆蜥蜴(第19波)",requested="units\\creeps\\ThunderLizard\\ThunderLizard",model="units\\creeps\\ThunderLizard\\ThunderLizard",scale=1},
 ["gw20"]={name="绿龙人(第20波)",requested="Units\\Creeps\\DragonSpawnGreen\\DragonSpawnGreen",model="Units\\Creeps\\DragonSpawnGreen\\DragonSpawnGreen",scale=1},
 ["gd01"]={name="小僵尸",requested="9d6e50cf0de17d7c9c77db92cab1b8f8.mdx",model="units/creeps/Zombie/Zombie.mdl",scale=1.5},
 ["gd02"]={name="骷髅",requested="mx (229).mdx",model="units/undead/Skeleton/Skeleton.mdl",scale=1.5},
 ["gd03"]={name="幽魂",requested="DWbantm_xukongzhanglao_qingse.mdx",model="units/undead/Banshee/Banshee.mdl",scale=1.5},
 ["gd04"]={name="神殿步兵",requested="1831cbb4e0092acc19dfe12774db6ce8.mdx",model="units/human/Footman/Footman.mdl",scale=2.5},
 ["gbb1"]={name="幽魂之塔",requested="",model="buildings/undead/Ziggurat/Ziggurat.mdl",scale=1},
 ["gbb3"]={name="坟场",requested="",model="buildings/undead/Graveyard/Graveyard.mdl",scale=1.2},
 ["gbb4"]={name="牺牲深渊",requested="",model="buildings/undead/SacrificialPit/SacrificialPit.mdl",scale=1},
 ["gbb5"]={name="黑色城堡",requested="Necropolis.mdx",model="buildings/undead/Necropolis/Necropolis.mdl",scale=1.2},
 ["gbb6"]={name="神殿",requested="buildings\\other\\SacrificialAltar\\SacrificialAltar",model="buildings\\other\\SacrificialAltar\\SacrificialAltar",scale=2.5},
 ["gbb7"]={name="魔物大厅",requested="EbonBladeBAltar.mdx",model="buildings/undead/TempleOfTheDamned/TempleOfTheDamned.mdl",scale=1.5},
 ["gbc1"]={name="憎恶",requested="units\\undead\\Abomination\\Abomination",model="units\\undead\\Abomination\\Abomination",scale=2},
 ["gbc3"]={name="不死族巫师",requested="",model="units/undead/Necromancer/Necromancer.mdl",scale=3.5},
 ["gbc4"]={name="丧尸",requested="units\\creeps\\Zombie\\Zombie.mdl",model="units\\creeps\\Zombie\\Zombie.mdl",scale=1},
 ["gbc5"]={name="冰霜巨龙",requested="",model="units/undead/FrostWyrm/FrostWyrm.mdl",scale=2},
 ["gbc6"]={name="地穴领主",requested="",model="units/undead/HeroCryptLord/HeroCryptLord.mdl",scale=2.5},
 ["gbc7"]={name="恐惧魔王",requested="",model="units/undead/HeroDreadLord/HeroDreadLord.mdl",scale=2.5},
 ["gbc8"]={name="死亡骑士",requested="",model="units/undead/HeroDeathKnight/HeroDeathKnight.mdl",scale=2.5},
 ["gbc9"]={name="巫妖",requested="",model="units/undead/HeroLich/HeroLich.mdl",scale=2.5},
 ["gb00"]={name="诅咒金矿",requested="buildings\\undead\\HauntedMine\\HauntedMine.mdl",model="buildings\\undead\\HauntedMine\\HauntedMine.mdl",scale=0.75},
 ["gb01"]={name="缠绕金矿",requested="buildings\\nightelf\\EntangledGoldMine\\EntangledGoldMine",model="buildings\\nightelf\\EntangledGoldMine\\EntangledGoldMine",scale=1},
 ["gb02"]={name="制毒师",requested="39ace14ed94f474713779b81a8823756.mdx",model="units/undead/Necromancer/Necromancer.mdl",scale=1.5},
 ["gb03"]={name="积木小孩哥",requested="7b77c29ce8494ee63555259c46d579b5.mdx",model="units/critters/VillagerKid/VillagerKid.mdl",scale=1},
 ["gb04"]={name="部落狼",requested="7c68f07d5fe9df755499cb3f9b444463.mdx",model="units/creeps/TimberWolf/TimberWolf.mdl",scale=1.3},
 ["gb05"]={name="加索克",requested="fc18f74522e331b6514e291f958ce2e8.mdx",model="units/orc/Grunt/Grunt.mdl",scale=1.5},
 ["gb06"]={name="南瓜傀儡",requested="3538af5a23a0365f819b1ec19608135b.mdx",model="units/creeps/RockGolem/RockGolem.mdl",scale=1},
 ["gba1"]={name="金矿首领",requested="AAS (389).mdx",model="units/creeps/Kobold/Kobold.mdl",scale=1},
 ["gba2"]={name="奖励宝箱",requested="3fdeda5ebeb347acb119e055071c75dd.mdx",model="491.mdx",scale=1.5},
 ["gba3"]={name="小宝箱",requested="5edbfe14f2fb1d2abb351c723db5a48a.mdx",model="305.mdx",scale=1.5},
 ["Gc01"]={name="巨型蜘蛛",requested="bossmx01.mdx",model="units/creeps/Spider/Spider.mdl",scale=3.5},
 ["Gc02"]={name="超控法老",requested="bossmx02.mdx",model="units/undead/HeroLich/HeroLich.mdl",scale=3.5},
 ["Gc03"]={name="裁决者",requested="bossmx03.mdx",model="units/demon/Pitlord/Pitlord.mdl",scale=3.5},
 ["Gc04"]={name="机械傀儡",requested="bossmx04.mdx",model="units/creeps/IronGolem/IronGolem.mdl",scale=3.5},
 ["Gc05"]={name="狂暴古尔丹",requested="bossmx05.mdx",model="units/demon/Warlock/Warlock.mdl",scale=3.5},
 ["gg01"]={name="小蜘蛛",requested="bossmx01.mdx",model="units/creeps/Spider/Spider.mdl",scale=0.5},
 ["ga01"]={name="黄金怪",requested="Objects\\InventoryItems\\PotofGold\\PotofGold.mdl",model="Objects\\InventoryItems\\PotofGold\\PotofGold.mdl",scale=1.8},
 ["ga02"]={name="木材怪",requested="Objects\\InventoryItems\\BundleofLumber\\BundleofLumber.mdl",model="Objects\\InventoryItems\\BundleofLumber\\BundleofLumber.mdl",scale=1.8},
 ["ga03"]={name="杀敌怪",requested="units\\undead\\Skeleton\\Skeleton.mdl",model="units\\undead\\Skeleton\\Skeleton.mdl",scale=1.8},
 ["ga04"]={name="上限怪",requested="c33a8987e11608c1884173daeb4f2270.mdx",model="units/creeps/OgreMagi/OgreMagi.mdl",scale=1.5},
 ["ga05"]={name="强化怪",requested="baf62d9d6245c6c29ef64b61477d946b.mdx",model="units/nightelf/MountainGiant/MountainGiant.mdl",scale=1.8},
 ["ga06"]={name="技能怪",requested="0d7037ca7b13afd0a85c854ed9bde8c9.mdx",model="units/human/Sorceress/Sorceress.mdl",scale=1.8},
 ["ga07"]={name="一转怪",requested="pixv-siwen_模型展示动5w.mdx",model="units/creeps/Magnataur/Magnataur.mdl",scale=1.7},
 ["ga08"]={name="二转怪",requested="e83fa03066bcc749015b5705e93f35a0.mdx",model="units/demon/Infernal/Infernal.mdl",scale=1.45},
 ["ga09"]={name="宝石吞噬怪",requested="f14b3a39e960bd6254388746717c90ca.mdx",model="units/creeps/FelstalkerPurple/FelstalkerPurple.mdl",scale=1.45},
 ["ga10"]={name="海克斯",requested="5a9ce4b13f9f8729e42ddbb3fe8afce0.mdx",model="units/creeps/HeroTinker/HeroTinker.mdl",scale=1.45},
 ["ga11"]={name="奖励怪",requested="AAS (389).mdx",model="units/creeps/Kobold/Kobold.mdl",scale=1.45},
 ["ga12"]={name="主线怪",requested="Objects\\InventoryItems\\PotofGold\\PotofGold.mdl",model="Objects\\InventoryItems\\PotofGold\\PotofGold.mdl",scale=1.8},
 ["gbd1"]={name="黑蜘蛛",requested="",model="units/creeps/Spider/Spider.mdl",scale=1.3},
 ["gbd2"]={name="绞肉车",requested="",model="units/undead/MeatWagon/MeatWagon.mdl",scale=1.3},
 ["gbd3"]={name="恐怖之狼",requested="",model="units/creeps/TimberWolf/TimberWolf.mdl",scale=1.3},
 ["gbd4"]={name="海巨人",requested="",model="units/creeps/SeaGiant/SeaGiant.mdl",scale=1},
 ["gbd5"]={name="花岗岩傀儡",requested="",model="units/creeps/RockGolem/RockGolem.mdl",scale=1},
 ["gbd6"]={name="狂暴守卫",requested="",model="units/demon/Felgaurd/Felgaurd.mdl",scale=1.5},
 ["gbd7"]={name="达拉内尔",requested="",model="units/creeps/Unbroken/Unbroken.mdl",scale=1.5},
 ["gbd8"]={name="狗头人",requested="",model="units/creeps/Kobold/Kobold.mdl",scale=1.9},
 ["gbd9"]={name="龙龟",requested="",model="units/creeps/DragonSeaTurtle/DragonSeaTurtle.mdl",scale=0.8},
 ["gbe1"]={name="超猩猩",requested="2f22476df5a862269d0624006a84c1a6.mdx",model="units/creeps/Furbolg/Furbolg.mdl",scale=1.3},
 ["gbe2"]={name="偷家猎人",requested="43c572562a070ca97e71c3a37ea30523.mdx",model="units/nightelf/Huntress/Huntress.mdl",scale=0.8},
 ["gbe3"]={name="伏地兽",requested="7370e7f26bdd76d0b1539eb23cb8cfc4.mdx",model="units/creeps/SludgeMonster/SludgeMonster.mdl",scale=0.8},
 ["Hc07"]={name="烈焰狂暴",requested="GW (22).mdx",model="units/creeps/LavaSpawn/LavaSpawn.mdl",scale=2.5},
 ["hc08"]={name="阴阳师",requested="GW (159).mdx",model="units/orc/SpiritWalker/SpiritWalker.mdl",scale=2},
 ["hc14"]={name="阴阳师-变异",requested="13.mdx",model="units/undead/Shade/Shade.mdl",scale=2},
 ["hc09"]={name="战利品怪",requested="mx (100).mdx",model="units/creeps/Kobold/Kobold.mdl",scale=2},
 ["hc10"]={name="小软",requested="u_dalaranreject.mdx",model="units/creeps/SludgeMonster/SludgeMonster.mdl",scale=2},
 ["hc11"]={name="焦岩之主",requested="mx (130).mdx",model="units/demon/Infernal/Infernal.mdl",scale=2},
 ["hc15"]={name="永夜之主",requested="units\\nightelf\\EvilIllidan\\IllidanEvil",model="units\\nightelf\\EvilIllidan\\IllidanEvil",scale=2},
 ["Hc16"]={name="破坏者-绿魔",requested="mx (48).mdx",model="units/demon/Pitlord/Pitlord.mdl",scale=2.5},
 ["Hc17"]={name="破坏者-埃及法老",requested="mx (59).mdx",model="units/undead/HeroLich/HeroLich.mdl",scale=2.5},
 ["Hc18"]={name="破坏者-运动员",requested="mx (60).mdx",model="units/orc/HeroBladeMaster/HeroBladeMaster.mdl",scale=2.5},
 ["Hc19"]={name="破坏者-机械师",requested="mx (55).mdx",model="units/creeps/HeroTinker/HeroTinker.mdl",scale=2.5},
}
local safe_effects={
 [[Abilities\Spells\Human\Thunderclap\ThunderClapCaster.mdl]],
 [[Abilities\Spells\Other\Doom\DoomDeath.mdl]],
 [[Abilities\Spells\Human\FlameStrike\FlameStrike1.mdl]],
 [[Abilities\Spells\Undead\Impale\ImpaleHitTarget.mdl]],
 [[Abilities\Spells\Other\Monsoon\MonsoonBoltTarget.mdl]],
 [[Abilities\Spells\Orc\Shockwave\ShockwaveMissile.mdl]],
 [[Abilities\Spells\Undead\DeathCoil\DeathCoilMissile.mdl]],
 [[Abilities\Weapons\Arrow\ArrowMissile.mdl]],
 [[Abilities\Weapons\DemonHunterMissile\DemonHunterMissile.mdl]],
 [[Abilities\Weapons\FarseerMissile\FarseerMissile.mdl]],
}
function M.normalize(value)
 if type(value)~='string' or value=='' then return nil end
 value=value:gsub('/',string.char(92)):gsub('^%s+',''):gsub('%s+$','')
 if value=='' or value:find(':',1,true) or value:find('..',1,true) then return nil end
 if value:sub(-4):lower()=='.mdl' then value=value:sub(1,-5)..'.mdx'
 elseif value:sub(-4):lower()=='.mdx' then value=value:sub(1,-5)..'.mdx'
 else value=value..'.mdx' end
 return value
end
local native,custom,by_id,by_name,by_requested={},{},{},{},{}
M.native_paths={};M.custom_paths={'305.mdx','491.mdx'}
local function add_native(value)
 value=M.normalize(value);if not value then return end
 local key=value:lower()
 if not native[key] then native[key]=value;M.native_paths[#M.native_paths+1]=value end
end
for id,profile in pairs(M.catalog) do
 profile.id=id;profile.model=M.normalize(profile.model)
 by_id[id:lower()]=profile;by_name[profile.name]=profile
 local requested=M.normalize(profile.requested)
 if requested then by_requested[requested:lower()]=profile end
 if profile.model~='305.mdx' and profile.model~='491.mdx' then add_native(profile.model) end
end
for _,model in ipairs(safe_effects) do add_native(model) end
table.sort(M.native_paths)
for _,model in ipairs(M.custom_paths) do custom[model:lower()]=model end
local cache={}
local function available(value)
 local model=M.normalize(value);if not model then return end
 local key=model:lower()
 if native[key] then return native[key] end
 if cache[key]==nil then
  local data=storm.load(model)
  cache[key]=type(data)=='string' and data:sub(1,4)=='MDLX' and model or false
 end
 return cache[key] or nil
end
local function profile_for(value,raw)
 raw=raw or {}
 local id=raw.thief_reference_id or raw.id
 if type(id)=='string' and by_id[id:lower()] then return by_id[id:lower()] end
 local name=raw['名字'] or raw['怪物名字'] or raw.name
 if type(name)=='string' then
  name=name:gsub('^%b[]',''):gsub('·第%d+波BOSS$','')
  if by_name[name] then return by_name[name] end
 end
 local model=M.normalize(value)
 if model then return by_requested[model:lower()] end
end
M.default_model=[[units\undead\Ghoul\Ghoul.mdx]]
M.default_effect=[[Abilities\Spells\Other\Doom\DoomDeath.mdx]]
function M.resolve(value,raw)
 local profile=profile_for(value,raw)
 local found=available(value)
 if found then return found,false,profile end
 if profile then
  found=available(profile.model)
  if found then return found,true,profile end
 end
 return available(M.default_model) or M.default_model,true,profile
end
function M.effect(value,fallback)
 local found=available(value)
 if found then return found,false end
 return available(fallback) or available(M.default_effect) or M.default_effect,true
end
function M.apply(unit,raw)
 raw=raw or {}
 local requested=raw['模型']
 local model,fallback,profile=M.resolve(requested,raw)
 japi.SetUnitModel(unit.handle,model)
 local scale=tonumber(raw['模型大小'] or raw['模型缩放'] or profile and profile.scale) or 1
 if scale<=0 or scale~=scale or scale==math.huge then scale=1 end
 unit:set_size(scale)
 local high=tonumber(raw['高度'])
 if high and high==high and math.abs(high)<math.huge and type(unit.set_high)=='function' then unit:set_high(high) end
 unit.thief_model_requested=requested
 unit.thief_model_resolved=model
 unit.thief_model_fallback=fallback
 unit.thief_model_profile=profile and profile.id
 unit.thief_model_scale=scale
 return model,fallback
end
return M
