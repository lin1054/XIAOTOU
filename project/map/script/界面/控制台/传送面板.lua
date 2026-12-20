game.wait(1 * 1000, function()
    game.super_list = { "lightGod" }
end)
local client = require("ui.client.util")
local server = require("ui.server.util")
UI['传送面板'] = class.panel:builder {
    is_show = false,
    type = 'panel',
    w = 500 * 1.875,
    h = 450 * 1.40625,
    x = 260 * 1.875,
    y = 100 * 1.40625,
    normal_image = 'uicustom\\通用背景2中.tga',
    ['标题'] = {
        type = 'text',
        font_size = 16,
        text = '次元传送',
        align = 'top',
        y = 25 * 1.40625,
        x = 0 * 1.875,
    },
    {
        type = 'button',
        x = 450 * 1.875,
        y = 5 * 1.40625,
        w = 50 * 1.875,
        h = 50 * 1.40625,
        normal_image = 'uicustom\\通用关闭02.tga',
        hover_image = 'uicustom\\通用关闭01.tga',
        on_button_clicked = function(self)
            self.parent:hide()
        end
    },
    list = {},
    tag_list = {},
}

local now_tag
local list = {}
local list_id = {}
for index, value in ipairs(XLS['场景传送数据']) do
    if not now_tag then
        now_tag = value['名称']
    end
    if not list[value['名称']] then
        list[value['名称']] = {}
        table.insert(list_id, value['名称'])
    end
    table.insert(list[value['名称']], value['项目'])
end
local show_tag = function(tag)
    local tp_data = list[tag]
    for i = 1, #UI['传送面板'].list, 1 do
        table.remove(UI['传送面板'].list, 1):destroy()
    end
    for index2, value in ipairs(tp_data) do
        local tpd = XLS['传送数据By名称'][value]
        local index = #UI['传送面板'].list
        local panel = class.button:builder {
            parent = UI['传送面板'],
            x = (165 + 70 * (index % 5)) * 1.875,
            y = (70 + 70 * (math.floor(index / 5))) * 1.40625,
            w = 50 * 1.875,
            h = 50 * 1.40625,
            normal_image = tpd['图标'],
            ['图标'] = {
                type = 'panel',
                w = 56 * 1.875,
                h = 15*1.40625,
                x = -5,
                y = -5,
                normal_image = 'uicustom\\通用按钮15.tga',
                ['文本'] = {
                type = 'text',
                align = 'center',
                font_size = 6,
                text = tpd['名称'],
            },
            },
            
            on_button_mouse_enter = function(self)
                self:only_tip(string.format("%s",
                    value
                ), "center", nil, nil, 'topright')
            end,
            on_button_clicked = function(self)
                UI['传送面板']:hide()
                client.send_message({
                    type = "传送",
                    func_name = "start",
                    params = {
                        value,
                    }
                })
            end,
            ['资源面板'] = {
                type = 'button',
                w = 50*1.875,
                h = 20*1.40625,
                x = 0,
                y = 50*1.40625,
                normal_image = 'uicustom\\通用按钮6.tga',
                hover_image = 'uicustom\\通用按钮7.tga',
                ['图标'] = {
                    type = 'panel',
                    w = 14,
                    h = 14,
                    x = 10,
                    y = 7,
                    normal_image = 'uicustom\\ui_ziyuan1.tga',
                },
                ['数量文本'] = {
                    type = 'text',
                    w = 50*1.875,
                    h = 14,
                    x = 7,
                    y = 6.5,
                    align = 'center',
                    font_size = 9,
                    text = '3000',
                },
            },
        }
        panel['资源面板']['图标']:set_normal_image(game.get_resource_art(tpd['消耗资源']))
        panel['资源面板']['数量文本']:set_text(string.conver_number(tpd['消耗数量']))
        table.insert(UI['传送面板'].list, panel)
    end
end
show_tag(now_tag)
for index2, value in ipairs(list_id) do
    local index = #UI['传送面板'].tag_list
    local panel = class.button:builder {
        parent = UI['传送面板'],
        x = (20 + 70 * (index % 2)) * 1.875,
        y = (70 + 70 * (math.floor(index / 2))) * 1.40625,
        w = 70 * 1.875,
        h = 30 * 1.40625,
        normal_image = 'uicustom\\通用按钮6.tga',
        hover_image = 'uicustom\\通用按钮7.tga',
        text = {
            type = 'text',
            font_size = 9,
            align = 'center',
            text = value,
        },
        on_button_mouse_enter = function(self)
            self:only_tip(string.format("%s",
                value
            ), "center", nil, nil, 'topright')
        end,
        on_button_clicked = function(self)
            show_tag(value)
        end
    }
    table.insert(UI['传送面板'].tag_list, panel)
end
server.register_event("传送", {
    start = function(name)
        local player = server.player
        local tpd = XLS['传送数据By名称'][name]
        local hero = player.hero
        local tpa = tpd['传送点']
        if XLS['传送数据By名称'][name]['玩家专属'] then
            tpa = tpa .. player.id
        end
        if player:get_resource(tpd['消耗资源']) < tpd['消耗数量'] then
            player:show_simple_message("资源不足")
            return
        end
        player:cost_resource(tpd['消耗资源'],tpd['消耗数量'])
        local tp = game.data.point[tpa]
        hero:set_point_mover2(tp)
        player:setCamera(tp)
        player:selectUnit(hero)
    end
})
