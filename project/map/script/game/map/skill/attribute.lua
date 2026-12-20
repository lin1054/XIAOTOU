
--技能属性和技能提示相关
local mt = game.skill_class.__index
local def_rnd = game.rnd.create("技能属性")
local cn = string.conver_number
local hide_attr = {}
local allow_mul_attr = {
  ["局内力量"] = 1,
  ["局内敏捷"] = 1,
  ["局内智力"] = 1,
  ["局内体质"] = 1,
  ["局内护甲"] = 1,
  ["局内全属性"] = 1,
  ["局内主属性"] = 1
}
local get_mul = function(self, unit)
  if not unit then
    return 1
  end
  local num = 1
  if self.slot_type == "物品" or self.item and self.item:is_type("装备") then
    num = num + unit:get("装备属性加成") / 100
  elseif self.slot_type == "吞噬" then
    num = num + unit:get("吞噬属性加成") / 100
  elseif self.slot_type == "门派武器" then
    num = num + unit:get("门派武器属性加成") / 100
  elseif self.slot_type == "商城道具" then
    num = num + unit:get("商城道具属性加成") / 100
  end
  return num
end
mt.attribute_tip = false
mt._attribute_level = 0

--启用启用技能属性。它根据技能的属性列表和单位的属性加成计算属性值，并更新技能的相关说明
function mt:enable_attribute()
  if not self.owner then
    return
  end
  if self.owner:is_type("宠物") and not self.enable_for_pet then
    return
  end
  local unit = self.owner
  if self._using_attribute then
    self:disable_attribute()
  end
  if not self._attribute_list then
    return
  end
  self._using_attribute = {}
  local mul = get_mul(self, unit)
  for index, value in ipairs(self._attribute_list) do
    local mul = mul
    if not allow_mul_attr[value[1]] then
      mul = 1
    end
    local v = value[2] * mul
    if not self.no_attribute then
      unit:add(value[1], v, self:get_base_title())
    end
    table.insert(self._using_attribute, {
      value[1],
      v,
      value[2],
      value[2] * (mul - 1)
    })
  end
  if mul ~= 1 then
    local str = {}
    for _, data in ipairs(self._using_attribute) do
      if data[2] ~= 0 and not hide_attr[data[1]] then
        local fh = data[2] > 0 and "＋" or ""
        local per = data[1]:find("%%") and "%" or ""
        local name = string.gsub(data[1], "%%", "")
        table.insert(str, game.get_attr_add_fmt(data[1], data[3], data[4]))
      end
    end
    self.attribute_tip = table.concat(str, "\n")
  end
end

--禁用技能属性，撤销之前应用的属性加成
function mt:disable_attribute()
  if not self.owner then
    return
  end
  if not self._using_attribute then
    return
  end
  local unit = self.owner
  for index, value in ipairs(self._using_attribute) do
    if not self.no_attribute then
      unit:add(value[1], -value[2], self:get_base_title())
    end
  end
  self._using_attribute = false
end

--重新加载技能属性提示，根据实际属性值和乘法因子更新 attribute_tip
function mt:reload_attribute_tip()
  if not self._attribute_list then
    return
  end
  local unit = self.owner or game.player.self.hero
  local mul = get_mul(self, unit)
  local real_attr_list
  if unit then
    real_attr_list = {}
    for index, value in ipairs(self._attribute_list) do
      local mul = mul
      if not allow_mul_attr[value[1]] then
        mul = 1
      end
      local v = value[2] * mul
      table.insert(real_attr_list, {
        value[1],
        v,
        value[2],
        value[2] * (mul - 1)
      })
    end
  end
  if self._attribute_list[1] and self._attribute_list[1][3] then
    local alt_str = {}
    for _, data in ipairs(self._attribute_list) do
      if data[2] ~= 0 and not hide_attr[data[1]] then
        local fh = data[2] > 0 and "+" or ""
        local per = data[1]:find("%%") and "%" or ""
        local name = string.gsub(data[1], "%%", "")
        table.insert(alt_str, game.get_attr_add_fmt(data[1], data[2], data[3]))
      end
    end
    self.attribute_tip_alt = table.concat(alt_str, "|n") .. " "
  end
  local str = {}
  if mul == 1 then
    for _, data in ipairs(self._attribute_list) do
      if data[2] ~= 0 and not hide_attr[data[1]] then
        local fh = data[2] > 0 and "+" or ""
        local per = data[1]:find("%%") and "%" or ""
        local name = string.gsub(data[1], "%%", "")
        table.insert(str, game.get_attr_add_fmt(data[1], data[2]))
      end
    end
  else
    for _, data in ipairs(real_attr_list) do
      if data[2] ~= 0 and not hide_attr[data[1]] then
        local fh = data[2] > 0 and "＋" or ""
        local per = data[1]:find("%%") and "%" or ""
        local name = string.gsub(data[1], "%%", "")
        table.insert(str, game.get_attr_add_fmt(data[1], data[3], data[4]))
      end
    end
  end
  self.attribute_tip = table.concat(str, "\n")
  return self.attribute_tip
