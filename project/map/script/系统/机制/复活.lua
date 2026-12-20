local revive = function(u)
    local p = game.data.point['回城点']
    u:get_owner():setCamera(p)
    u:revive(p)
    SetUnitState(u.handle, UNIT_STATE_MAX_MANA, 10000 * 10000 * 10000) --蓝量修正
    SetUnitManaPercentBJ(u.handle, 100)
    u:get_owner():selectUnit(u)
    u:add_buff("无敌")({
        time = 1
    })
end
game.instance:event_path("script\\系统\\角色\\复活.lua:105")("单位-死亡")(function(trg, u)
    if u:get_owner().thief then return end -- 初版独立管理生命次数和8秒复活。
    if u:get_owner():is_player() then
        if u:get_owner().hero == u then
            local time = 10
            if u:get_owner():is_self() then
                UI["英雄按钮"]['复活倒计时']:show()
            end
            u.revive_timer = u:loop(1 * 1000, function(ti)
                if u:get_owner():is_self() then
                    UI["英雄按钮"]['复活倒计时']:set_text(string.format("|Cffffffff复活中...|n%d|r", time - (ti.looped)))
                end
                if ti.looped >= time then
                    if u:get_owner():is_self() then
                        UI["英雄按钮"]['复活倒计时']:hide()
                    end
                    revive(u)
                    ti:remove()
                end
            end):on_timer()
        end
    end
end)
