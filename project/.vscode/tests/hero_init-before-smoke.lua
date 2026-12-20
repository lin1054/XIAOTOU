local player = game.player
local lumber_hauling = require('game.map.player.lumber_hauling')
local defense_towers = require('game.map.player.defense_towers')

local HERO_TEMPLATE = "英雄模板"
local BORN_POINT = game.point(0, 0)
local key_list = {
    ['Q'] = 1,
    ['W'] = 2,
    ['E'] = 3,
    ['R'] = 4,
    ['C'] = 8,
    [''] = 7,
}
game.key_list = key_list
local function create_player_hero(p)
  if not p:is_player() or p.hero then
    return
  end

  local hero = p:createHero(HERO_TEMPLATE, BORN_POINT)
    local unit_data = XLS['单位模板'][1]
  if not hero then
    log.warn("初始化玩家英雄失败", p, HERO_TEMPLATE)
    return
  end
        local b = not p.hero
        hero.XLS_data = unit_data

        if b then
            p.hero = hero
         if p:is_self() then
                game.map:show_map() 
                UI['游戏界面']:show()
             end
        else
            p.shadow_hero = hero
        end
        hero:add("单位攻击", 10000)
        hero:add("单位生命", 500000)
        hero:add_type("英雄")
        hero:add_skill("攻击", "英雄", 9)
        hero:set("生命", hero:get("生命上限"))
        hero:add_skill("三连溅射", "隐藏")
         if b then
            hero:event_notify("玩家-注册英雄", hero:get_owner(), hero)
        else
            hero:loop(1*1000,function ()
                for index2, value in pairs(game.get_attribute_list2()) do
                    if not value.data.readonly then
                        hero:set(value.key,hero:get_owner().hero:get(value.key))
                    end
                end
            end)
        end
        lumber_hauling.start(p)
end

table.insert(WorkAfterRequire, function()
  for p in player.each() do
    create_player_hero(p)
  end
  defense_towers.start()
end)