end
-- local xls_atl = XLS['属性列表By名字']
--根据技能的等级返回属性提示字符串
function mt:get_attr_tip_need_level(hero, level)
  level = level or self.level
  local data = rawget(self, "attribute") or self.data.attribute
  if not data then
    return ""
  end
 
  local str = {}
  for _, attr in ipairs(data) do
    local name = attr[1]
    local vals = attr[2]
    if type(vals) ~= "table" then
      table.insert(str, game.get_attr_add_fmt(name, vals))
    else
      local _, is_per = game.get_attr_val_fmt(name)
      name = name:gsub("%%$", "")
      local val_str = {}
      local fh
      for i = level, math.min(level + 2, #vals) do
        local val = vals[i]
        if val == 0 then
          table.insert(val_str, (level == i and "|cffffffff" or "|cff888888") .. "0|r")
        else
          fh = fh or 0 < val and "＋" or ""
          local _, v = game.get_attr_val_fmt(name, val)
          table.insert(val_str, (level == i and "|cffffffff" or "|cff888888") .. v:gsub("%%$", "") .. "|r")
        end
      end
      table.insert(str, game.get_attr_val_fmt(name) .. (fh or "") .. table.concat(val_str, "/") .. (is_per and "%" or ""))
    end
  end
  return table.concat(str, "\n")
end

--初始化技能的属性列表，生成或更新属性列表，并根据需要重新加载属性提示
function mt:init_attribute(force)
  if force then
    self._attribute_list = nil
  end
  if not self._attribute_list or self._attribute_level ~= self:get_level() then
    local rnd = def_rnd
    if self.data_seed then
      if not self.data_seed_cur then
        self:set("data_seed_cur", game.rnd.fix1:seed(self.data_seed))
      else
        self:set("data_seed_cur", game.rnd.fix1:seed(self.data_seed_cur))
      end
      rnd = game.rnd.fix1
    end
    local data = rawget(self, "attribute") or self.data.attribute
    if not data then
      return
    end
    local attr = {}
    local cur_data = self._level_data and self._level_data[0]
    cur_data = cur_data and cur_data.attribute
    if cur_data then
      local attrs = cur_data.has_attr
      local base_attr_value = cur_data.base_attr_value
      local indexs = cur_data.attr_list
      if indexs then
        for _, name in ipairs(indexs) do
          local v = attrs[name] or 0
          table.insert(attr, {
            name,
            v,
            v - (base_attr_value[name] or 0)
          })
        end
      end
    else
      for index, v in ipairs(data) do
        local name = v[1]
        local value
        if not game.is_attribute_name(string.gsub(name, "%%", "")) then


          log.warn("技能词缀中有未注册的属性", name)
        elseif type(v[2]) == "table" then
          value = v[2][self:get_level()] or 0
          if type(value) == "table" then
            value = rnd[value[1]](rnd, value[2], value[3], value[4])
            if self.data_seed then
              self:set("data_seed_cur", rnd.pref)
            end
          end
          table.insert(attr, {name, value})
        else
          value = v[2] or 0
          table.insert(attr, {name, value})
        end
      end
    end
    self._attribute_list = attr
    self._attribute_level = self:get_level()
  end
  self:reload_attribute_tip()
  if self._using_attribute then
    self:enable_attribute()
  end
end

game.instance:event_path("script\\game\\map\\skill\\attribute.lua:278")("物品-构造")(function(trg, item, exdata)
  local skill = item.skill
  skill:init_attribute()
end)
