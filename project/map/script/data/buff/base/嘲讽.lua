
local mt = game.buff["嘲讽"]
mt.force_target = nil
mt.order_control = true
mt.disable_skill = false

function mt:on_add()
  self.force_target = self.force_target or self.source
  if not self.force_target then
    log.warn("嘲讽没有目标")
    self.target:wait_path("script\\data\\buff\\base\\嘲讽.lua:13")(0, function()
      self:remove()
    end)
    return
  end
  local unit = self.target
  for buff in unit:each_buff() do
    if buff.order_control and buff ~= self then
      self.target:wait_path("script\\data\\buff\\base\\嘲讽.lua:20")(0, function()
        self:remove()
      end)
      return
    end
  end
  if self.disable_skill then
    self.target:cast_stop()
    self.target:add_restriction("禁魔")
  end
  self.success_add = true
  if unit.lastest_order then
    self.recover_order = {
      unit.lastest_order[1],
      unit.lastest_order[2]
    }
  end
  self.trg = unit:event_path("script\\data\\buff\\base\\嘲讽.lua:32")("单位-发布指令")(function(trg, unit, order, target, player_order)
    if (not target or target.type ~= "unit" or target.uuid ~= self.force_target.uuid) and self.target:is_alive() then
      self.recover_order = {order, target}
      trg:disable()
      unit:issue_order("attack", self.force_target)
      trg:enable()
    end
  end)
  unit:issue_order("attack", self.force_target)
end

function mt:on_remove()
  if self.trg then
    self.trg:remove()
    self.trg = nil
  end
  if self.success_add and self.disable_skill then
    self.target:remove_restriction("禁魔")
  end
  if not self.target:is_alive() or not self.success_add then
    return
  end
  if self.recover_order and self.recover_order[1] then
    self.target:issue_order(self.recover_order[1] or "attack", self.recover_order[2] or self.target:get_point())
  end
end
