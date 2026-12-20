game.instance:event_path("script\\系统\\机制\\消耗品消耗.lua:1")("单位-获得物品")(function(trg, unit, item)
    if item.filter_type == "力量提升" then
        unit:wait(0,function (ti)
            item.skill:cast_by_client()
            ti:remove()
        end)
        item.auto_use = true
    end
    
end)
game.instance:event_path("script\\系统\\机制\\消耗品消耗.lua:1")("单位-施法结束")(function(trg, u, cast)
    if cast:get_name()~="攻击" and not cast.is_auto_cast then
        --u:issue_order("stop")
    end
    local it = cast.item
    if it then
        if it:is_type("消耗品") and not it.no_clear then
            it:add_count(-1)
            it:check_zero_delete()
        else
            it.no_clear = false
        end
    end
    
end)


game.instance:event_path("script\\rule\\系统_技能书.lua:134")("物品-构造")(function(trg, item, exdata)
    if item:is_type("消耗品") or item:is_type("材料") then
        item.zero_delete = true
    end
end)