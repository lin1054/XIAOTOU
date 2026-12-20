local message = require("jass.message")

local function send_debug(player, text)
    print(text)
    player:sendMsg(text)
end

local function get_player_point(player)
    local where = player.hero and player.hero:get_point() or game.point(0, 0)
    return where
end

local function create_mz_unit(player)
    local where = get_player_point(player)
    local u = player:create_unit("hfoo", where)
    if not u then
        send_debug(player, "mz创建单位失败")
        return
    end
    u:set("移速", 0)
    send_debug(player, "mz已创建单位: 大骨怪")
end

local function create_cs_hero(player)
    local where = get_player_point(player)
    local x, y = where:get()
    local m = game.player[2]:createHero("英雄模板", game.point(0, 0))
    if not m then
        send_debug(player, "cs创建英雄失败")
        return
    end
    m.XLS_data = XLS['单位模板Byname']['野狼']
    m:remove_type("英雄")
    m:add_model("女英雄")
    m:add("额外攻击", 0)
    m:add("额外生命", 2000000000)
    m:set("移速", 0)
    send_debug(player, "cs已创建测试英雄")
end

game.instance:event_path("script\\系统\\测试\\英雄.lua:mz")("玩家-聊天")(function(trg, player, str)
    if str ~= "mz" then
        return
    end
    create_mz_unit(player)
    return true
end)

game.instance:event_path("script\\系统\\测试\\英雄.lua:cs")("玩家-聊天")(function(trg, player, str)
    if str ~= "cs" then
        return
    end
    create_cs_hero(player)
    return true
end)

game.register_chat_command("mz", function(player)
    create_mz_unit(player)
end)

game.register_chat_command("cs", function(player, lv)
    create_cs_hero(player)
end)
