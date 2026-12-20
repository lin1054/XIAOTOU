local lni = require("game.util.lni-loader")
local storm = require("jass.storm")
local message = require("jass.message")
local function getTierIdentifier(quality, rank)
  -- 假设每个品质的阶级最高为2
  local maxRank = 2
  -- 计算标识符的编号，品质1开始，阶级1为起始点
  local identifierNumber = (quality - 1) * maxRank + rank
  -- 返回拼接的标识符，例如 "t3"
  return identifierNumber
end
log.info("1223")

game.data = {}
data = game.data
lni:set_marco("TableSearcher", "$MapPath$script\\table\\")

local load = storm.load
if Lni_path == "" then
  load = message.origin_load
end
for _, path in ipairs(string.split(package.path, ";")) do
  local buf = load(Lni_path .. path:gsub("%?%.lua", "table\\.iniconfig"))
  if buf then
    lni:set_marco("MapPath", path:gsub("%?%.lua", ""))
    break
  end
end

function game.lni_loader(name)
  game.data[name] = lni:packager(name, load)
end

local fix_path = function(path)
  return path:gsub("\r", "\\r"):gsub("\n", "\\n")
end
local name_tbl = {
  SpellData = "skill",
  UnitData = "unit",
  ItemData = "item",
  ModelData = "model",
  EffectData = "effect",
  BuffData = "buff",
  StringData = "str",
  Config = "cfg"
}
for file_name, tbl_name in pairs(name_tbl) do
  local tbl = lni:packager(file_name, load)
  game.data[tbl_name] = tbl
end

S = setmetatable(game.data.str[game.data.str.setting.language], {
  __index = function(self, key)
    log.warn("字符串缺失", key)
    return key
  end,
  __call = function(self, key, arg, ...)
    local s = self[key or ""]
    if arg then
      return s:format(arg, ...)
    end
    return s
  end
})

game.data.rect = {}
game.data.region = {}
game.data.point = {}

