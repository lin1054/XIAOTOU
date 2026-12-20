local func_patch = {
  isActive = function(self)
    return not not self._inactive_timer
  end,
  forceInactive = function(self)
    local f = not not self._inactive_timer
    self._inactive_time = nil
    if f then
      self._inactive_timer:remove()
      self._inactive_timer = nil
      self:event_notify("单位-脱离战斗", self)
    end
  end
}
local pt = 3500
game.instance:event_path("script\\rule\\机制_战斗状态.lua:20")("玩家-注册英雄")(function(trg, p, h)
  for k, v in pairs(func_patch) do
    h[k] = v
  end
  local newt = function()
    return h:loop_path("script\\rule\\机制_战斗状态.lua:25")(pt, function()
      if h._inactive_time > game.clock() then
        h._inactive_timer.timeout = h._inactive_time - game.clock()
      else
        h:forceInactive()
      end
    end)
  end
  h:event_path("script\\rule\\机制_战斗状态.lua:33")("造成伤害结束-统计")(function(trg, dmg)
    local u = dmg.target
    if u:get_owner():is_ally(p) then
      return
    end
    if u.name:match("^%d级金币怪") then
      return
    end
    h._inactive_time = game.clock() + pt
    local f = not not h._inactive_timer
    h._inactive_timer = h._inactive_timer or newt()
    if not f then
      h:event_notify("单位-进入战斗", h, u)
    end
  end)
  h:event_path("script\\rule\\机制_战斗状态.lua:46")("受到伤害结束-统计")(function(trg, dmg)
    local u = dmg.source
    if dmg.killed and not h:isActive() then
      return
    end
    if u:get_owner():is_ally(p) then
      return
    end
    if u.name:match("^%d级金币怪") then
      return
    end
    h._inactive_time = game.clock() + pt
    local f = not not h._inactive_timer
    h._inactive_timer = h._inactive_timer or newt()
    if not f then
      h:event_notify("单位-进入战斗", h, u)
    end
  end)
  h:event_path("script\\rule\\机制_战斗状态.lua:59")("单位-添加状态")(function(trg, _, u, buff)
    if u:get_owner():is_ally(p) then
      return
    end
    if u.name:match("^%d级金币怪") then
      return
    end
    if not buff.debuff then
      return
    end
    if not buff.control or buff.control <= 5 then
      return
    end
    h._inactive_time = game.clock() + pt
    local f = not not h._inactive_timer
    h._inactive_timer = h._inactive_timer or newt()
    if not f then
      h:event_notify("单位-进入战斗", h, u)
    end
  end)
end)

function game.unit.__index:isActive()
  if self.ai_master then
    return self.ai_master:isActive()
  end
  return not not self._patience_timer
end

function game.unit.__index:forceInactive()
  local f = not not self._patience_timer
  self._patience_time = nil
  if self._patience_timer then
    self._patience_timer:remove()
    self._patience_timer = nil
  end
  self:set_current_target()
  if f then
    self:event_notify("单位-脱离战斗", self)
  end
  if self:is_alive() then
    self:order_back()
  end
end

local init_attack = function(u, target)
  if not u:is_alive() then
    return
  end
  if not target:is_alive() then
    return
  end
  local isa = u:isActive()
  if u:get_current_target() ~= target then
    u:set_current_target(target)
    u:issue_order("attack", target)
  end
  u:set_patience_time()
  if not isa then
    u:event_notify("单位-进入战斗", u, target)
  end
end

function game.unit.__index:get_current_target()
  if not self._current_attack_target then
    return
  end
  if not self:is_alive() then
    self._current_attack_target = nil
    return
  end
  local u = game.unit.all_units[self._current_attack_target]
  if u and u:is_alive() then
    return u
  end
end

function game.unit.__index:set_current_target(u)
  self._current_attack_target = u and u.handle
end

function game.unit.__index:is_in_atk_range(u)
  return self:get_point() * u:get_point() <= self:get("索敌范围")
end

function game.unit.__index:is_in_pursue_range(u)
  return true -- self:get_point() * u:get_point() <= self:get("回防范围")
end

function game.unit.__index:order_back()
  self:issue_order("attack", self:getBornPoint())
