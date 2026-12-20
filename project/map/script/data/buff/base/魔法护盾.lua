
local mt = game.buff["魔法护盾"]

function mt:on_add()
    local hero = self.source
    local target = self.target
    local buff = self
    self.trg = game.instance:event_path("script\\map\\data\\buff\\base\\魔法护盾.lua:5")("单位-受到伤害")(function(_,event,data)
        local source = event.source
        local damage = data['伤害'] *0.98
        local mana = target:get("魔法")
        --总需要魔法
        local manaDamage = damage/2
        if mana<manaDamage then
            manaDamage = mana
        end
        data['伤害'] = data['伤害'] - manaDamage*2
        target:add("魔法",-manaDamage)
        if target:get("魔法")<=0 then
            buff:remove()
        end
    end)
end

function mt:on_remove(new)
    local hero = self.source
    local target = self.target
    self.trg:remove()
end

mt.on_cover = game.BUFF.TIME_COVER