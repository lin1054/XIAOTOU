local root,tool=assert(arg[1]),assert(arg[2])
package.path=tool..'/script/?.lua;'..tool..'/script/?/init.lua;'..package.path
package.cpath=tool..'/bin/?.dll;'..package.cpath
local ok,fs=pcall(require,'bee.filesystem')
if not ok then require('filesystem');fs=_G.fs end
local storm=require('ffi.stormlib')
local map_path=arg[3] or root..'/.vscode/build/new_SLK.w3x'
local archive=assert(storm.open(fs.path(map_path),true))
local paths={
 'script/game/map/thief/learning_v2.lua','script/game/map/thief/config.lua','script/game/map/thief/rules.lua','script/game/map/thief/init.lua','script/game/map/thief/interaction.lua',
 'script/game/map/thief/plan_data.lua','script/game/map/thief/content.lua','script/game/map/thief/formula.lua','script/game/map/thief/flow.lua',
 'script/game/map/thief/effects.lua','script/game/map/thief/rules_v1.lua','script/game/map/thief/engine.lua',
 'script/game/map/thief/combat.lua','script/game/map/thief/monsters.lua','script/界面/小偷局内.lua',
 'script/game/map/thief/experience.lua',
 'script/界面/小偷初版.lua','script/界面/init.lua','script/界面/按键闪烁.lua','script/界面/UI/控制台.lua',
 'script/系统/init.lua','script/系统/机制/复活.lua','script/game/map/player/lumber_hauling.lua',
 'script/table/UnitData.ini','script/界面/预置/偷钱收益.lua','script/界面/预置/init.lua','script/界面/控制台/新技能栏.lua','script/界面/console.lua',
 'script/game/map/thief/talents.lua','script/game/map/thief/auxiliary.lua','script/界面/开局天赋.lua',
 'script/界面/预置/参考漂浮文字.lua','script/界面/预置/UI飘字.lua','script/系统/伤害/base.lua',
 'script/界面/成长选择.lua','script/game/map/player/defense_towers.lua','script/界面/技能测试.lua','script/game/map/thief/skill_test.lua','script/game/map/thief/cut.lua'}
paths[#paths+1]='script/界面/tooltip.lua';paths[#paths+1]='script/界面/技能提示框.lua'
paths[#paths+1]='script/界面/自适应提示框.lua'
paths[#paths+1]='script/界面/难度选择.lua'
paths[#paths+1]='script/game/map/player/hero_init.lua'
paths[#paths+1]='script/界面/UI/聊天信息框.lua'
paths[#paths+1]='script/界面/强化选择.lua'
paths[#paths+1]='script/game/map/thief/projectiles.lua'
paths[#paths+1]='script/game/map/thief/learning.lua'
paths[#paths+1]='script/game/map/thief/description.lua'
paths[#paths+1]='script/game/map/thief/spawning.lua'
paths[#paths+1]='script/界面/预置/血条.lua'
paths[#paths+1]='script/界面/控制台/英雄按钮.lua'
paths[#paths+1]='script/界面/英雄进化.lua'
paths[#paths+1]='script/界面/宝箱奖励.lua'
paths[#paths+1]='script/界面/海克斯选择.lua'
paths[#paths+1]='script/界面/控制台/商店按钮.lua'
paths[#paths+1]='script/界面/预置/被动收入.lua'
paths[#paths+1]='script/界面/控制台/底板.lua'
paths[#paths+1]='script/game/map/thief/technology.lua'
paths[#paths+1]='script/game/map/thief/evolution.lua'
paths[#paths+1]='script/game/map/thief/monster_reference.lua'
paths[#paths+1]='script/game/map/thief/monster_models.lua'
paths[#paths+1]='script/game/map/thief/monster_skills.lua'
paths[#paths+1]='script/game/core/timer.lua'
paths[#paths+1]='script/game/core/event.lua'
paths[#paths+1]='script/game/map/selector.lua'
paths[#paths+1]='script/ui/base/detail/timer.lua'
paths[#paths+1]='script/界面/提示框神器数据.lua'
paths[#paths+1]='script/界面/控制台/物品整理.lua'
paths[#paths+1]='script/game/map/thief/inventory_slots.lua'
paths[#paths+1]='script/game/map/item/base.lua'
paths[#paths+1]='script/game/map/item/unit.lua'
paths[#paths+1]='script/界面/预置/杀敌商店.lua'
paths[#paths+1]='script/game/map/thief/archive.lua'
paths[#paths+1]='script/game/map/thief/campaign.lua'
paths[#paths+1]='script/game/map/thief/loot_field.lua'
paths[#paths+1]='script/game/map/thief/progression.lua'
paths[#paths+1]='script/界面/合作成长.lua'
paths[#paths+1]='script/game/map/thief/treasure.lua'
for _,path in ipairs(paths) do
 local packed=assert(archive:load_file(path:gsub('/','\\')),'Missing packed input: '..path)
 local file=assert(io.open(root..'/map/'..path,'rb'));local source=file:read('a');file:close()
 assert(source==packed,'Source/map mismatch: '..path)
 if path:sub(-4)=='.lua' then assert(load(packed,'@'..path)) end
end
local packed_xlsx=assert(archive:load_file('script\\xlsx.lua'))
local xlsx_source=assert(io.open(root..'/map/script/xlsx.lua','rb'));assert(packed_xlsx==xlsx_source:read('a'),'Unified XLS source/map mismatch');xlsx_source:close()
local X=assert(load(packed_xlsx,'@packed-xlsx','t',{ipairs=ipairs}))().init({})
assert(#X['主线挑战']>0 and X['学习技能']['守护剑刃'] and X['技能类型']['AB20'])
local packed_flow=assert(archive:load_file('script\\game\\map\\thief\\flow.lua'))
assert(load(packed_flow,'@packed-flow'))()(X)
assert(#X['技能']==8 and #X['单位模板']==2 and X['特效']==nil and X['音效数据']==nil)
archive:close()
print('PASS: '..#paths..' thief gameplay/UI/template inputs in built map match current source; packed Lua compiles')
print('PASS: packed unified XLS contains reference gameplay and only retained framework records')
