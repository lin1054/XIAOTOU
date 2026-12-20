
local mt = game.buff["隐身"]
mt.trg_attack = nil
mt.trg_spell = nil
mt.remove_when_attack = true
mt.remove_when_spell = true

function mt:on_add()
  self.target:add_restriction("隐身")
  self.target:add_restriction("飞行")
  if self.remove_when_attack then
    self.trg_attack = self.target:event_path("script\\data\\buff\\base\\隐身.lua:12")("单位-攻击出手")(function(_, dmg)
      self:remove()
      if self.on_attack_remove then
        self.on_attack_remove(dmg)
      end
    end)
  end
  if self.remove_when_spell then
    self.trg_spell = self.target:event_path("script\\data\\buff\\base\\隐身.lua:20")("技能-施法开始")(function(_, _, skl)
      self:remove()
      if self.on_skl_remove then
        self.on_skl_remove(skl)
      end
    end)
  end
end

function mt:on_remove()
  self.target:remove_restriction("隐身")
  self.target:remove_restriction("飞行")
 
  if self.trg_attack then
    self.trg_attack:remove()
  end
  if self.trg_spell then
    self.trg_spell:remove()
  end
end

mt.on_cover = game.BUFF.TIME_COVER
