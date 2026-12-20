
local mt = game.buff["冻伤"]

function mt:on_add()
    local hero = self.source
    local target = self.target
    local atk_speed = self.atk_speed
    local mover_speed = self.mover_speed
    local hp_reply = self.hp_reply
    local value = atk_speed
    local value2 = mover_speed
    local value3 = hp_reply
    target:add("攻速降低",-value)
    target:add("移速降低",-value2)
    target:add("生命恢复",-value3)
    self.timer =  target:loop(self.timeout,function (ti)
        if not hero:get_owner():is_player() then
            hero:add("生命",-hero:get("生命")-hero:get("生命上限")*(damage*level))
        else
            hero:damage({target = target,damage = damage })
        end

    end)
end

function mt:on_remove(new)
    local hero = self.source
    local target = self.target
    local value = self.atk_speed
    local value2 = self.mover_speed
    local value3 = self.hp_reply
    target:add("攻速降低",value)
    target:add("移速降低",value2)
    target:add("生命恢复",-value3)
    self.timer:remove()
end

mt.on_cover = game.BUFF.TIME_COVER