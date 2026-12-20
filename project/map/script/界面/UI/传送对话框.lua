local client = require("ui.client.util")
local server = require("ui.server.util")
local eui = class.panel:builder {
    normal_image = 'UI\\new\\black_alpha.tga',
    w = 150*1.875,
    is_show = false,
    h = 150*1.40625,
    x = 450*1.875,
    y = 200*1.40625,
    list = {},
    ['文本'] = {
        type = 'text',
        font_size = 12,
        align = 'top',
        text = "地区传送",
        y=3*1.40625,
    }
}
function game.player.__index:ShowTeleportDialog()
    for i = 1, #eui.list, 1 do
        table.remove(eui.list,1):destroy()
    end
    local h = 0
    if self:is_local() then
        for i, value in ipairs(XLS['坐标传送数据']) do
            if self:get_quest_now()>=value['前置进度'] then
                local panel = class.button:builder {
                    parent = eui,
                    normal_image = "uicustom\\ui_anniu_beibao1.tga",
                    w = 75*1.875,
                    h = 20*1.40625,
                    has_highlight = true,
                    x = 38*1.875,
                    y = (30 + 20 * (i - 1))*1.40625,
                    text = {
                        type = 'text',
                        font_size = 10,
                        text = value['选项'],
                        align = "center",
                    },
                    on_button_clicked = function(me)
                        client.send_message({
                            type = "坐标传送",
                            func_name = "start",
                            params = {
                                i
                            }
                        })
                    end
                }
                h = h +panel:get_height()
                table.insert(eui.list, panel)
            end
            
        end
        
        if #eui.list>0 then
            h=h + eui.list[1].y + 12*1.40625
            eui:set_height(h)
            eui:show()
            return true
        end
    end
    return false
end
function game.unit.__index:PlayTelePortEffect()
    local e =  self:add_effect("origin",S("传送特效"))
    game.sound.player("传送",self:get_owner())
    e:remove()
end
function game.player.__index:trunBackMusic(fe)
    local hero =self.hero
    local player = self
    local npc = hero:get_data("出生点2")
    if npc then
        local d = npc.place_data['传送地区']
        d= fe or d
        if d then
            if player:is_self() then
                jass.SetSoundVolume(player.back_music, 0)
            end
            player.back_music = game.sound.player(XLS['坐标传送数据By选项'][d]['选项'], player)
        end
    end
end
server.register_event("坐标传送", {
    start = function(id)
        local msg_player = server.player
        local hero = msg_player.hero
        local d = XLS['坐标传送数据'][id]
        if not d then
            return
        end
        if msg_player:get_quest_now()<d['前置进度'] then
            return
        end
        local x,y = d['坐标'][1],d['坐标'][2]
        local p =game.point(x,y)
        hero:set_point_mover2(p)
        msg_player:setMapAndPlayableRect(d['地图跳转'])
        msg_player:setCamera(p)
        hero:PlayTelePortEffect()
        
        msg_player:trunBackMusic(d['选项'])
        if msg_player:is_local() then
            eui:hide()
        end
    end
})
-- if game.hotfix_loading then
--     game.player.self:ShowTeleportDialog()
-- end
