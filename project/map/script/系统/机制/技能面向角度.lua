game.instance:event_path("系统\\机制\\技能面向角度.lua.lua:53")("技能-施法开始")(function(trg, unit, self)
    local skill = self
    local target = skill.target
    if target then
        if target.type=="unit" then
            target=target:get_point()
        end
        if target.type=="point" then
            unit:set_facing(unit:get_point() / target,true)
        end
    end
end)
