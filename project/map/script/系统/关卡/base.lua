local mt = {}
game.state = mt
mt.spawn_enabled = false -- 关闭关卡出怪；恢复时改为 true
mt.ref_time = 180
mt.monster_Max = 270
mt.monster_Count = {}
mt.level = 1
mt.time = mt.ref_time
mt.ref_monster_time = 30
mt.now_ref_monster_time = 0
mt.monster_atr = {
    hp = 0,
    atk = 0,
    def = 0,
}
mt.max_level = 14
mt.hard_value = 0.5 --难度修正
mt.atk_boss = {
    '跳跃策划',
    "桐人",
    "绯村剑心",
    "五河琴里",
    "小鸟游六花",
    "御坂美琴",
    "黑贞德",
    "夏娜",
    "魂魄妖梦"
}
game.instance:event_path("")("关卡-开始刷怪")(function(_)
    if not mt.spawn_enabled then
        return
    end
    -- if mt.level == 1 then
    --     mt.ref_time = 240
    -- end
    mt.monster_atr['hp'] = (mt.level * (mt.level * (mt.level / 2))) +
    ((400 * mt.level) + game.rnd.state(100, ((500 * mt.level) * 1)))
    mt.monster_atr['hp'] = mt.monster_atr['hp'] * mt.hard_value
    mt.monster_atr['atk'] = ((mt.level * mt.level) + ((50 * mt.level) * 2))
    mt.monster_atr['atk'] = mt.monster_atr['atk'] * mt.hard_value
    mt.monster_atr['def'] = ((2 * (mt.level / 8)) + ((1 * mt.level) * 1))
    mt.monster_atr['def'] = mt.monster_atr['def'] * mt.hard_value
    -- mt.now_ref_monster_time = mt.ref_monster_time
    -- game.loop(1 * 1000, function(ti)
    --     mt.now_ref_monster_time = mt.now_ref_monster_time - 1
        for i = 1, 3, 1 do
            -- local r,re = game.get_Rect("刷怪点"..i)
            local p = game.rect.map:rand_point()
            local u = game.player[9]:create_monster("ty控制的毛玉", p)
            table.insert(mt.monster_Count, u)
            local targets = {}
            for p in game.player.each() do
                local hero = p.hero
                if p:is_player() and hero and hero:is_alive() then
                    table.insert(targets, hero)
                end
            end
            if #targets > 0 then
                u:issue_order("attack", targets[game.rnd.state(1, #targets)])
            end
            -- u:issue_order("attack",game.get_NPC("基地"):get_point())
            u:event_notify("单位-创建怪物", u)
            u:add_type("攻城怪")

            game.instance:event_notify("单位-创建怪物", u)
        end
    --     if mt.now_ref_monster_time == 0 then
    --         ti:remove()
    --     end
    -- end)
end)
game.instance:event_path("")("单位-创建怪物")(function(_, u)
    if u:is_type("攻城怪") then
        u:set("单位攻击", mt.monster_atr['atk'])
        u:set("单位生命", mt.monster_atr['hp'])
        u:set("单位护甲", mt.monster_atr['def'])
        -- else
        --     u:init_attrib(u:is_type("BOSS"))
    end
end)
mt.ref_timer = game.loop(1 * 1000, function()
    local count =  #mt.monster_Count
    mt.time = mt.time - 1
    if mt.spawn_enabled and count < mt.monster_Max then
        game.instance:event_notify("关卡-开始刷怪")
        elseif mt.spawn_enabled then
            print("怪物满了")
    end

    if mt.time == 0 then
        mt.time = mt.ref_time
         mt.level = mt.level + 1
            print("level提升")
    end
    UI['游戏界面']['上控制台']['关卡信息']['波数文本']:set_text(string.format("当前波数:%d", mt.level))
    UI['游戏界面']['上控制台']['关卡信息']['倒计时文本']:set_text(string.format("倒计时   %d", mt.time))
    -- local hj = game.monster_name['你虐滑稽千百遍，滑稽待你如初恋']
    -- if hj then
    --     hj:set_point_mover2(hj.born_point)
    -- end
end)
