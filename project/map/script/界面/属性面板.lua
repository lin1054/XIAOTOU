local lumber = require('game.map.player.lumber_resource')
game.instance:event_path("rule\\存档_角色.lua")("玩家-注册英雄")(function(_, player)
    local _atr_timer = ui.loop_path("script\\界面\\预置\\血条.lua:579")(300, function(timer)

        local unit = player.selected or player.hero
        if not unit then
            return
        end
        if game.player.self == player then
            UI['游戏界面']['上控制台']['金币面板']['数量文本']:set_text(string.conver_number(math.floor(game.player.self:get_resource("金币"))))
            UI['游戏界面']['上控制台']['木头面板']['数量文本']:set_text(lumber.format(lumber.get(game.player.self)))
            local u = unit
            -- UI['游戏界面']['下控制台']['肖像面板']['战斗力文本']:set_text(string.format("战斗力:%s",string.conver_number(unit:get_fc())))


            for i = 1, #UI['游戏界面']['下控制台']['角色面板'].list, 1 do
                local zui = UI['游戏界面']['下控制台']['角色面板'].list[i]
                local su_data = zui.su_data
                if su_data.show_per then
                    zui['百分比文本']:set_text(string.format("|Cff00FF00(%s%%)",string.conver_number(su_data.get_per(u))))
                else
                    zui['百分比文本']:set_text("")
                end
                if su_data.get_str then
                    zui['文本']:set_text(su_data.get_str(u))
                end
            end
            UI['游戏界面']['下控制台']['角色面板']['名字']:set_text(string.format("%s LV.%d",u:get_xls_name(),u:get_level()))
            
            local min,max = u:get_xp(),u:get_levelup_xp()
            local cw = math.max(0.001, min / max) * 100
            UI['游戏界面']['下控制台']['角色面板']['经验框']:set_pro(cw)
            UI['游戏界面']['下控制台']['角色面板']['经验框']['经验值']:set_text(string.format("%s/%s",string.conver_number(min),string.conver_number(max)))
            UI['游戏界面']['下控制台']['肖像面板']['生命文本']:set_text(string.format("%s/%s",string.conver_number(u:get("生命")),string.conver_number(u:get("生命上限"))))
            local min,max = u:get("魔法"),u:get("魔法上限")
            
            if max>0 then
                UI['游戏界面']['下控制台']['肖像面板']['魔法文本']:set_text(string.format("%s/%s",string.conver_number(u:get("魔法")),string.conver_number(u:get("魔法上限"))))
                UI['游戏界面']['下控制台']['肖像面板']['魔法文本']:show()
            else
                UI['游戏界面']['下控制台']['肖像面板']['魔法文本']:hide()
            end
            
        end
    end)
end)
game.player.self:event_path("script\\界面\\属性面板.lua:23")("玩家-选择单位")(function(trg, p, u)
    if not u.XLS_data then
        return
    end
    if p:is_self() then
        local mdx = u.XLS_data.char_img
        if mdx then
            if UI['游戏界面']['下控制台']['肖像面板']['立绘'].now_show ~= mdx then
                UI['游戏界面']['下控制台']['肖像面板']['立绘'].now_show = mdx
                UI['游戏界面']['下控制台']['肖像面板']['立绘']:set_normal_image(mdx)
                UI['游戏界面']['下控制台']['肖像面板']['立绘']:show()
            end
            
            
        else
            UI['游戏界面']['下控制台']['肖像面板']['立绘'].now_show = nil
            UI['游戏界面']['下控制台']['肖像面板']['立绘']:hide()
        end
    end
end)