do
  local tween = require("util.tween")
  local format_interpolation = function(data, mode, max_level)
    local new_data = {
      type = data.type,
      sklinfo = data.sklinfo
    }
    if max_level and #data == 2 and type(data[1]) == "number" and type(data[2]) == "number" then
      data[1] = {
        1,
        data[1]
      }
      data[2] = {
        max_level,
        data[2]
      }
    end
    assert(type(data[1]) == "table" and #data[1] == 2, "锚点坐标数据类型错误,第1组,要求类型{n,val}")
    for i = 1, #data - 1 do
      local from, to = data[i], data[i + 1]
      assert(type(to) == "table" and #to == 2, "锚点坐标数据类型错误,第" .. i + 1 .. "组,要求类型{n,val}")
      local v = {
        val = from[2]
      }
      local dlt = to[1] - from[1]
      assert(math.tointeger(to[1]) and math.tointeger(from[1]) and 0 < dlt,
        "锚点坐标非整数或后一个比前一个小,第:" .. i .. "~" .. i + 1 .. "组")
      local vTween = tween.new(dlt, v, {
        val = to[2]
      }, mode)
      repeat
        new_data[from[1] + vTween.clock] = v.val
      until vTween:update(1)
      new_data[from[1] + vTween.clock] = v.val
    end
    return new_data
  end
  local get_v = function(data, mode, max_level, x)
    local new_data
    if max_level and #data == 2 and type(data[1]) == "number" and type(data[2]) == "number" then
      data[1] = {
        1,
        data[1]
      }
      data[2] = {
        max_level,
        data[2]
      }
    end
    assert(type(data[1]) == "table" and #data[1] == 2, "锚点坐标数据类型错误,第1组,要求类型{n,val}")
    local last = #data - 1
    for i = 1, last do
      local from, to = data[i], data[i + 1]
      assert(type(to) == "table" and #to == 2, "锚点坐标数据类型错误,第" .. i + 1 .. "组,要求类型{n,val}")
      if x < from[1] and i == 1 then
        new_data = from[2]
        break
      elseif i == last and x > to[1] then
        new_data = to[2]
        break
      end
      local dlt = to[1] - from[1]
      assert(0 < dlt, "锚点坐标非整数或后一个比前一个小,第:" .. i .. "~" .. i + 1 .. "组")
      if x >= from[1] and x <= to[1] then
        local v = {
          val = from[2]
        }
        local vTween = tween.new(dlt, v, {
          val = to[2]
        }, mode)
        vTween:update(x - from[1])
        new_data = v.val
        break
      end
    end
    return new_data
  end

  local function format_field(data, key, value, error_pre_msg, is_root, max_level)
    if type(value.interpolation) == "string" then
      local mode = tween.easing[value.interpolation] or tween.easing[value.interpolation:lower()]
      if not mode then
        log.warn(error_pre_msg .. "该插值模式未注册:" .. value.interpolation)
        data[key] = {}
      elseif #value < 2 then
        log.warn(error_pre_msg .. "插值给定的锚点数量小于2")
        data[key] = {}
      else
        local flag, new_data = pcall(format_interpolation, value, mode, max_level)
        if not flag then
          log.warn(error_pre_msg .. new_data:gsub("^.-lni%.lua:%d-: ", ""))
          data[key] = {}
        else
          if type(value.rule) == "string" and math[value.rule] then
            for index, v in ipairs(new_data) do
              new_data[index] = math[value.rule](v)
            end
          end
          data[key] = new_data
        end
      end
    else
      for sub_key, sub_value in pairs(value) do
        if type(sub_value) == "table" then
          format_field(value, sub_key, sub_value, error_pre_msg .. sub_key .. "-", false, max_level)
        end
      end
    end
  end

  local meta = {
    __newindex = function(self, k, v)
      if type(v) == "table" then
        rawset(self, k, v)
        format_field(self, k, v, "插值计算错误-Lua初始化-" .. k .. "-", true, v.max_level)
      end
    end
  }
  local error_pre_msg = "插值计算错误-"
  for _, type_name in ipairs({
    "skill",
    "unit",
    "item",
    "model",
    "effect",
    "buff",
    "str",
    "cfg"
  }) do
    local error_pre_msg = error_pre_msg .. type_name
    for obj_name, data in pairs(game.data[type_name]) do
      local error_pre_msg = error_pre_msg .. "[" .. obj_name .. "]-"
      for key, value in pairs(data) do
        if type(value) == "table" then
          format_field(data, key, value, error_pre_msg .. key .. "-", true, data.max_level)
        end
      end
    end

    setmetatable(game.data[type_name], meta)
  end

  function V(args, max_level)
    if not args.interpolation and not args.mode then
      return args
    end
    local error_pre_msg = "静态插值计算错误-"
    local mode = tween.easing[args.interpolation or args.mode] or tween.easing
    [(args.interpolation or args.mode):lower()]
    if not mode then
      log.warn(error_pre_msg .. "该插值模式未注册:" .. (args.interpolation or args.mode))
      return {}
    elseif #args < 2 then
      log.warn(error_pre_msg .. "插值给定的锚点数量小于2")
      return {}
    else
      max_level = max_level or args.max_level or args.range
      local flag, new_data = pcall(format_interpolation, args, mode, max_level)
      if not flag then
        log.warn(error_pre_msg .. new_data:gsub("^.-lni%.lua:%d-: ", ""))
        return {}
      else
        if type(args.rule) == "string" and math[args.rule] then
          for index, v in ipairs(new_data) do
            new_data[index] = math[args.rule](v)
          end
        end
        return new_data
      end
    end
  end

  function V2(args, max_level)
    if not args.interpolation and not args.mode then
      log.warn("动态插值计算错误-未设置插值模式")
      return {}
    end
    local error_pre_msg = "动态插值计算错误-"
    local mode = tween.easing[args.interpolation or args.mode] or tween.easing
    [(args.interpolation or args.mode):lower()]
    if not mode then
      log.warn(error_pre_msg .. "该插值模式未注册:" .. (args.interpolation or args.mode))
      return {}
    elseif #args < 2 then
      log.warn(error_pre_msg .. "插值给定的锚点数量小于2")
      return {}
    else
      max_level = max_level or args.max_level or args.range
      local ret = setmetatable({}, {
        __index = function(self, k)
          if type(k) == "number" then
            local flag, new_data = pcall(get_v, args, mode, max_level, k)
            if not flag then
              log.warn(error_pre_msg .. new_data:gsub("^.-lni%.lua:%d-: ", ""))
              return 0
            else
              if type(args.rule) == "string" and math[args.rule] then
                new_data = math[args.rule](new_data)
              end
              rawset(self, k, new_data)
              return new_data
            end
          else
            return nil
          end
        end
      })
      return ret
    end
  end
end
print(os.clock(), "Lni数据载入完成")
-- for _, data in ipairs(XLS["武器"]) do
--   data.art = fix_path(data.art)
--   data.missile_model = fix_path(data.missile_model)
-- end
for _, data in ipairs(XLS["技能"]) do
  data.art = fix_path(data.art)
end
for _, data in ipairs(XLS["模型"]) do
  data.art = fix_path(data.art)
  data.path = fix_path(data.path)
end
-- for index, data in ipairs(XLS["特效"]) do
--   data.model = fix_path(data.model)
--   if #data.scale == 1 then
--     data.scale = {
--       data.scale[1],
--       data.scale[1],
--       data.scale[1]
--     }
--   elseif #data.scale == 3 then
--   else
--     data.scale = nil
--   end
--   if data.radius == 0 then
--     data.radius = nil
--   end
--   if #data.rotate ~= 3 then
--     data.rotate = nil
--   end
--   if data.offest_facing == 0 then
--     data.offest_facing = nil
--   end
--   if data.pariticle_size == 0 then
--     data.pariticle_size = nil
--   end
--   if #data.offest ~= 3 then
--     data.offest = nil
--   end
--   if data.speed == 0 then
--     data.speed = nil
--   end
--   if data.time == 0 then
--     data.time = nil
--   end
--   if data.socket == "" then
--     data.socket = nil
--   end
--   if game.data.effect[data.name] then
--     for key, value in pairs(data) do
--       game.data.effect[data.name][key] = value
--     end
--   else
--     game.data.effect[data.name] = data
--   end
-- end
for index, data in ipairs(XLS["单位模板"]) do
  local mod = data['模型']
  local skldata = game.data.unit[data.name]
  local mdx = XLS['模型Byname'][mod]
  if mdx and mdx~="" then
    mdx = mdx.path
    local tga = string.gsub(mdx,".mdl","_port.tga")
    local blp = string.gsub(mdx,".mdl","_port.blp")
    if storm.load(tga) then
      data.char_img = tga
    end
    if storm.load(blp) then
      data.head_img = blp
    end
  end
  
end
local tar_list = {"物理","法术"}
game.skill_tar_list =tar_list
for index, data in ipairs(XLS["技能"]) do
  if 0 < #data.item_type then
    if #data.item_model == 0 then
      data.item_model = nil
    elseif #data.item_model == 1 then
      data.item_model = data.item_model[1]
    end
    if #data.item_filter == 0 then
      data.item_filter = nil
    end
    if data.auto_art_model and #data.auto_art_model == 0 then
      data.auto_art_model = nil
    end

    data.item_stack = math.max(1, data.item_stack)
    data.item_stack = math.max(data.item_stack,data['杀敌进阶需求'])
    game.data.item[data.name] = {
      name = data.name,
      title = data.title,
      model = data.item_model,
      auto_art_model = data.auto_art_model,
      filter_type = data.item_filter,
      item_type = data.item_type,
      max_stack = data.item_stack,
      equip_quality = data['装备品质'],
      equip_position = data['装备部位'],
      xls_id = index,
      price = data.price,
      pay = data.pay,
      ['杀敌进阶类型'] = data['杀敌进阶类型'],
      ['杀敌进阶需求'] = data['杀敌进阶需求'],
      ['杀敌进阶物品'] = data['杀敌进阶物品'],
      
    }
    if data.item_id ~= 0 then
      game.data.item[data.name].xls_id = data.item_Id
    end
    if game.data.item[data.name].item_type then
      if game.data.item[data.name].item_type[1] then
        game.data.item[data.name].bag_type = game.data.item[data.name].item_type[1]
      end
    end
    for i = 1, 6, 1 do
      if data['合成素材' .. i] and data['合成素材' .. i] ~= "" then
        game.data.item[data.name]['合成素材' .. i] = data['合成素材' .. i]
        game.data.item[data.name]['素材数量' .. i] = data['素材数量' .. i]
      end
    end
    data.item_model = nil
    data.item_filter = nil
    data.item_type = nil
    data.item_stack = nil
  end
  local skldata = game.data.skill[data.name]


  if not skldata then
    skldata = {}
    game.data.skill[data.name] = skldata
  end
  skldata.pay = data.pay or ""
  skldata.price = data.price or 0
  skldata.allow_auto_cast = data.allow_auto_cast
  skldata.equip_point = data['装备分'] or 0
  skldata.every_day_reward_time = data['奖励时间限制']
  
  skldata.equip_quality = data['装备品质'] or 1
  skldata.equip_position = data['装备部位']
  skldata['所属套装'] = data['所属套装']
  skldata['合成结果'] = data['合成结果']
  skldata.skill_quality = data['技能品质']
  skldata.point = data['触发几率']
  skldata.equip_level = data['装备等级'] or 0
  skldata.name = data.name or ""
  skldata.cost = data.cost or 0
  skldata.skill_damage_atr = data['伤害属性']
  skldata.skill_damage_rate = data['伤害倍数']
  skldata['目标类型'] = data['目标类型']
  for key, value in ipairs(tar_list) do
    if table.indexOf(data.tag,value)~=-1 then
      skldata.damage_type = value
    end
  end
  skldata.skill_scroll = data.skill_scroll or false
  if data.title ~= "" and not data.title:find("^@") then
    skldata.title = data.title
  end
  if data.tip ~= "" and not data.tip:find("^@") then
    skldata.tip = data.tip
  end
  if data.art ~= "" then
    skldata.art = data.art
  end
  if data.describe ~= "" then
    skldata.describe = data.describe
  end
  if data.target_type ~= nil then
    if #data.target_type == 1 then
      skldata.target_type = data.target_type[1]
    elseif 1 < #data.target_type then
      skldata.target_type = data.target_type
    end
  end


  if #data.spell_range == 1 then
    skldata.range = data.spell_range[1]
  elseif 1 < #data.spell_range then
    skldata.range = data.spell_range
  end
  if #data.area == 1 and data.area[1] ~= 0 then
    skldata.area = data.area[1]
  elseif 1 < #data.area then
    skldata.area = data.area
  end
  if #data.quality == 0 then
    skldata.quality = 1
  else
    skldata.quality = data.quality
    if #data.quality == 2 then
      skldata.TCap = getTierIdentifier(data.quality[1], data.quality[2])
    end
  end
  if #data.tag == 0 then
    skldata.tag = nil
  else
    skldata.tag = {}
    for index, value in ipairs(data.tag) do
      skldata.tag[value] = true
      if value == "被动" then
        skldata.passive = true
      end
    end
  end
  if #data.target_data == 0 then
    skldata.target_data = nil
  else
    skldata.target_data = {}
    for index, value in ipairs(data.target_data) do
      skldata.target_data[value] = true
    end
  end

  if data.key ~= "" then
    skldata.key = data.key
  end
  if #data.cool == 1 then
    local v = math.max(0, data.cool[1])
    if skldata.cool then
      if skldata.cool ~= v then
        log.warn("技能冷却时间在ini和excel同时配置(且数值不同),已使用ini配置:" ..
        data.name .. "->(ini)cool=" .. skldata.cool .. "(excel)cool=" .. v)
      else
        skldata.cool = v
      end
    else
      skldata.cool = v
    end
  elseif 1 < #data.cool then
    for index, value in ipairs(data.cool) do
      data.cool[index] = math.max(0, value)
    end
    skldata.cool = data.cool
  end
  if data.ignore_cool_save == -1 then
    skldata.ignore_cool_save = true
  elseif data.ignore_cool_save == 1 then
    skldata.ignore_cool_save = false
  end
  if data.effect_target_on_cast_shot ~= "" then
    skldata.effect_target_on_cast_shot = data.effect_target_on_cast_shot
  end
  if data.effect_target_on_cast_channel ~= "" then
    skldata.effect_target_on_cast_channel = data.effect_target_on_cast_channel
  end
  if data.effect_target_on_cast_start ~= "" then
    skldata.effect_target_on_cast_start = data.effect_target_on_cast_start
  end
  if data.effect_on_cast_shot ~= "" then
    skldata.effect_on_cast_shot = data.effect_on_cast_shot
  end
  if data.effect_on_cast_channel ~= "" then
    skldata.effect_on_cast_channel = data.effect_on_cast_channel
  end
  if data.effect_on_cast_start ~= "" then
    skldata.effect_on_cast_start = data.effect_on_cast_start
  end
  if data.effect_on_damage ~= "" then
    skldata.effect_on_damage = data.effect_on_damage
  end
  if data.cast_channel_time ~= 0 then
    skldata.cast_channel_time = math.max(0, data.cast_channel_time)
  end
  skldata.warning_effect = data.warning_effect
  if data.cast_shot_time ~= 0 then
    skldata.cast_shot_time = data.cast_shot_time or 0
  end
  if data.cast_shot_time ~= 0 then
    skldata.break_move = data.break_move or 0
  end
  if data.cast_finish_time ~= 0 then
    skldata.cast_finish_time = math.max(0, data.cast_finish_time)
  end
  if data.overlord_cast_channel == -1 then
    skldata.overlord_cast_channel = false
  elseif data.overlord_cast_channel == 1 then
    skldata.overlord_cast_channel = true
  end
  if data.cast_animation ~= "" then
    skldata.cast_animation = data.cast_animation
  end
  if data.cast_animation_speed ~= 0 then
    skldata.cast_animation_speed = data.cast_animation_speed
  end
  if data.max_level ~= 0 then
    skldata.max_level = math.max(1, data.max_level)
  end
  if data.warn_tip and 0 < #data.warn_tip then
    skldata.warn_tip = data.warn_tip
  end
  if data.enable_for_pet then
    skldata.enable_for_pet = true
  end
  if data.hide_attribute_tip then
    skldata.hide_attribute_tip = true
  end
  for i = 1, data["基础属性数量"] or 0 do
    local attr_name = data["基础属性名" .. i]
    local value = data["基础属性值" .. i]
    if attr_name ~= "" and 0 < #value then
      for i = 1, #value do
        value[i] = tonumber(value[i])
        if not value[i] then
          log.warn("XLS属性数值格式化错误:" .. data.name .. "=>属性值" .. i)
        end
      end
      if #value == 1 then
        value = value[1]
      end
      if not skldata.base_attribute then
        skldata.base_attribute = {}
      end
      local flag
      for _, ad in ipairs(skldata.base_attribute) do
        if ad[1] == attr_name then
          ad[2] = value
          flag = true
          break
        end
      end
      if not flag then
        table.insert(skldata.base_attribute, { attr_name, value })
      end
    end
  end
  for i = 1, data["固定属性数量"] or 0 do
    local attr_name = data["固定属性名" .. i]
    local value = data["固定属性值" .. i]
    if attr_name ~= "" and 0 < #value then
      for i = 1, #value do
        value[i] = tonumber(value[i])
        if not value[i] then
          log.warn("XLS属性数值格式化错误:" .. data.name .. "=>属性值" .. i)
        end
      end
      if #value == 1 then
        value = value[1]
      end
      if not skldata.fixed_attribute then
        skldata.fixed_attribute = {}
      end
      local flag
      for _, ad in ipairs(skldata.fixed_attribute) do
        if ad[1] == attr_name then
          ad[2] = value
          flag = true
          break
        end
      end
      if not flag then
        table.insert(skldata.fixed_attribute, { attr_name, value })
      end
    end
  end
  for i = 1, 15 do
    local attr_name = data["属性名" .. i]
    local value = data["属性值" .. i]
    if attr_name ~= "" and 0 < #value then
      for i = 1, #value do
        value[i] = tonumber(value[i])
        if not value[i] then
          log.warn("XLS属性数值格式化错误:" .. data.name .. "=>属性值" .. i)
        end
      end
      if #value == 1 then
        value = value[1]
      end
      if not skldata.attribute then
        skldata.attribute = {}
      end
      local flag
      for _, ad in ipairs(skldata.attribute) do
        if ad[1] == attr_name then
          ad[2] = value
          flag = true
          break
        end
      end
      if not flag then
        table.insert(skldata.attribute, { attr_name, value })
      end
    end
  end
  for i = 1, 5 do
    local field_name = data["字段名" .. i]
    local value = data["字段值" .. i]
    if field_name ~= "" and 0 < #value then
      for i = 1, #value do
        value[i] = tonumber(value[i]) or value[i]
      end
      if #value == 1 then
        value = value[1]
      end
      if skldata[field_name] == nil then
        log.warn("XLS技能设置的字段名不存在:" .. data.name .. "->字段名" .. i .. "(" .. field_name .. ")")
      end
      if type(skldata[field_name]) == "table" then
        if #skldata[field_name] == 1 and type(value) ~= "table" then
          skldata[field_name][1] = value
        elseif type(value) == "table" then
          for k, v in ipairs(value) do
            skldata[field_name][k] = v
          end
        else
          log.warn("ini中的数组被XLS覆盖为单值,可能会导致ini部分数据丢失:" .. data.name .. "->字段名" .. i .. "(" .. field_name .. ")")
          skldata[field_name] = value
        end
      else
        skldata[field_name] = value
      end
    end
  end
end
collectgarbage("collect")
 print(os.clock(), "XLS patch加载完成", collectgarbage("count"))

local function collect_table_str(table, map)
  map = map or {}
  if type(table) ~= "table" then
    return
  end
  for key, value in pairs(table) do
    if type(value) == "string" then
      if map[value] then
        table[key] = map[value]
      else
        map[value] = value
      end
    elseif type(value) == "table" then
      collect_table_str(value, map)
    end
  end
  return map
end
local map = {}
collect_table_str(XLS, map)
for file_name, tbl_name in pairs(name_tbl) do
  collect_table_str(game.data[tbl_name], map)
end
map = nil
collectgarbage("collect")
print(os.clock(), "XLS|Lni 字符串内存优化完成", collectgarbage("count"))
