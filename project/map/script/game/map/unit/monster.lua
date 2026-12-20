
local mt = game.player.__index
local monster_data = XLS["单位模板Byname"]
local model_data = XLS["模型Byname"]
local attr_data = {}
local state38 = jass.ConvertUnitState(38)
local kill_reward_cache = {}
local rnd = game.rnd.create("怪物生成")

function mt:create_unit_fromxls(name, pos, facing, ai)
  local no_skill = false
  local force_attribute_id
  if type(name) == "table" then
    local data = name
    name = data.name
    pos = data.pos
    facing = data.facing
    ai = data.ai
    no_skill = data.no_skill
    force_attribute_id = data.force_attribute_id
  end
  local monster_data = monster_data[name]
  if not monster_data then
    error_handle("未找到怪物数据(基础模板):" .. name, true)
    return
  end
  local u
  local mb_name = ("怪物模板%d"):format(monster_data["模板ID"])
  u = self:create_unit(mb_name, pos, facing)
  if not u then
    error_handle("怪物创建失败:" .. name .. ":" .. mb_name, true)
    return
  end
  u.show_name = monster_data.show_name == "" and name or monster_data.show_name
  u.name = name
  for index, tp in ipairs(monster_data["类型"]) do
    u:add_type(tp)
  end
  for index, tp in ipairs(monster_data["限制"]) do
    u:add_restriction(tp)
  end
  u.kill_gold = monster_data["金币掉落"]
  u.kill_xp = monster_data["经验值"]
  u.kill_lumber = monster_data["咒石掉落"]
  if monster_data["武器"] ~= "" then
    u:add_weapon(monster_data["武器"], 1)
  end
  if monster_data["模型"] ~= "" then
    u:add_model(monster_data["模型"], 0)
  end
  if monster_data["模型缩放"] ~= 1 and 0 < monster_data["模型缩放"] then
    u:set_size(monster_data["模型缩放"])
  end
  u:set_collision(monster_data["碰撞体积"] or XLS['模型Byname'][name].collision)
  u:set_point_mover2(u:get_point())
  if monster_data.art and monster_data.art ~= "" then
    u.art = monster_data.art
  end
  if #monster_data["颜色"] == 4 then
    local r, g, b, a = table.unpack(monster_data["颜色"])
    u:setColor(r, g, b, a)
  end
  local attr_list = {
    "攻击间隔",
    "移动速度",
    "索敌范围",
    "攻击距离",
    "回防范围",
    --"分裂攻击",
    --"分裂范围",
    "对主城伤害"
  }
  for _, aname in ipairs(attr_list) do
    if aname ~= "攻击间隔" or monster_data[aname] ~= 0 then
      u:set(aname, monster_data[aname])
    end
  end
  if monster_data["出生特效"] ~= "" then
    game.effect_ex({
      name = monster_data["出生特效"],
      follow = u,
      time = -1
    })
  end
  if monster_data["常驻特效"] ~= "" then
    u.stand_effect = game.effect_ex({
      name = monster_data["常驻特效"],
      follow = u,
      time = false
    })
  end
  if monster_data["平A特效_目标"] ~= "" then
    u.attack_effect = monster_data["平A特效_目标"]
  end
  u.XLS_data = monster_data
  local level_name = "普通模式" .. tostring(game.hard_level)
  local adata
  if adata then
    u.XLS_attr_data = adata
    for key, value in util.sortPairs(adata) do
      if key ~= "难度" and key ~= "ID" then
        u:set(key, value)
      end
    end
  end
  for index, skl_name in ipairs(monster_data["隐藏技能"]) do
    if skl_name ~= "" then
      u:add_skill(skl_name, "隐藏")
    else
      log.warn("单位的隐藏技能配置存在空字符串:", u.show_name)
    end
  end
  if not no_skill then
    for index, skl_name in ipairs(monster_data["显示技能"]) do
            
      if skl_name ~= "" then
        local sk_data = XLS['技能Byname'][skl_name]
        if sk_data then
           local po = game.key_list[sk_data.key]
       
        u:add_skill(skl_name,"英雄",po)
        else
          log.warn("技能不存在",skl_name)
        end
       
      else
        log.warn("单位的隐藏技能配置存在空字符串:", u.show_name)
      end
    end
  end
  if monster_data["出生BUFF"] then
    for index, buff_name in ipairs(monster_data["出生BUFF"]) do
      u:add_buff(buff_name)({})
    end
  end
  if ai then
    ai(u)
  end
  u:event_notify("单位-XLS初始化完毕", u)
  return u
