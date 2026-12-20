
local mt = game.buff["麻痹"]

function mt:on_add()
    local hero = self.source
    local target = self.target
    local damage = self.damage
    local level = self.level
    
    self.timer =  target:loop(self.timeout,function (ti)
        if math.random(0,100)<10 then
            target:add_buff("晕眩")({
                time = 0.5,
            })
        end
        
    end)
end

function mt:on_remove(new)
    self.timer:remove()
end

mt.on_cover = game.BUFF.TIME_COVER