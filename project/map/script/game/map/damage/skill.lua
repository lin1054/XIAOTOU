
local mt = game.skill_class.__index
mt.damage_attr = nil
mt.damage_rate = nil
mt.damage_type = nil
mt.damage_factor = nil
mt.target = nil
mt.damage_with_element = nil
mt.damage_with_element_type = nil
mt.damage_with_breaktough = nil
mt.effect_on_damage = nil
local damage = game.damage
game.instance:event_path("script\\game\\map\\damage\\skill.lua:63")("技能-施法出手")(function(trg, unit, skill)
  if not skill.cast_shot_damage_enable then
    return
  end
  log.warn("施法出手",trg,unit,skill)
  skill:do_damage("cast_shot")
end)

function mt:do_damage(prefix)
  prefix = prefix or "cast_shot"
  local skill = self
  if not skill[prefix .. "_damage_attr1"] and not skill[prefix .. "_damage_base_val"] then
    return
  end
  local hero = skill.owner
  local selector = skill.target_selector
  local on_selector = skill.on_selector
  local target = skill.target
  local tp = skill.cast_target_point
  local area = skill.area or skill.hit_area
  if not selector and not on_selector then
    if not target then
      if not area then
        log.warn("技能缺少area/hit_area参数", skill.name)
        return
      end
      target = hero
    elseif target.type == "unit" then
      if not area then
        selector = game.selector():is(target)
      end
    elseif target.type == "point" and not area then
      log.warn("技能缺少area/hit_area参数", skill.name)
      return
    end
    selector = selector or game.selector():in_range(skill[prefix .. "_damage_follow"] and target or tp or hero, area):is_enemy(hero)
  end
  if target and not skill[prefix .. "_damage_follow"] and area then
    target = skill.cast_target_point
  end
  if not on_selector and selector.type == "data" then
    local args = table.clone(selector)
    selector = game.selector():is_enemy(hero)
    local fn = table.remove(args, 1)
    skill.middle = skill.cast_source_point - {
      hero:get_facing(),
      (skill.area or skill.hit_area) / 2
    }
    for index, value in ipairs(args) do
      if value == "facing" then
        value = hero:get_facing()
      end
      args[index] = type(value) == "string" and skill[value] or value
    end
    selector[fn](selector, table.unpack(args))
  end
  local count = 0
  local rd = function()
    count = count + 1
    local postfix = ""
    local dv = skill.cast_shot_damage_base_val or 0
    local ext = "normal"
    if count == 1 and skill[prefix .. "_damage_count"] and 1 < skill[prefix .. "_damage_count"] then
      postfix = "_first"
      ext = "first"
    elseif count == skill[prefix .. "_damage_count"] and 1 < skill[prefix .. "_damage_count"] then
      postfix = "_final"
      ext = "final"
    end
    if not skill[prefix .. "_damage_attr" .. postfix .. "1"] then
      postfix = ""
    end
    if on_selector then
      local s, t = on_selector(skill)
      selector = s
      if t then
        target = t
      end
    end
    if target then
      if skill[prefix .. "_damage_follow"] and target.type == "unit" then
        game.effect_ex({
          name = skill[prefix .. "_effect_damage" .. postfix] or skill[prefix .. "_effect_damage"] or false,
          point = target:get_point(),
          area = area,
          follow = skill[prefix .. "_damage_follow"] and target or tp,
          time = skill[prefix .. "_effect_damage_time"] or nil
        })
      else
        game.effect_ex({
          name = skill[prefix .. "_effect_damage" .. postfix] or skill[prefix .. "_effect_damage"] or false,
          point = target:get_point(),
          area = area,
          time = skill[prefix .. "_effect_damage_time"] or nil
        })
      end
    end
    local i = 1
    while skill[prefix .. "_damage_attr" .. postfix .. i] do
      dv = dv + hero:get(skill[prefix .. "_damage_attr" .. postfix .. i]) * skill[prefix .. "_damage_rate" .. postfix .. i] / 100
      i = i + 1
    end
    selector:set_skill(skill)
    local dmg_rate = 1
    if skill[prefix .. "_damage_share" .. postfix] then
      local c = selector:count()
      dmg_rate = dmg_rate / c ^ skill[prefix .. "_damage_share" .. postfix]
    end
    selector:each_do(function(u, index)
      local d = table.clone(skill[prefix .. "_damage_data" .. postfix] or {})
      local dmg_rate = dmg_rate
      if skill[prefix .. "_damage_decay_distance" .. postfix] then
        dmg_rate = dmg_rate * (skill[prefix .. "_damage_decay_distance" .. postfix] - u:get_point() * selector.center:get_point()) / skill[prefix .. "_damage_decay_distance" .. postfix]
      end
      if dmg_rate <= 0 then
        return
      end
      d.target = u
      d.damage = dv * dmg_rate
      local i = 1
      while skill[prefix .. "_damage_target_attr" .. postfix .. i] do
        d.damage = d.damage + hero:get(skill[prefix .. "_damage_target_attr" .. postfix .. i]) * skill[prefix .. "_damage_target_rate" .. postfix .. i] / 100
        i = i + 1
      end
      d.damage_type = skill[prefix .. "_damage_type" .. postfix] or skill[prefix .. "_damage_type"] or hero:get_attack_type()
      d.source = hero
      d[ext] = true
      skill:damage(d)
    end)
  end
  local d = function()
    rd()
    if skill[prefix .. "_damage_count"] and skill[prefix .. "_damage_count"] > 1 then
      game.timer_path("script\\game\\map\\damage\\skill.lua:200")((skill[prefix .. "_damage_interval"] or 0) * 1000, skill[prefix .. "_damage_count"] - 1, rd)
    end
  end
  if skill[prefix .. "_damage_delay"] then
    game.wait_path("script\\game\\map\\damage\\skill.lua:204")(skill[prefix .. "_damage_delay"] * 1000, d)
  else
    d()
  end
