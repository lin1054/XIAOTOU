
local jass = require("jass.common")
local japi = require("jass.japi")
local dbg = require("jass.debug")
local all_hero = {}
for key, value in pairs(game.data.unit) do
  
  if value.allow_player_choose then
    table.insert(all_hero, value)
  end
  all_hero[value] = key
end
table.sort(all_hero, function(a, b)
  return a.id > b.id
end)
game.hero_list = all_hero
local slots = {
  9,
  10,
  11,
  12,
  5,
  6,
  7,
  8,
  1,
  2,
  3,
  4
}

game.instance:event_path("script\\game\\map\\unit\\hero.lua:26")("玩家-注册英雄")(function(self, player, hero)
  player.hero = hero
  if player:is_player() then
    game.wait_path("script\\game\\map\\unit\\hero.lua:32")(100, function()
      player:selectUnit(hero)
    end)
  end
  jass.UnitAddAbility(hero.handle, war3.string2id("AHta"))
  hero:event_path("script\\game\\map\\unit\\hero.lua:55")("单位-发布指令")(function(self, hero, order, target, player_order)
    if player_order then
      if order == "stop" then
        hero:add_ability("A00V")
        hero:issue_order("stop")
      elseif order ~= "" then
        hero:remove_ability("A00V")
      end
    end
  end)
end)
for i = 1, 16 do
  local p = game.player(i)
  p.ability_list = {}
  p.ability_list2 = {}
  if i <= 12 then
    p.ability_list["其他"] = {size = 12}
    p.ability_list["魔法书"] = {size = 12}
    p.ability_list["宠物"] = {size = 12}
    p.ability_list["英雄"] = {size = 12}
    for x = 1, p.ability_list["英雄"].size do
      p.ability_list["英雄"][x] = ("AA%X%X"):format(i - 1, x - 1)
    end
    for x = 1, p.ability_list["魔法书"].size do
      p.ability_list["魔法书"][x] = ("AB%X%X"):format(i - 1, x - 1)
    end
    for x = 1, p.ability_list["宠物"].size do
      p.ability_list["宠物"][x] = ("AE%X%X"):format(i - 1, x - 1)
    end
    for x = 1, p.ability_list["其他"].size do
      p.ability_list["其他"][x] = ("AD%X%X"):format(i - 1, x - 1)
    end
  end
end
