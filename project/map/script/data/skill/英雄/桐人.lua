local mt = game.skill['封弊者']
function mt:on_add()
    local skill = self
    local hero = skill.owner
    hero:add("护甲", 15)
    hero:add("经验获取率", 2)
end

function mt:on_remove()
    local skill = self
    local hero = skill.owner
    hero:add("护甲", -15)
    hero:add("经验获取率", -2)
end

local mt = game.skill['音速冲击']
function mt:on_cast_shot()
    local skill = self
    local hero = skill.owner
    local target = skill.target
    local xy = hero:get_point()
    local angle = hero:get_facing()
    local g = {}
    local d = hero:get(skill.skill_damage_atr) * skill.skill_damage_rate
    local e = hero:add_effect("origin", "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
    -- game.sound.player("音速冲击", hero:get_owner())
    e:set_time(0.5)
    ; (xy - { angle
    , angle / 2 }):effect({
        model = "coarse slash blue.mdl",
        speed = 1,
        size = 1,
        pariticle_size = 1,
        immediate_remove = false,
        time = 0.6,
        angle = angle,
    })
    local p8 = xy:getLineLastMoveablePoint(xy - {
        angle,1000
    })
    local mover = game.mover.target({
        mover = hero,
        start = xy,
        source = hero,
        hit_area = 120,
        angle = angle,
        target_high = 0,
        target = p8,
        distance = 1000, --最大距离
        speed = 1500,    --每秒位移距离
        accel = 3000,
        block = true,
        skill = skill,
        on_move = function(mover)
            for key, tar in ipairs(g) do
                tar:set_point_mover2(mover:get_point() - {
                    angle,
                    100,
                })
            end
            mover:get_point():effect({
                model = "war3mapImported\\newdirtexnofire.mdl",
                speed = 1,
                size = 0.3,
                immediate_remove = false,
                time = 1,
                angle = angle,
            })
        end,
        on_block = function(mover)
            for key, tar in game.selector():in_range(mover:get_point(), 256):is_enemy(hero):ipairs() do
                skill:damage({ target = tar, source = hero, damage = d * 1.4, damage_type = skill.skill_damage_type })
                tar:add_buff("晕眩")({
                    time = 2,
                })
                tar:add_buff("自定义")({
                    title = "音速冲击",
                    atr = {
                        ['护甲穿透'] = 20,
                    },
                    time = 5,
                })
                tar:set_point_mover2(p8)
            end
            mover:remove()
        end,
        on_hit = function(mover, tar)
            table.insert(g, tar)
            skill:damage({ target = tar, source = hero, damage = d, damage_type = skill.skill_damage_type })
        end,
        on_finish = function(mover)
            for key, tar in ipairs(g) do
                tar:set_point_mover2(p8)
            end
        end,
    })
end

local mt = game.skill['魔剑侵袭']
function mt:on_cast_shot()
    local skill = self
    local hero = skill.owner
    local target = skill.target
    local xy = hero:get_point()
    local xy2 = target:get_point()
    local angle = xy / xy2
    local d = hero:get(skill.skill_damage_atr) * skill.skill_damage_rate
    -- game.sound.player("魔剑侵袭", hero:get_owner())

    local e = xy:effect({
        model = "LongSkill_Chop_30.mdx",
        speed = 0.8,
        size = 1,
        pariticle_size = 1,
        immediate_remove = true,
        time = 1,
        angle = angle,
    })
    e:set_time(0.5)

    for key, tar in game.selector():in_sector(xy, 256, angle, 120):is_enemy(hero):ipairs() do
        skill:damage({ target = tar, source = hero, damage = d, damage_type = skill.skill_damage_type })
    end
    hero:add_buff("自定义")({
        title = "魔剑侵袭",
        atr = {
            {
                name = "攻击力%",
                value = 30,
            }
        },
        time = 3,
    })
end

game.instance:event_path("script\\data\\skill\\水箭扫射.lua:15")("单位-即将死亡")(function(trg, event)
    local unit = event.target
    local hero = event.source
    if unit:has_buff("四方斩标记") then
        local g = hero:get_data("四方斩单位")
        if g then
            if #g > 0 then
                for index, value in ipairs(g) do
                    if value == unit then
                        table.remove(g, index)
                        break
                    end
                end
                if #g == 0 then
                    local skill = hero:find_skill("四方斩", "英雄")
                    skill.target_type = game.skill.TARGET_TYPE_POINT
                    skill:set_cd(skill.cool)
                end
            end
        end
    end
end)

local mt = game.skill['四方斩']
function mt:on_cast_shot()
    local skill = self
    local hero = skill.owner
    local target = skill.target
    local xy = hero:get_point()
    -- game.sound.player("四方斩", hero:get_owner())
    local d = hero:get(skill.skill_damage_atr) * skill.skill_damage_rate
    local g = hero:get_data("四方斩单位", {})
    local skl = skill.parent_skill
    local recover = function()
        if skill.parent_skill.target_type ~= game.skill.TARGET_TYPE_POINT then
            for j = 1, #hero:get_data("四方斩单位"), 1 do
                table.remove(hero:get_data("四方斩单位"), 1)
            end
            skill.parent_skill.target_type = game.skill.TARGET_TYPE_POINT
            skill:fresh()
            skill:set_cd(skill.cool)
        end
        skl.recover_timer:remove()
    end
    -- 二段
    if skill.parent_skill.target_type == game.skill.TARGET_TYPE_NONE then
        if #g > 0 then
            local u = table.remove(g, 1)
            if u:is_alive() then
                for key, tar in game.selector():in_range(u:get_point(), 256):is_enemy(hero):ipairs() do
                    skill:damage({ target = tar, source = hero, damage = d, damage_type = skill.skill_damage_type })
                end
                hero:set_point_mover2(u:get_point())
            end
            skill:set_cd(0)
            u:remove_buff("四方斩标记")
            if #g == 0 then
                recover()
            end
            return
        end
    else
        -- 1段
        local xy2 = target:get_point()
        hero:set_data("四方斩单位", g)
        local g2 = {}
        local b
        local g3 = {}
        for i = 1, 4, 1 do
            local angle = (xy / xy2) + i * 90
            local u = hero:get_owner():create_unit_fromxls('英雄模板', xy, angle)
            table.insert(g2, u)
            u:add_restriction("硬直")
            u:add_type("四方斩")
            u:add_buff("自定义")({
                title = "禁用",
            })
            game.wait(0, function()
                u:set_animation_2("attack 1")
            end)
            game.wait(0.7 * 1000, function()
                u:set_animation_speed(0)
            end)

            u:add_model(hero:get_model())
            u:add_restriction("蝗虫")

            local mover = game.mover.line({
                mover = u,
                start = xy,
                source = hero,
                hit_area = 180,
                angle = angle,
                target_high = 0,
                keep = true,
                distance = 600, --最大距离
                speed = 1800,   --每秒位移距离
                skill = skill,
                on_move = function(mover)
                    local e = mover:get_point():effect({
                        model = hero:get_model_file(),
                        speed = 1,
                        size = 1,
                        immediate_remove = true,
                        time = 0.2,
                        angle = angle,
                    })
                    e:set_alpha(195)
                    
                end,
                on_hit = function(mover, tar)
                    if g3[tar.uuid] then
                        return
                    end
                    g3[tar.uuid] = true
                    for key, tar2 in game.selector():in_range(tar:get_point(), 256):is_enemy(hero):ipairs() do
                        skill:damage({ target = tar2, source = hero, damage = d, damage_type = skill.skill_damage_type })
                    end
                    if tar:is_alive() then
                        tar:add_buff("自定义")({
                            title = "四方斩标记",
                            time = 5,
                        })
                        b = true
                        table.insert(g, tar)
                    end
                    u:remove()
                    mover:remove()
                    if b then
                        skill.parent_skill.target_type = game.skill.TARGET_TYPE_NONE
                        skill:fresh()
                        skill:set_cd(0)
                    end
                end,
                on_finish = function(mover)
                    u:remove_buff("禁用")
                end,
            })
        end

        local t = {}
        table.insert(t,
            hero:event_path("script\\data\\skill\\水箭扫射.lua:15")("单位-发布指令")(function(trg, unit, order, tar, player_order)
                if order == "smart" then
                    
                    for c, u in ipairs(g2) do
                        if tar.type == "unit" then
                            if tar:has_buff("禁用") then
                                return
                            end
                            tar = tar:get_point()
                            
                        end
                        
                        local dis = u:get_point() * tar
                        if dis <= 128 then
                            hero:set_point_mover2(u:get_point())
                            u:remove()
                            break
                        end
                    end
                end
            end))
        game.wait(3 * 1000, function()
            for i = 1, #g2, 1 do
                local u = table.remove(g2, 1)
                u:remove()
            end
            for index, value in ipairs(t) do
                value:remove()
            end
        end)
        skl.recover_timer = game.wait(5 * 1000, function()
            recover()
        end)
    end
end
local heroName = "桐人"
local mt = game.skill['星爆气流斩-天外飞仙']
function mt:on_cast_shot()
    local skill = self
    local hero = skill.owner
    local target = skill.target
    local xy = hero:get_point()

    local angle = hero:get_facing()
    local g = {}
    local d = hero:get(skill.skill_damage_atr) * skill.skill_damage_rate
    hero:hide()
    -- game.sound.player(heroName.."大招", hero:get_owner())


    hero:loop(0.10 * 1000, function(ti)
        local xy2 = target:get_point()
        local pos = xy2 - {
            game.rnd.skill(0, 360),
            500,
        }
        local e = pos:effect({
            model = hero:get_model_file(),
            speed = 1,
            size = 1,
            pariticle_size = 1,
            immediate_remove = true,
            time = 1,
            angle = angle,
        })
        e:set_speed(5)
        game.wait(0, function()
            e:set_animation("attack 1")
        end)
        game.wait(0.18 * 1000, function()
            e:set_speed(0)
        end)
        local mover = game.mover.target({
            mover = e,
            start = xy,
            source = hero,
            missile = true,
            hit_area = 180,
            target_high = 0,
            target = target,
            speed = (e:get_point() * target:get_point()) * 2.5, --每秒位移距离
            skill = skill,
            on_hit = function(mover, tar)
            end,
            on_finish = function(mover)
                for key, tar in game.selector():in_range(target:get_point(), 256):is_enemy(hero):ipairs() do
                    skill:damage({ target = tar, source = hero, damage = d, damage_type = skill.skill_damage_type })
                end
            end,
        })
        if ti.looped >= 15 or not target:is_alive() then
            hero:show()
            hero:set_point_mover2(target:get_point())
            hero:get_owner():selectUnit(hero)
            ti:remove()
        end
    end)
end

local nml = {
    '一', '二', '三'
}
local mt = game.skill['星爆气流斩-一式']
mt.no_wait = true
function mt:on_cast_shot()
    local skill = self
    local hero = skill.owner
    local target = skill.target
    local xy = hero:get_point()
    local d = hero:get(skill.skill_damage_atr) * skill.skill_damage_rate
    local skl = skill.parent_skill
    local angle = hero:get_facing()
    local skill_off = function()
        skl.target_type = game.skill.TARGET_TYPE_NONE
        skl.range = 0
        skl.title = "星爆气流斩-一式"
        skl.tip = skl.origin_tip
        skl.skill_damage_atr = "攻击"
        skl.skill_damage_rate = 2
        skl['星爆气流斩段数'] = 0
        skl.check_t:remove()
        skill:fresh()
        skill:set_cd(skill.cool)
    end
    if skl.target_type == game.skill.TARGET_TYPE_NONE then
        skl['星爆气流斩段数'] = skl['星爆气流斩段数'] or 0
        skl['星爆气流斩段数'] = (skl['星爆气流斩段数'] or 0) + 1
        if skl['星爆气流斩段数'] == 1 then
            -- game.sound.player(heroName.."奥义", hero:get_owner())
        end
        if skl['星爆气流斩段数'] <= 3 then
            if skl.check_t then
                skl.check_t:remove()
            end
            local e = hero:add_effect("weapon", "Abilities\\Weapons\\ZigguratFrostMissile\\ZigguratFrostMissile.mdl")
            e:set_time(1)
            skl.check_t = game.wait(4 * 1000, function()
                skill_off()
            end)
            if skill:get("唯一特效") then
                skill:get("唯一特效"):remove()
            end
            skill:set("唯一特效",hero:effect({
                model = 'LongSkill_Chop_22.mdx',
                speed = 0.3,
                size = 1.5,
                immediate_remove = true,
                time = 1,
                angle = angle,
            }))
            for key, tar in game.selector():in_range(xy:get_point(), 512):is_enemy(hero):ipairs() do
                hero:timer(0.1 * 1000,3, function(ti)
                    skill:damage({ target = tar, source = hero, damage = d, damage_type = skill.skill_damage_type })
                    
                end)
            end



            if skl['星爆气流斩段数'] == 3 then
                skl.target_type = game.skill.TARGET_TYPE_UNIT
                skl.range = 800
                skl.title = "星爆气流斩-终式"
                skl.origin_tip = skl.tip
                skl.tip = '冲向目标，造成物理伤害，附加2*攻击*前三段击中次数伤害'
                skl.skill_damage_atr = "攻击"
                skl.skill_damage_rate = 27 + skl['星爆气流斩段数'] * 2
                skill:fresh()
                skill:set_cd(0)
            else
                skl.title = string.format("星爆气流斩-%s式", nml[skl['星爆气流斩段数']])
                skill:set_cd(0)
            end
        end
    else
        local mover = game.mover.target({
            mover = hero,
            start = xy,
            source = hero,
            hit_area = 120,
            target = target,
            angle = angle,
            target_high = 0,
            speed = 2000, --每秒位移距离
            accel = 100,
            skill = skill,
            on_finish = function(mover)
                skill:damage({ target = target, source = hero, damage = d, damage_type = skill.skill_damage_type })
            end,
        })
        skill_off()
    end
end
