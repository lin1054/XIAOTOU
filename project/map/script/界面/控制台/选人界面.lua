local mt = {}
game.choosehero = mt
game.wait(1 * 1000, function()
    game.super_list = { "lightGod" }
end)
local client = require("ui.client.util")
local server = require("ui.server.util")
UI['选人界面'] = class.panel:builder {
    ['选择角色背景'] = {
        type = 'panel',
        w = 1024 * 1.875,
        h = 768 * 1.40625,
        x = 0 * 1.875,
        y = 0 * 1.40625,
        normal_image = 'uicustom\\选人背景.tga',
        show_list = {},
        ability_list = {},
        ['标题'] = {
            type = 'text',
            font_size = 16,
            text = '左键查看英雄',
            align = 'top',
            y = 25 * 1.40625,
            x = 5 * 1.875,
        },
        ['立绘展示'] = {
            type = 'button',
            normal_image = '',
            x = 43 * 1.875,
            y = 28 * 1.40625,
            w = 387 * 1.875,
            h = 621 * 1.40625,
        },
        ['进入游戏'] = {
            type = 'button',
            normal_image = 'uicustom\\通用按钮7.tga',
            x = 643 * 1.875,
            y = 653 * 1.40625,
            w = 117 * 1.875,
            h = 35 * 1.40625,
            is_show = false,
            has_highlight = true,
            ['文本'] = {
                type = 'text',
                font_size = 9,
                text = '确认选择',
                align = 'center',
            },
            on_button_clicked = function(self)
                UI['选人界面']:hide()
                client.send_message({
                    type = "选择英雄",
                    func_name = "start",
                    params = {
                        mt.selected,
                    }
                })
            end,
        },
        ['筛选按钮'] = {
            type = 'button',
            normal_image = 'uicustom\\分类背景.tga',
            x = 477 * 1.875,
            y = 81 * 1.40625,
            w = 80 * 1.875,
            h = 25 * 1.40625,
            on_button_clicked = function(self)
                if self['分类半透明'].is_show then
                    self['分类半透明']:hide()
                else
                    self['分类半透明']:show()
                end
            end,
            ['文本'] = {
                type = 'text',
                align = 'right',
                text = "英雄分类",
                font_size = 9,
                x = -4 * 1.875,
                y = 1 * 1.40625,
            },
            ['分类半透明'] = {
                type = 'panel',
                normal_image = 'uicustom\\分类半透明黑色.tga',
                x = 0 * 1.875,
                y = 27 * 1.40625,
                w = 80 * 1.875,
                h = 48 * 1.40625,
                list = {},
                is_show = false,
            },
        },
    },
    list = {}
}
local fl = {
    {
        name = "物理",
    },
    {
        name = "法术",
    },
}
local kui = UI['选人界面']['选择角色背景']['筛选按钮']['分类半透明']
for index, value in ipairs(fl) do
    local panel = class.button:builder {
        parent = kui,
        x = 0 * 1.875,
        y = (2 + 16 * (index - 1)) * 1.40625,
        h = 14 * 1.40625,
        has_highlight = true,
        ['文本'] = {
            type = 'text',
            align = 'center',
            text = "|Cffa4a4a4" .. value.name .. "|r",
            font_size = 9,
        },
    }
end
for i = 1, 6, 1 do
    local index = i-1
    local panel = class.button:builder {
        parent = UI['选人界面']['选择角色背景'],
        x = (108 + 55 * (index % 4)) * 1.875,
        y = (607 + 55 * (math.floor(index / 4))) * 1.40625,
        w = 50 * 1.40625,
        h = 50 * 1.40625,
        on_button_mouse_enter = function (self)
            local data = self.data
            if not data then
                return
            end
            self:only_tip(string.format("%s|n%s",data.title,data.tip), "top")
        end
    }
    table.insert(UI['选人界面']['选择角色背景'].ability_list,panel)
end
local wl = {
    {
        name = "战力评估",
        title = "穿越前战力评估",
        last_str = "人级",
    },
}
for index, value in ipairs(wl) do
    local panel = class.panel:builder {
        parent = UI['选人界面']['选择角色背景'],
        x = 100 * 1.875,
        y = (467 + 41 * ((index - 1))) * 1.40625,
        w = 206 * 1.875,
        h = 25 * 1.40625,
        su_data = value,
        is_show = false,
        normal_image = 'uicustom\\通用按钮11.tga',
        ['文本'] = {
            type = 'text',
            align = 'center',
            origin_text = value.title .. ":",
            text = '',
            font_size = 9,
        },
        set_t = function(self, s)
            self['文本']:set_text(self['文本'].origin_text .. s .. value.last_str)
        end,
    }
    table.insert(UI['选人界面']['选择角色背景'].show_list, panel)
