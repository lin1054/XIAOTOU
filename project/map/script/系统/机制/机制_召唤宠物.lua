local server = require("ui.server.util")
local client = require("ui.client.util")
game.data.skill["宠物移动"] = {
  tip = "瞬间移动到指令地点",
  art = "ReplaceableTextures\\PassiveButtons\\PASBTNScatterRockets.blp",
  passive = 1,
  blink_distance = 1000
}
local mt = game.skill["宠物移动"]

function mt:on_add()
  local skill = self
  local unit = self.owner
  if not unit:is_type("宠物") then
    log.warn("宠物移动技能被给了非宠物单位")
  end
  skill:add_static_trg(unit:event_path("script\\data\\skill\\宠物.lua:45")("伤害初始化")(function(trg, dmg)
    if dmg.target:is_enemy(unit) then
      return true
    end
  end))
  skill:add_static_trg(unit:event_path("script\\data\\skill\\宠物.lua:50")("受到伤害初始化")(function(trg)
    return true
  end))
  skill:add_trg(unit:event_path("script\\data\\skill\\宠物.lua:53")("单位-发布指令")(function(trg, unit, order, target, is_player,
                                                                                      orderid)
    if skill.follow_timer then
      skill.follow_timer:remove()
      skill.follow_timer = nil
    end
    if not target then
      return
    end
    if not is_player then
      return
    end
    if order == "显示" then
      return
    end
    if order:match("使用第%d格物品") then
      return
    end
    skill.follow_timer = unit:loop_path("script\\data\\skill\\宠物.lua:59")(500, function()
      local t = target
      local target = target:get_point()
      local sp = unit:get_point()
      if t.type == "item" and t.owner then
        skill.follow_timer:remove()
        skill.follow_timer = nil
        return
      end
      if sp * target > skill.blink_distance then
        local facing = unit:get_point() / target
        unit:set_facing(facing, true)
        if unit:blink(target, true, true, true) then
          game.effect_ex({
            name = "闪烁起点",
            follow = unit,
            high = unit:get_high()
          })
          game.effect_ex({
            name = "闪烁终点",
            point = target,
            high = unit:get_high()
          })
          unit:set_facing(facing, true)
        end
        if t.type ~= "unit" and skill.follow_timer then
          skill.follow_timer:remove()
          skill.follow_timer = nil
        end
      end
    end)
    skill.follow_timer:on_timer()
  end))
end
