
local mt = game.buff["无敌"]

function mt:on_add()
  self.target:add_restriction("无敌")
end

function mt:on_remove(new)
  self.target:remove_restriction("无敌")
end

mt.on_cover = game.BUFF.TIME_COVER
local mt = game.buff["免疫"]

function mt:on_add()
  self:add_trg(self.target:event_path("script\\data\\buff\\base\\无敌.lua:27")("受到伤害初始化")(function(trg, dmg)
    return true
  end))
end

mt.on_cover = game.BUFF.TIME_COVER
