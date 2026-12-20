
local mt = game.skill["移动"]

function mt:on_cast_start()
  local hero = self.owner
  local target = self.target
  if target then
    hero:issue_order("move", target)
  end
end

local mt = game.skill["停止"]

function mt:on_cast_start()
  local hero = self.owner
  hero:issue_order("stop")
end

local mt = game.skill["巡逻"]

function mt:on_cast_start()
  local hero = self.owner
  local target = self.target
  if target then
    hero:issue_order("patrol", target)
  end
end



local mt = game.skill["攻击"]

function mt:on_add()
  local skill = self
  local hero = self.owner
  local skill = self
  local hero = self.owner
  local damages = {}
  skill:set("5sdps_num", 0)
  skill:set("5sdps", 0)
  skill:set("5sc", 0)
  skill:set("5sc_a", 0)
  skill:set("5sc_b", 0)
  skill:set("15sdps_num", 0)
  skill:set("15sdps", 0)
  skill:set("15sc", 0)
  skill:set("15sc_a", 0)
  skill:set("15sc_b", 0)
  skill:set("5sdps_a", 0)
  skill:set("15sdps_a", 0)
  skill:set("5sdps_b", 0)
  skill:set("15sdps_b", 0)
  local colors = {
    ["物理"] = "|cffffc933",
    ["魔法"] = "|cff43d3ff",
    ["真实"] = "|cffc4c4c4",
    ["缺失"] = "|cffff8888"
  }
  local t1, t2 = hero:get_owner():event_path("script\\data\\skill\\命令.lua:78")("玩家-造成伤害结束-统计")(function(trg, dmg)
    local t = game.clock()
    local num = 0
    local cirt_flag = dmg:is_crit()
    local skl = dmg.skill
    local title = dmg.damage_tip or skl and skl:get_base_title()
    if title == "" and skl then
      title = skl.name
    end
    table.insert(damages, 1, {
      game.clock(),
      dmg.current_damage,
      dmg.damage_type,
      title or dmg:is_common_attack() and "普通攻击" or dmg.damage_tip or "未知",
      cirt_flag
    })
    num = num + dmg.current_damage
    t = t - 15000
    for i = #damages, 1, -1 do
      local d = damages[i]
      if t > d[1] then
        damages[i] = nil
      end
    end
  end), hero:loop_path("script\\data\\skill\\命令.lua:101")(500, function()
    local t = game.clock() - 15000
    local t2 = game.clock() - 5000
    local sum = {
      0,
      0,
      0,
      0,
      0,
      0
    }
    local sum2 = {
      0,
      0,
      0,
      0,
      0,
      0
    }
    local by_skill = {}
    local by_skill2 = {}
    local skl_sum = 0
    local total_damage_count = #damages
    local cirt_count = 0
    for i = #damages, 1, -1 do
      local d = damages[i]
      if d[5] and d[5] then
        cirt_count = cirt_count + 1
      end
      if t > d[1] then
        damages[i] = nil
      elseif t2 > d[1] then
        if d[3] == "物理" then
          sum[1] = sum[1] + d[2]
          sum[4] = sum[4] + 1
        elseif d[3] ~= "真实" then
          sum[2] = sum[2] + d[2]
          sum[5] = sum[5] + 1
        else
          sum[3] = sum[3] + d[2]
          sum[6] = sum[6] + 1
        end
      else
        if d[3] == "物理" then
          sum2[1] = sum2[1] + d[2]
          sum2[4] = sum2[4] + 1
        elseif d[3] ~= "真实" then
          sum2[2] = sum2[2] + d[2]
          sum2[5] = sum2[5] + 1
        else
          sum2[3] = sum2[3] + d[2]
          sum2[6] = sum2[6] + 1
        end
        if d[3] == "物理" then
          sum[1] = sum[1] + d[2]
          sum[4] = sum[4] + 1
        elseif d[3] ~= "真实" then
          sum[2] = sum[2] + d[2]
          sum[5] = sum[5] + 1
        else
          sum[3] = sum[3] + d[2]
          sum[6] = sum[6] + 1
        end
      end
      if true or ui.holdingKeys.ALT then
        local key = d[3] .. "-" .. d[4]
        by_skill[key] = (by_skill[key] or 0) + d[2]
        skl_sum = skl_sum + d[2]
      end
    end
    skill:set("5sdps_num", (sum2[1] + sum2[2] + sum2[3]) / 5)
    skill:set("5sdps", string.conver_number((sum2[1] + sum2[2] + sum2[3]) / 5))
    skill:set("15sdps_num", (sum[1] + sum[2] + sum[3]) / 15)
    skill:set("15sdps", string.conver_number((sum[1] + sum[2] + sum[3]) / 15))
    skill:set("5sdps_a", string.conver_number(sum2[1] / 5))
    skill:set("15sdps_a", string.conver_number(sum[1] / 15))
    skill:set("5sdps_b", string.conver_number(sum2[2] / 5))
    skill:set("15sdps_b", string.conver_number(sum[2] / 15))
    skill:set("5sc", string.conver_number(sum2[4] + sum2[5] + sum2[6]))
    skill:set("15sc", string.conver_number(sum[4] + sum[5] + sum[6]))
    skill:set("5sc_a", string.conver_number(sum2[4]))
    skill:set("15sc_a", string.conver_number(sum[4]))
    skill:set("5sc_b", string.conver_number(sum2[5]))
    skill:set("15sc_b", string.conver_number(sum[5]))
    skill:set("extra_info", ("|r====DPS统计(5秒)====\n|cff00ffff平均:|r |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n|cff00ffff物理:|r |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n|cff00ffff魔法:|r |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n|n|cff00ffff====DPS统计(15秒)====|r\n|cff00ffff平均:|r |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n|cff00ffff物理:|r |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n|cff00ffff魔法:|r |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n(附加伤害均单独算作伤害次数)\n|cff00ccff按住ALT显示详细技能伤害|r"):format(skill["5sdps"], skill["5sc"], skill["5sdps_a"], skill["5sc_a"], skill["5sdps_b"], skill["5sc_b"], skill["15sdps"], skill["15sc"], skill["15sdps_a"], skill["15sc_a"], skill["15sdps_b"], skill["15sc_b"]))
    if true or ui.holdingKeys.ALT then
      local keys = {}
      for key, value in pairs(by_skill) do
        table.insert(keys, key)
      end
      table.sort(keys, function(key1, key2)
        return by_skill[key1] > by_skill[key2]
      end)
      if total_damage_count == 0 then
        total_damage_count = 1
      end
      local builder = {
        ("暴击:%.1f%%"):format(cirt_count / total_damage_count * 100)
      }
      table.insert(builder, string.format("平均 |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n物理 |cffffbe44%s|r/秒(|cffffbe44%s|r次)\n魔法 |cffffbe44%s|r/秒(|cffffbe44%s|r次)", skill["15sdps"], skill["15sc"], skill["15sdps_a"], skill["15sc_a"], skill["15sdps_b"], skill["15sc_b"]))
      for i = 1, 15 do
        local key = keys[i]
        if not key or by_skill[key] <= 0 then
          break
        end
        table.insert(builder, key .. " : " .. string.conver_number(by_skill[key] / 15) .. "  (" .. string.format("%.1f", by_skill[key] / skl_sum * 100) .. "%)|r")
      end
      builder = table.concat(builder, "|n")
      skill:set("extra_info", string.format("|r====DPS统计(15秒)====\n%s", builder))
    end
  end)
  skill:add_trg(t1)
  skill:add_timer(t2)
  skill:set("t1", t1)
  skill:set("t2", t2)
  skill:set("extra_info", "右键开启DPS统计|n不用时请右键关闭统计,会影响游戏性能")
  t1:disable()
  t2:pause()
  skill:set("data_enable", false)
end

function mt:on_cast_start()
  local hero = self.owner
  local target = self.target
  if target then
    hero:issue_order("attack", target)
  end
end

function mt:on_mouse_right_click(player)
  local skill = self
  if skill:get("data_enable") then
    skill:set("extra_info", "右键开启DPS统计|n不用时请右键关闭统计,会影响游戏性能")
    local t1 = skill:get("t1")
    local t2 = skill:get("t2")
    t1:disable()
    t2:pause()
    skill:set("data_enable", false)
    game.wait_path("script\\data\\skill\\命令.lua:259")(0, game.fresh_all_tooltip)
  else
    local t1 = skill:get("t1")
    local t2 = skill:get("t2")
    t1:enable()
    t2:resume()
    skill:set("data_enable", true)
    t2:on_timer()
    game.wait_path("script\\data\\skill\\命令.lua:268")(0, game.fresh_all_tooltip)
  end
end