end

local pt = 4000

function game.unit.__index:set_patience_time(t)
  self._patience_time = game.clock() + (t or pt)
  local f = self._patience_timer
  self._patience_timer = f or self:loop_path("script\\rule\\机制_战斗状态.lua:154")(500, function(timer)
    local u = self:get_current_target()
    if not (u and self:is_in_pursue_range(u)) or not (self._patience_time > game.clock()) then
      self:forceInactive()
    end
  end)
end

local origin_issue_order = game.unit.__index.issue_order

function game.unit.__index:issue_order(order, target, ...)
  if order == "attack" and target.type == "unit" and not self:get_owner():is_player() and not target:get_owner():is_ally(game.player[1]) then
    self:set_current_target(target)
  end
  return origin_issue_order(self, order, target, ...)
end

game.instance:event_path("script\\rule\\机制_战斗状态.lua:180")("单位-注意到目标")(function(trg, u, target)
  if u:get_owner():is_ally(game.player[1]) then
    return
  end
  if u.name:match("^%d级金币怪") then
    return
  end
  if not target:get_owner():is_player() then
    return
  end
  local order, oid = u:getOrder()
  if oid == 0 then
    u:issue_order("attack", target)
  end
  init_attack(u, target)
end)
game.instance:event_path("script\\rule\\机制_战斗状态.lua:193")("受到伤害结束-统计")(function(trg, dmg)
  if dmg.DOT then
    return
  end
  local target = dmg.source_spawner or dmg.source
  local u = dmg.target
  if not u:is_alive() then
    return
  end
  if u.name:match("^%d级金币怪") then
    return
  end
  if u:get_owner():is_ally(game.player[1]) then
    return
  end
  if not target:get_owner():is_player() then
    return
  end
  if u:isActive() then
    local cu = u:get_current_target()
    if cu and u:is_in_atk_range(cu) then
      if cu == target then
        u:set_patience_time()
      end
    elseif u:is_in_atk_range(target) then
      init_attack(u, target)
    elseif cu and u:is_in_pursue_range(cu) then
      if cu == target then
        u:set_patience_time()
      end
    elseif u:is_in_pursue_range(target) then
      init_attack(u, target)
    else
      local order, oid = u:getOrder()
      if oid == 0 then
        u:order_back()
      end
    end
  elseif u:is_in_pursue_range(target) then
    init_attack(u, target)
  else
    local order, oid = u:getOrder()
    if oid == 0 then
      u:order_back()
    end
  end
end)
game.instance:event_path("script\\rule\\机制_战斗状态.lua:248")("造成伤害结束-统计")(function(trg, dmg)
  if dmg.DOT then
    return
  end
  local target = dmg.target
  local u = dmg.source
  if u.name:match("^%d级金币怪") then
    return
  end
  if u:get_owner():is_ally(game.player[1]) then
    return
  end
  if not target:get_owner():is_player() then
    return
  end
  if dmg:is_common_attack() then
    init_attack(u, target)
  end
end)
game.instance:event_path("script\\rule\\机制_战斗状态.lua:262")("单位-硬直结束")(function(trg, u)
  if u:get_owner():is_ally(game.player[1]) then
    return
  end
  if u.name:match("^%d级金币怪") then
    return
  end
  local cu = u:get_current_target()
  if cu and u:is_in_pursue_range(cu) then
    u:set_patience_time()
  else
    cu = game.selector():in_range(u, u:get("索敌范围")):is_enemy(u):sort_nearest(u):first()
    if cu then
      init_attack(u, cu)
    end
  end
end)
game.instance:event_path("script\\rule\\机制_战斗状态.lua:279")("单位-脱离强控")(function(trg, u, buff)
  if u:get_owner():is_ally(game.player[1]) then
    return
  end
  if u.name:match("^%d级金币怪") then
    return
  end
  local cu = u:get_current_target()
  if cu and u:is_in_pursue_range(cu) then
    u:set_patience_time()
  else
    cu = game.selector():in_range(u, u:get("索敌范围")):is_enemy(u):sort_nearest(u):first()
    if cu then
      init_attack(u, cu)
    end
  end
end)
