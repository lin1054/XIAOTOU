
local mt = game.buff["霸体"]

function mt:on_add()
  self.trg = self.target:event_path("script\\data\\buff\\base\\霸体.lua:5")("单位-即将获得状态")(function(_, unit, buff)
    if buff.debuff and buff.control and buff.control <= self.anti_control then
      game.effect_ex({
        name = "抵挡魔法",
        follow = self.target,
        angle = self.target:get_point() / buff.source:get_point()
      })
      return true
    end
  end)
end

function mt:on_remove()
  self.trg:remove()
end

function mt:on_cover(dest)
  if dest.anti_control > self.anti_control then
    return
  end
  self:set_remaining(math.max(dest.time, self:get_remaining()))
  return true
end