end

function mt:create_monster(name, point, reg,v9)
  local u = self:create_unit_fromxls(name, point, reg)
  u.moster_data=v9
  
  if not u then
    return
  end
  u:add_type("怪物")
  u:event_notify("怪物-初始化完毕", u)
  return u
end

local auto_remove_list = {}
game.moster_auto_remove_timer = game.loop(5 * 1000, function()
  local t = game.clock()
  for i = #auto_remove_list, 1, -1 do
    local value = auto_remove_list[i]
    if t - value.auto_remove_time >= 5000 then
      value:remove()
      table.remove(auto_remove_list, i)
    end
  end
end)

game.instance:event_path("script\\game\\map\\unit\\monster.lua:161")("单位-死亡")(function(trg, u)
  if u.XLS_data and u.XLS_data["死亡特效"] and u.XLS_data["死亡特效"] ~= "" then
    game.effect_ex({
      name = u.XLS_data["死亡特效"],
      point = u:get_point(),
      time = -1
    })
  end
   if u:is_type("攻城怪") then
    table.removeValue(game.state.monster_Count,u)
   end
  --删除尸体
  if not u.no_auto_remove then
    if (not u:get_owner():is_player()) or not u:is_hero() then
      if not u.auto_remove_time then
        if u:get_data("复活时间", 0) == 0 then
          u.auto_remove_time = game.clock()
          table.insert(auto_remove_list, u)
        end
      end
    end
  else
    u:remove()
  end
end)
game.instance:event_path("script\\game\\map\\unit\\monster.lua:171")("造成伤害结束-统计")(function(trg, dmg)
  if not dmg:is_common_attack() then
    return
  end
  local s = dmg.source
  local t = dmg.target
  if s.XLS_data and s.XLS_data["平A特效_自身"] and s.XLS_data["平A特效_自身"] ~= "" then
    game.effect_ex({
      name = s.XLS_data["平A特效_自身"],
      follow = s,
      auto_facing = true,
      time = -1
    })
  end
end)

function game.try_get_unit_attr(name)
  local monster_data = monster_data[name]
  if not monster_data then
    return
  end
  local level_name = "普通模式" .. tostring(game.hard_level)
  local adata
  if adata then
    return adata
  end
end

function game.get_unit_show_name(name)
  local monster_data = monster_data[name]
  if not monster_data then
    return "[未知单位]"
  end
  return monster_data.show_name == "" and name or monster_data.show_name
end

game.instance:event_path("script\\game\\map\\unit\\monster.lua:213")("游戏-刷新单位模型")(function(trg)
  local released = {}
  for _, u in ipairs(game.unit.all_units_list) do
    if u:is_alive() and not u.name:match("^%d级金币怪$") and u:get_owner().id > 5 then
      if game.enable_simple_mdl then
        local is_melee = u:isMelee()
        local is_boss = u:is_type("首领")
        local model = ""
        if is_boss then
          if is_melee then
            model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
          else
            model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
          end
        elseif is_melee then
          model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
        else
          model = "3571e9bdfc1c88b94a8b237643bbf203.mdx"
        end
        japi.SetUnitModel(u.handle, model)
        local path = u:get_model_file()
        if not released[path] then
          released[path] = true
          japi.ReleaseModel(path)
        end
      else
        japi.SetUnitModel(u.handle, u:get_model_file())
      end
      u:set_size()
    end
  end
end)