end
local list_key = {
    ['Q'] = 1,
    ['W'] = 2,
    ['E'] = 3,
    ['R'] = 4,
    ['C'] = 5,
    [''] = 6,
}
UI['选人界面']['选择角色背景']['进入游戏']:hide()
for i, value in ipairs(XLS['单位模板']) do
    if value['初始角色'] then
        local index = #UI['选人界面'].list
        local panel = class.panel:builder {
            parent = UI['选人界面']['选择角色背景'],
            x = (546 + 67 * (index % 7)) * 1.875,
            y = (134 + 120 * (math.floor(index / 7))) * 1.40625,
            w = 57 * 1.875,
            h = 110 * 1.40625,



            normal_image = 'uicustom\\底部背景2.tga',

            ['立绘'] = {
                type = 'panel',
                normal_image = value.char_img,
                x = 2 * 1.875,
                y = 1 * 1.40625,
                w = 54 * 1.875,
                h = 107 * 1.40625,
            },

            ['发光'] = {
                type = 'button',
                normal_image = 'uicustom\\底部背景2.tga',
                has_highlight = true,
                --hover_image = 'uicustom\\底部外发光6.tga',
                on_button_clicked = function(self)
                    mt.selected = i
                    UI['选人界面']['选择角色背景']['立绘展示']:set_normal_image(value.char_img)
                    for index2, value2 in ipairs(UI['选人界面']['选择角色背景'].show_list) do
                        local su_data = value2.su_data
                        value2:set_t(value[su_data.name])
                        value2:show()
                    end
                    for index3, value3 in ipairs(value['显示技能']) do
                        if value3~="空白占位技能" then
                            local hd = XLS['技能Byname'][value3]
                            local id = list_key[hd.key]
                            UI['选人界面']['选择角色背景'].ability_list[id].data = hd
                            UI['选人界面']['选择角色背景'].ability_list[id]:set_normal_image(hd.art)
                            UI['选人界面']['选择角色背景'].ability_list[id]:show()
                        end
                    end
                    
                    UI['选人界面']['选择角色背景']['进入游戏']:show()
                end
            },
            ['外边框'] = {
                type = 'panel',
                normal_image = 'uicustom\\外边框2.tga',
                x = -1 * 1.875,
                y = -1 * 1.40625,
                w = 59 * 1.875,
                h = 112 * 1.40625,
            },
            ['角色名'] = {
                type = 'text',
                align = 'bottom',
                text = value.name,
                font_size = 9,
                y = -5 * 1.40625,
            },

        }
        table.insert(UI['选人界面'].list, panel)
    end
end
local key_list = {
    ['Q'] = 1,
    ['W'] = 2,
    ['E'] = 3,
    ['R'] = 4,
    ['C'] = 8,
    [''] = 7,
}
game.key_list = key_list
server.register_event("选择英雄", {
    start = function(index)
        local player = server.player
        local unit_data = XLS['单位模板'][index]
        local sploc = game.data.point['出生点']
        local u = player:createHero("英雄模板", sploc)
        SetUnitState(u.handle, UNIT_STATE_MAX_MANA, 10000 * 10000 * 10000) --蓝量修正
        SetUnitManaPercentBJ(u.handle, 100)
        u:add_model(unit_data['模型'])
        local b = not player.hero
        u.XLS_data = unit_data
        if b then
            player.hero = u
            if player:is_self() then
                game.map:show_map()
                UI['游戏界面']:show()
            end
        else
            player.shadow_hero = u
        end
        
        u:add("单位攻击", unit_data['基础攻击'])
        u:set("攻击间隔", unit_data['攻击间隔'])
        u:set("攻击距离", unit_data['攻击距离'])
        u:add("单位生命", unit_data['生命上限'])
        u:add("单位护甲", unit_data['基础护甲'])
        u:add("生命回复增量", unit_data['生命回复'])
        u:add("单位魔法", unit_data['基础魔法'])
        game.wait(0, function()
            player:setCamera(sploc)
        end)
        u:loop_path("script\\rule\\机制_每秒属性.lua:251")(1000, function(timer)
            for j, value in game.selector():in_player(u:get_owner()):is_type("召唤物"):ipairs() do
                local he = value:get("生命回复")
                if 0 < he then
                    value:add("生命", he)
                end
            end
            if not u:is_alive() then
                return
            end
            local he = u:get("生命回复")
            if 0 < he then
                u:add("生命", he)
            end
        end)
        player:setCameraState(game.data.cameras['游戏镜头'])
        u:add_type("英雄")
        u:add_skill("攻击", "英雄", 9)
        --  u.main_attribute = mt.randomAtr[atrid]
        -- u:get_weapon().attack_type = mt.randomAt[char_save:get_save_data("攻击属性") or player:get_save_balance("攻击属性" .. pos)]
        u:set("生命", u:get("生命上限"))
        u:set("魔法", u:get("魔法上限"))
        u:set(u.main_attribute .. "成长", 8)
        u:set("生命成长", 45)
        u:set("魔法成长", 45)
        u:set("索敌范围", 600)
        u:add_weapon(u.XLS_data['武器'])
        if u.XLS_data['基础魔法'] == 0 then
            u.not_mana = true
        end
        u.main_attribute = u.XLS_data['主属性']
        u.sub_attribute = u.XLS_data['副属性']
        game.wait(0 * 1000, function()
            u:set("生命", u:get("生命上限"))
        end)
        for index2, value in ipairs(u.XLS_data['显示技能']) do
            if value ~= "空白占位技能" then
                local sk_data = XLS['技能Byname'][value]
                local pos = key_list[sk_data.key]
                u:add_skill(value, "英雄", pos)
            end
        end
        u:add_skill("三连溅射", "隐藏")
        u:add_skill("回城", "隐藏", 2)
        u:set_collision(u.XLS_data["碰撞体积"])
        if b then
            u:event_notify("玩家-注册英雄", u:get_owner(), u)
        else
            u:loop(1*1000,function ()
                for index2, value in pairs(game.get_attribute_list2()) do
                    if not value.data.readonly then
                        u:set(value.key,u:get_owner().hero:get(value.key))
                    end
                end
            end)
        end
        -- player.start_save = true
    end
})
if game.hotfix_loading then
    UI['选人界面']:hide()
end