end

function mt:damage(data)
  if not self.owner then
    damage.new(data)
    return data
  end
  if data.skill == nil then
    data.skill = self
  end
  if not data.source then
    data.source = self.owner
  end
  if not data.source_attr_snap and self:is_cast() and self.snap_attr then
    data.source_attr_snap = self.snap_attr
  end
  if data.source and not data.damage then
    data.damage = (data.source_attr_snap or data.source):get(self.damage_attr or "攻击") * (self.damage_rate or 100) / 100
  end
  if not data.damage_type then
    data.damage_type = self.damage_type or data.source:get_attack_type()
  end
  if self.damage_factor then
    data.damage = data.damage * self.damage_factor / 100
  end
  local ele_list = {"火焰","冰霜","闪电","神圣","邪恶"}
  for key, value in pairs(ele_list) do
    if data.skill:is_tag(value) then
      data.element = value
    end
  end
  local dpt = {"物理","法术"}
  for key, value in pairs(dpt) do
    if data.skill:is_tag(value) then
      data.damage_type = value
    end
  end
  if data.aoe == nil then
    data.aoe = self.area and self.area >= 50
  end
  if not data.target and self.target and self.target.type == "unit" then
    data.target = self.target
  elseif not data.target then
    log.error("技能伤害没有设定target")
  end
  if not data.damage_center then
    if self.target then
      data.damage_center = self.target:get_point()
    else
      data.damage_center = data.source:get_point()
    end
  end
  game.effect_ex({
    name = self.effect_on_damage or false,
    follow = data.target
  })
  damage.new(data)
  if self.damage_with_breaktough then
    data:damage_end_callback(function(dmg)
      if dmg.target:is_alive() then
        dmg.target:cost_toughness(self.damage_with_breaktough + (dmg.damage_with_breaktough or 0), dmg.source)
      end
    end)
  end
  return data()
end