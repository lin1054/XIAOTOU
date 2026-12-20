
local mt = game.buff["受到伤害修正"]

function mt:on_add()
  local buff = self
  local unit = buff.target
  local u = buff.source
  buff:add_trg(unit:event_path("script\\data\\buff\\base\\伤害修正.lua:7")("受到伤害效果")(function(trg, dmg)
    if buff.only_self and dmg.source ~= u then
      return
    end
    if buff.require_damage_type and not dmg:is_type(buff.require_damage_type) then
      return
    end
    if buff.require_damage_skill and (not dmg.skill or dmg.skill.name ~= buff.require_damage_skill) then
      return
    end
    if buff.damage_methon == "add" then
      dmg:add(buff.change_val / 100 * buff:get_stack())
    elseif buff.damage_methon == "mul" then
      dmg:mul((buff.change_val / 100 + 1) ^ buff:get_stack())
    elseif buff.damage_methon == "set" then
      dmg:set_current_damage(buff.change_val)
    end
  end))
end

function mt:on_cover(new)
  local buff = self
  local unit = buff.target
  local u = buff.source
  if not buff.can_cover_from_different_source and u ~= new.source then
    return false
  end
  buff.max_stack = math.max(new.max_stack or 1, buff.max_stack or 1)
  buff:add_stack(new:get_stack())
  if buff.fresh_time_on_cover then
    buff:set_remaining(math.max(new.time, buff:get_remaining()))
  end
  return false
end

local mt = game.buff["造成伤害修正"]

function mt:on_add()
  local buff = self
  local unit = buff.target
  local u = buff.source
  local waiting
  buff:add_trg(unit:event_path("script\\data\\buff\\base\\伤害修正.lua:46")("造成伤害开始")(function(trg, dmg)
    if buff.only_self and dmg.source ~= u then
      return
    end
    if buff.require_attack_damage and not dmg:is_attack() then
      return
    end
    if buff.require_damage_type and not dmg:is_type(buff.require_damage_type) then
      return
    end
    if buff.require_damage_skill and (not dmg.skill or dmg.skill.name ~= buff.require_damage_skill) then
      return
    end
    if buff.damage_methon == "add" then
      dmg:add(buff.change_val / 100 * buff:get_stack())
    elseif buff.damage_methon == "mul" then
      dmg:mul((buff.change_val / 100 + 1) ^ buff:get_stack())
    elseif buff.damage_methon == "set" then
      dmg:set_current_damage(buff.change_val)
    end
    if buff.trigger_and_remove and not waiting then
      waiting = game.wait_path("script\\data\\buff\\base\\伤害修正.lua:61")(buff.trigger_and_remove * 1000, function()
        if not buff.removed then
          buff:remove()
        end
      end)
    end
  end))
end

function mt:on_cover(new)
  local buff = self
  local unit = buff.target
  local u = buff.source
  if not buff.can_cover_from_different_source and u ~= new.source then
    return false
  end
  buff.max_stack = math.max(new.max_stack or 1, buff.max_stack or 1)
  buff:add_stack(new:get_stack())
  if buff.fresh_time_on_cover then
    buff:set_remaining(math.max(new.time, buff:get_remaining()))
  end
  return false
end
