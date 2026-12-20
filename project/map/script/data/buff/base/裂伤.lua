
local mt = game.buff["裂伤"]

function mt:on_add()
    local hero = self.source
    local target = self.target
    local damage = self.damage
    local level = self.level
    self.target:add("护甲降低",0.3)
    self.timer =  target:loop(self.timeout,function (ti)
        if not hero:get_owner():is_player() then
            hero:add("生命",-hero:get("生命")-hero:get("生命上限")*(damage*level))
        else
            hero:damage({target = target,damage = damage })
        end
        
    end)
end

function mt:on_remove(new)
    self.target:add("护甲降低",-0.3)
    self.timer:remove()
end

mt.on_cover = game.BUFF.TIME_COVER