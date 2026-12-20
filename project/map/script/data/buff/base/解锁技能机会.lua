
local mt = game.buff["解锁技能机会"]

function mt:on_add()
  local buff = self
  local unit = self.target
  local skl = unit:find_skill(buff.skill_name)
  if skl then
    buff.lock_skill = skl
    skl:enable()
    buff:add_trg(unit:event_path("script\\data\\buff\\base\\解锁技能机会.lua:10")("单位-施法结束")(function(trg, _, skill)
      if skill:is(skl) then
        buff:add_stack(-1)
      end
    end))
  end
end

function mt:on_remove()
  local buff = self
  local unit = self.target
  if buff.lock_skill then
    buff.lock_skill:disable()
  end
end

function mt:on_cover(new)
  local buff = self
  local unit = buff.target
  local u = buff.source
  buff.max_stack = math.max(new.max_stack or 1, buff.max_stack or 1)
  buff:add_stack(new:get_stack())
  if buff.fresh_time_on_cover then
    buff:set_remaining(math.max(new.time, buff:get_remaining()))
  end
  return false
end
