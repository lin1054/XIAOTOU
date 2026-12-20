
local mt = game.buff["混乱"]
mt.order_control = true
function mt:on_add()
  local unit = self.target
  for buff in unit:each_buff() do
    if buff.order_control and buff ~= self then
      self.target:wait_path("script\\data\\buff\\base\\混乱.lua:10")(0, function()
        self:remove()
      end)
      return
    end
  end
  if unit.lastest_order then
    self.recover_order = {
      unit.lastest_order[1],
      unit.lastest_order[2]
    }
  end
  self.target:cast_stop()
  --self.target:add_restriction("缴械")
  --self.target:add_restriction("禁魔")
  --self:add_attr("", -50)
  self.success_add = true
  local p = unit:get_point() - {
    game.rnd.skill(0, 359),
    500
  }
  self.timer = unit:loop_path("script\\data\\buff\\base\\混乱.lua:25")(500, function()
    p = unit:get_point() - {
      game.rnd.skill(0, 359),
      500
    }
    unit:issue_order("move", p)
  end)
  -- self.trg = unit:event_path("script\\data\\buff\\base\\混乱.lua:29")("单位-发布指令")(function(trg, unit, order, target, player_order)
  --   if (not target or target.type ~= "point" or math.floor(target[1]) ~= math.floor(p[1]) or math.floor(target[2]) ~= math.floor(p[2])) and self.target:is_alive() then
  --     self.recover_order = {order, target}
  --     trg:disable()
  --     unit:issue_order("move", p)
  --     trg:enable()
  --   end
  -- end)
  unit:issue_order("move", p)
end

function mt:on_remove()
  if self.trg then
    self.trg:remove()
    self.trg = nil
  end
  if self.timer then
    self.timer:remove()
    self.timer = nil
  end
  if self.success_add then
    --self.target:remove_restriction("缴械")
    --self.target:remove_restriction("禁魔")
  end
  if not self.target:is_alive() or not self.success_add then
    return
  end
  if self.recover_order and self.recover_order[1] then
    self.target:issue_order(self.recover_order[1] or "attack", self.recover_order[2] or self.target:get_point())
  else
    self.target:issue_order("attack", self.target:get_point())
  end
end