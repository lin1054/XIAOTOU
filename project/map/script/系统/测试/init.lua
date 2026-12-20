require '系统.测试.英雄'

game.instance:event_path("系统\\职业\\实现\\召唤师.lua.lua:53")("单位-获得技能")(function(trg, _, skl)
    if skl['目标类型'] == "单位目标" then
        skl.target_type = game.skill.TARGET_TYPE_UNIT
    elseif skl['目标类型'] == "点目标" then
        skl.target_type = game.skill.TARGET_TYPE_POINT
    elseif skl['目标类型'] == "单位或点目标" then
        skl.target_type = game.skill.TARGET_TYPE_UNIT_OR_POINT
    end
end)
game.t_item = game.item.create("怀特的腿",0,0)
--japi.DzSetItemCollisionSize(game.t_item.handle,32.0)
game.t_item.not_select = true
game.t_item:set_visible(false)