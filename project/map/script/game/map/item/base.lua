local jass = require("jass.common")
local japi = require("jass.japi")
local runtime = require("jass.runtime")
local storm = require("jass.storm")

--获取技能类
local skill_class = game.skill_class
--id转换
local order2id = war3.order2id

local item_class, item_skill_class
--管理句柄的创建和分配，确保物品系统中唯一的物品ID
local handle_manager = util.handle_manager.create()
local init_item_map = {}
local all_items = table.auto_free_table("kv")
local owner_items = table.auto_free_table("kv")
local using_items = table.auto_free_table("kv")
local removed_items = table.auto_free_table("kv")
local item_map = {}
--物品全局唯一ID
local nextuuid = 10000
local uuidmap = {}
local normal_count = 0
local using_count = 0
register_japi("native DzGetUnitUnderMouse takes nothing returns unit\n")
--获取字体计数
function get_font_count(str)
  local count = 0
  local len = str:len()
  local a = 0
  for i = 1, len do
    local s = str:sub(i, i)
    if s:byte() < 128 then
      count = count + 1
    else
      a = a + 1
      if a == 3 then
        a = 0
        count = count + 1
      end
    end
  end
  return count
end

--获取最大行长度
function get_max_line(str)
  --去掉颜色代码
  str = str:gsub("|[cC]%w%w%w%w%w%w%w%w(.-)|[rR]", "%1"):gsub("|n", "\n"):gsub("\r", "\n")
  local count = 0
  local max_line
  str:gsub([[
([^
]-)
]], function(line)
    if line:len() > count then
      max_line = line
      count = line:len()
    end
  end)
  return max_line
end

local get_order = function(slot_id)
  if 0 < slot_id and slot_id < 7 then
    local str = string.format("物品使用第%i格物品", slot_id)
    return str
  end
  return nil
end
--将物品转换为字符串 物品名字  物品id 索引  uuid
local item_tostring = function(self)
  return "物品|" ..
  self:get_name() ..
  "|id:" .. tostring(self.id) .. "|_index:" .. tostring(self._index) .. "|uuid:" .. tostring(self.uuid)
end

--初始化物品句柄
local init_handle = function(id)
  if init_item_map[id] == nil then
    jass.RemoveItem(jass.CreateItem(war3.string2id(id), 0, 0))
    init_item_map[id] = true
  end
end

local global_itemid = handle_manager:allocate()
SetItemPosition = jass.SetItemPosition

--物品类定义相关
item_class = {
  type = "item",                                                       --类型
  model = "Objects\\InventoryItems\\TreasureChest\\treasurechest.mdl", --模型
  can_drop = true,                                                     --可丢弃
  count = 1,                                                           --堆叠计数
  max_stack = 1,                                                       --最大堆叠次数
  auto_use = false,                                                    --是否自动使用
  uuid = false,                                                        --全局UUID 用于区分多个相同类型物品
  art = false,                                                         --特定模型？
  title = false,                                                       --自定义名字
  tip = false,                                                         --提示信息
  is_visible = true,                                                   --游戏中是否可见
  sell_tag = nil,                                                      --物品类型
  full_pickup = false,                                                 --是否可拾取
  pawnable = true,                                                     --是否可出售
  --是否是物品类型
  is_type = function(self, name)
    return self.item_type[name]
  end,
  --异步创建物品
  async_new = function(name, exdata)
    exdata = exdata or {}
    local data = game.data.item[name]
    if data == nil then
      log.warn("物品数据是空的", name)
      data = {}
    end
    local types = {}
    if type(data.item_type) == "string" then
      types[data.item_type] = true
    elseif type(data.item_type) == "table" then
      if data.item_type[1] then
        for _, v in ipairs(data.item_type) do
          types[v] = true
        end
      else
        types = data.item_type
      end
    end
    local item = {
      is_async = true,
      name = name,
      item_type = types,
      owner = nil,
      slot_id = 0,
      data = data,
      __index = data,
      x = 0,
      y = 0,
      safe_var = util.SafeVar.create({ count = 1 }),
      exdata = exdata
    }
    setmetatable(data, { __index = item_class })
    setmetatable(item, { __index = data, __tostring = item_tostring })
    exdata.item = item
    if exdata.copy_skill then
      item.skill = exdata.copy_skill
      exdata.copy_skill = nil
      item.skill.item = item
    else
      item.skill = game.async_create_skill(name, table.clone(exdata))
    end
    game.instance:event_notify("异步-物品-构造", item, exdata)
    if exdata.count then
      item:set_count(exdata.count)
    end
    return item
  end,

  --创建物品
  new = function(name, exdata)
    exdata = exdata or {}
    local data = game.data.item[name]
    if data == nil then
      log.warn("物品数据是空的", name)
      data = {}
    end
    local types = {}
    if type(data.item_type) == "string" then
      types[data.item_type] = true
    elseif type(data.item_type) == "table" then
      if data.item_type[1] then
        for _, v in ipairs(data.item_type) do
          types[v] = true
        end
      else
        types = data.item_type
      end
    end
    local item = {
      name = name,
      item_type = types,
      owner = nil,
      slot_id = 0,
      data = data,
      __index = data,
      x = 0,
      y = 0,
      safe_var = util.SafeVar.create({ count = 1 }),
      exdata = exdata
    }
    setmetatable(data, { __index = item_class })
    setmetatable(item, { __index = data, __tostring = item_tostring })
    exdata.item = item
    if exdata.copy_skill then
      item.skill = exdata.copy_skill
      exdata.copy_skill = nil
      item.skill.item = item
    else
      item.skill = game.create_skill(name, table.clone(exdata))
    end
    item.uuid = nextuuid
    nextuuid = nextuuid + 1
    uuidmap[item.uuid] = item
    game.instance:event_notify("物品-构造", item, exdata)
    item:update()
    if exdata.count then
      item:set_count(exdata.count)
    end
    normal_count = normal_count + 1
    if not item.pawnable then
      item:set_pawnable(item.pawnable)
    end
    item.life_time = exdata.life_time
    if item.life_time then
      
      item._life_timer = game.wait_path("script\\game\\map\\item\\base.lua:293")(item.life_time * 1000, function()
        item:remove()
      end)
    end
    return item
  end,
  decouple_skill = function(self, u, type, slot_id)
    if self.owner then
      if u ~= self.owner then
        if u:get_owner() == self.owner:get_owner() then
          self:remove()
          self.skill.item = nil
          local skl = self.skill
          self.skill = nil
          skl.ability_id = nil
          u:carry_skill(skl, type, slot_id)
          return skl
        else
          log.error("解耦的物品持有者和指定单位不一致")
          return
        end
      end
      self.skill.item = nil
      local skl = self.skill
      self.skill = nil
      skl.ability_id = nil
      skl:change_slot(type, slot_id)
      self:remove()
      u:update_item_bar()
      return skl
    else
      self:remove()
      self.skill.item = nil
      local skl = self.skill
      self.skill = nil
      skl.ability_id = nil
      u:carry_skill(skl, type, slot_id)
      return skl
    end
  end,

  --生成物品并将其放置在目标单位或xy位置上
  spawn = function(self, unit_or_x, y)
    assert(not self.is_async, "异步逻辑物品无法生成!")
    local x = unit_or_x
    local target_unit
    if not unit_or_x then
      x = self.x
      y = self.y
    end
    local unit = unit_or_x
    if type(unit_or_x) == "table" then
      if unit_or_x.type == "unit" then
        x, y = unit_or_x:get_point():get()
        target_unit = unit_or_x
      elseif unit_or_x.type == "point" then
        x, y = unit_or_x:get()
      elseif unit_or_x.get_point then
        x, y = unit_or_x:get_point():get()
      end
    end
    local index = handle_manager:allocate()
    if 1000 < index then
      handle_manager:free(index)
      log.warn("物品ID分配完了")
      game.player.sendAllMsg(S("物品池已满"))
      return
    end
    local id = string.format("T%03X", index)
    local abil_id = string.format("R%03X", index)
    init_handle(id)
    self.id = id
    self.abil_id = abil_id
    self._index = index
    local skill = self.skill
    skill.ability_id = self.abil_id
    local handle = jass.CreateItem(war3.string2id(id), x, y)
    self.handle = handle
    self.x, self.y = jass.GetItemX(handle), jass.GetItemY(handle)
    item_map[self.handle] = self
    self.skill:set_target()
    self.skill:set_range()
    self.skill:set_area()
    self:update()
    using_count = using_count + 1
    -- if japi.DzGetUnitUnderMouse and handle then
    --   japi.SetUnitPressUIVisible(handle, false)
    -- end
    self:set_art(self:get_art())
    self:set_model()
    self:refresh_count()
    self:set_pawnable()
    if not self.is_visible then
      self:set_visible()
    end
    game.instance:event_notify("物品-生成", self, self.exdata)
    if target_unit then
      for i = 0, 5 do
        local occupied = jass.UnitItemInSlot(target_unit.handle, i)
        if not occupied or occupied == 0 or jass.GetItemTypeId(occupied) == 0 then
          jass.UnitAddItem(target_unit.handle, self.handle)
          break
        end
      end
    end
    return self
  end,
  --创建物品到目标xy点
  create = function(name, x, y, exdata)
    
    local item = item_class.new(name, exdata)
    item:spawn(x, y)
    return item
  end,
  --返回选定半径
  get_selected_radius = function()
    return 0
  end,
  --移除并销毁该物品
  despawn = function(self)
    if not self.handle then
      return
    end
    if self.showing_tooltip then
      self.showing_tooltip = nil
      class.ui_base.remove_tooltip()
    end
    item_map[self.handle] = nil
    using_count = using_count - 1
    jass.RemoveItem(self.handle)
    if self.owner then
      self:on_remove_state()
      self:update()
      self.owner:update_item_bar()
    end
    self.id = nil
    self.abil_id = nil
    if self._index ~= global_itemid then
      handle_manager:free(self._index)
    end
    self._index = nil
    local skill = self.skill
    skill.ability_id = nil
    self.handle = nil
    if self._life_timer then
      self._life_timer:remove()
      self._life_timer = nil
    end
  end,

  --用于检查是否被移除
  is_removed = function(self)
    return not self._index
  end,

  --检查是否移除 并且调用delete和free
  remove = function(self, other)
    if not self._index then
      log.error(string.format("物品重复移除[%s],uuid=%d", self.name, self.uuid))
      return
    else
      if type(other) == "string" then
        other = nil
      else
      end
    end
    if self.showing_tooltip then
      self.showing_tooltip = nil
      class.ui_base.remove_tooltip()
    end
    game.instance:event_notify("物品-移除", self)
    if self._life_timer then
      self._life_timer:remove()
      self._life_timer = nil
    end
    self:delete()
    self:free()
  end,

  --删除物品 并释放相关资源
  delete = function(self)
    if self.handle then
      item_map[self.handle] = nil
      using_count = using_count - 1
      jass.RemoveItem(self.handle)
      all_items[self.handle] = nil
      self.handle = nil
    end
    if self.owner and self.skill then
      self:on_remove_state()
      self:update()
      self.owner:update_item_bar()
    end
  end,

  --释放物品相关资源 并标记为移除
  free = function(self)
    if self._index == nil then
      return
    end
    if self._index ~= global_itemid then
      handle_manager:free(self._index)
    end
    self._index = nil
    uuidmap[self.uuid] = nil
    removed_items[self] = true
    normal_count = normal_count - 1
  end,

  --获取拥有者
  get_owner = function(self)
    return self.owner
  end,

  --获取名字
  get_name = function(self)
    return self.name
  end,

  --设置是否可出售
  set_pawnable = function(self, flag)
    if flag ~= nil then
      self.pawnable = not not flag
    end
    if self.handle then
      jass.SetItemPawnable(self.handle, self.pawnable)
    end
  end,

  --是自动使用
  is_auto_use = function(self)
    return self.auto_use or self:is_type("秘纹")
  end,

  --获取位置
  get_point = function(self)
    if self.owner then
      return self.owner:get_point()
    end
    if self.handle then
      self.x, self.y = jass.GetItemX(self.handle), jass.GetItemY(self.handle)
    end
    return game.point(self.x, self.y)
  end,

  --处理物品冷却CD
  active_cd = function(self, ...)
    if not self.skill then
      return
    end
    return self.skill:active_cd(...)
  end,

  --设置物品冷却CD
  set_cd = function(self, ...)
    if not self.skill then
      return
    end
    return self.skill:set_cd(...)
  end,

  --获取物品冷却CD
  get_cd = function(self)
    if not self.skill then
      return
    end
    return self.skill:get_cd()
  end,
  is_cding = function(self,cd)
    if not self.skill then
      return true
    end
    if self:get_cd()==0 then
      self:active_cd(cd)
      return false
    end
    return true
  end,
  --获取物品等级
  get_level = function(self)
    return self.skill and self.skill.level or self.level or 0
  end,

  --是英雄？（似乎是废弃的
  is_hero = function()
    return false
  end,
  --移动物品坐标
  set_point = function(self, point, b)
    if not self.handle then
      return
    end
    local x, y = point:get()
    if self.handle then
      jass.SetItemPosition(self.handle, x, y)
      self.x = jass.GetItemX(self.handle)
      self.y = jass.GetItemY(self.handle)
    else
      self.x = x
      self.y = y
    end
    if not b then
      game.instance:event_notify("物品-移动坐标", self)
    end
  end,

  --获取物品图标？
  get_art = function(self, bool)
    if not self.skill then
      return ""
    end
    return self.art or self.skill:get_art(nil, not not bool)
  end,
  --获取物品UI图标？
  get_ui_art = function(self, bool)
    if not self.skill then
      return ""
    end
    return self.ui_resource_art or self.skill:get_ui_art()
  end,

  --设置物品图标
  set_art = function(self, art)
    if art ~= nil then
      self.art = art
    end
    japi.EXSetItemDataString(war3.string2id(self.id), 1, self.art)
  end,

  --设置物品是否可见
  set_visible = function(self, is_show)
    if is_show ~= nil then
      self.is_visible = not not is_show
    end
    if self.owner == nil then
      if self.handle then
        jass.SetItemVisible(self.handle, self.is_visible)
      end
    else
      log.error("物品被持有的时候无法设置visible", self, self.owner)
    end
  end,
  add_tip = function(self, base)
    self.tip = (self.tip or "") .. base
  end,
  remove_all_atr = function(self)
    local skill = self.skill

    if skill then
      for key, value in pairs(skill.attribute or {}) do
        if #value == 2 then
          self:get_owner():add(value[1], -value[2])
        end
      end
      skill.attribute = {}
      skill:init_attribute(true)
    end
  end,
  get = function(self,v)
    local skill = self.skill

    if skill then
      for key, value in pairs(skill.attribute or {}) do
        if #value == 2 then
          if value[1]==v then
            return value[2]
          end
        end
      end
    end
  end,
  add = function(self, v, a)
    local skill = self.skill

    if skill then
      local attr = table.clone(skill.attribute or {})
      self:get_owner():add(v, a)
      skill.attribute = attr
      local b3
      for key, value in pairs(attr) do
        if #value == 2 then
          if value[1] == v then
            value[2] = value[2] + a
            b3 = true
          end
        end
      end
      if not b3 then
        attr[#attr + 1] = {
          v,
          a,
        }
      end

      skill:init_attribute(true)
    end
  end,
  --获取物品描述
  get_tip = function(self, base)
    if not self.skill then
      return ""
    end
    
    return (self.skill:get_attr_tip_need_level(u, 1) or '').."\n"..(self.describe or self.skill.describe or '')--..self.describe or self.skill.describe --  .. "\n" .. (self.tip or self.skill:get_tip(self.owner))
  end,

  --获取物品标题
  get_title = function(self, title)
    if not self.skill then
      return ""
    end
    
    return self.title or self.skill:get_title()
  end,

  --获取物品当前堆叠次数
  get_count = function(self)
    return self.safe_var.count
  end,

  --设置物品当前堆叠次数
  set_count = function(self, count)
    self.safe_var.count = math.min(self.max_stack, count or self.safe_var.count)
    game.instance:event_notify("物品-堆叠刷新", self, self.safe_var.count)
  end,

  --添加物品当前堆叠次数
  add_count = function(self, count, immediately)
    self.safe_var.count = math.min(self.max_stack, self.safe_var.count + (count or 1))
    game.instance:event_notify("物品-堆叠刷新", self, self.safe_var.count)
  end,

  refresh_count = function(self)
  end,

  --设置是否可丢弃
  set_droppable = function(self, bool)
    if bool ~= nil then
      self.can_drop = not not bool
    end
    if not self.handle then
      return
    end
    jass.SetItemDroppable(self.handle, self.can_drop)
  end,

  --设置物品模型
  set_model = function(self, model)
    if model ~= nil then
      self.model = model
    end
    if not self.handle then
      return
    end
    model = self.model
    if type(model) == "table" then
      model = model[self.skill.level or 1] or model[#model]
    end
    if self.auto_art_model then
      japi.SetUnitModel(self.handle, self.auto_art_model)
      japi.SetUnitTexture(self.handle, self:get_art(), 1)
    else
      japi.SetUnitModel(self.handle, model)
    end
  end,

  --丢弃物品至xy坐标
  discard = function(self, x, y)
    if not self._index then
      return
    end
    if not self.handle then
      self:spawn(x, y)
    end
    self.owner = nil
    local f = x
    local x = x or self.x
    local y = y or self.y
    if (x == nil or y == nil) and self.owner then
      x, y = self.owner:get_point():get()
    end
    self:set_point(game.point(x or 0, y or 0), not f)
    self:update()
  end,

  --是否使用次数归0
  is_zero_delete = function(self)
    return self.zero_delete
  end,

  --检查使用次数归0自动删除
  check_zero_delete = function(self)
    if self:is_zero_delete() and self:get_count() <= 0 then
      if self.owner then
        self.owner:event_notify("单位-丢弃物品",self.owner,self)
      end
      
      self:remove()
      
      return true
    end
    return false
  end,

  --获取物品栏位置 
  get_slot = function(self)
    if not self.owner then
      return 0
    end
    for i = 1, 6 do
      local handle = UnitItemInSlot(self.owner.handle, i - 1)
      if handle == self.handle then
        return i
      end
    end
  end,

  --设置物品栏位置
  set_slot = function(self, slot_id)
    if not self.handle then
      log.error("未生成的物品无法设置槽位!")
      return
    end
    if self.owner == nil then
      return
    end
    self.slot_id = slot_id
    jass.UnitDropItemSlot(self.owner.handle, self.handle, slot_id - 1)
  end,

  --更新物品数据
  update = function(self)
    if self._index == nil then
      return
    end
    if self.owner == nil then
      self.slot_id = 0
    elseif self.skill and self.skill.item == self then
      self.skill.ability_id = self.abil_id
    end
    self:set_art(self:get_art())
    if not self.skill then
      return
    end
    self.skill:fresh(true)
  end,

  --获取物品售价
  get_sell_price = function(self, player)
    if self.skill and self.skill.get_sell_price then
      local v1, v2 = self.skill:get_sell_price(player)
      if v1 then
        return v1, v2
      end
    end
    local price = self.data.sell_price or self.sell_price or self.price
    if type(price) == "table" then
      price = price[self.skill and self.skill.level or 1]
    end
    price = price or 0
    
    local price_type = self.data.sell_price_type or self.price_type or self.pay or "金币"
    if (self.max_stack or 0)>0 then
      price = price * math.max(1, self:get_count())
    end
    
    if player then
      local hero = player.hero
      if hero then
        local v =hero:get("售出金币率")
        price = math.floor(price*(v/100))
      else
        price = math.floor(price*(50/100))
      end
    end
    
    return price_type, price
  end,

  --添加物品属性相关状态
  on_add_state = function(self)
    assert(not self._activing, "重复添加属性")
    local u = self.owner
    if u then
      
      using_items[self] = true
      if not u.using_item then
        u.using_item = {}
      end
      u.using_item[self] = true
      game.instance:event_notify("物品-装备", self, u)
      -- 拾取期间保留原生句柄，不能删除并重复加入正在提交的背包。
      local skill = self.skill
      skill.ability_id = self.abil_id
      self:set_art(self:get_art())
      u:carry_skill(self.skill, "物品")
      skill:set_target()
      skill:set_range()
      skill:set_area()
      self._activing = true
      u:event_notify("单位-装备变动", u, self, true)
    else
      log.debug("物品没有owner就添加了属性")
    end
  end,


  --在物品栏中
  on_drop = function(self)
    -- 地面与背包共用同一独立物品 ID，直到销毁才回收。
    if self.handle then
      self.x, self.y = jass.GetItemX(self.handle), jass.GetItemY(self.handle)
    end
  end,

  --删除物品相关属性效果
  on_remove_state = function(self)
    if self.owner and self._activing then
      using_items[self] = nil
      self.owner.using_item[self] = nil
      game.instance:event_notify("物品-卸下", self, self.owner)
      if self.skill then
        self.skill:remove()
      end
      self._activing = nil
      local u = self.owner
      u:event_notify("单位-装备变动", u, self, false)
    end
  end
}


game.item = {

  --返回物品总数
  get_total_count = function()
    return using_count
  end,

  --通过句柄获取物品
  j_item = function(handle)
    return item_map[handle or -1]
  end,

  --异步创建物品
  async_new = function(...)
    return item_class.async_new(...)
  end,

  --创建物品
  create = function(...)
    return item_class.create(...)
  end,

  --创建物品到目标坐标 信息 技能效果
  new = function(name, x, y, item_info, skill_info)
    return item_class.new(name, x, y, item_info, skill_info)
  end,

  --创建物品类型到目标单位身上
  add_item = function(unit, ...)
    local item = item_class.create(...)
    if item then
      item:set_point(unit:get_point(), true)
      game.item.unit_add_item(unit, item)
    end
    return item
  end,
  random = function(d)
    local pos = d.equip_position
    local qa = d.equip_quality
    if not qa or not pos then
      return
    end
    return table.random(game.data.equip[pos][qa])
  end,

  --添加指定物品到目标身上 如果物品栏已满，会根据物品类型决定是否自动使用或丢弃
  unit_add_item = function(unit, item)
    local list = unit:find_item()
    if #list == 6 then
      if item:is_auto_use() or item:is_type("消耗品") then
        if item:is_type("消耗品") then
          local list = unit:find_item()
          for index, it in ipairs(list) do
            if it:get_name() == item:get_name() and it ~= item and it:get_count() < it.max_stack then
              owner_items[item] = unit
              item.owner = unit
              unit:event_notify("单位-拾取物品", unit, item)
              return true
            end
          end
          game.instance:event_notify("物品-移动坐标", item)
          return false
        else
          owner_items[item] = unit
          item.owner = unit
          unit:event_notify("单位-拾取物品", unit, item)
        end
        return true
      else
        return false
      end
    else
      if item:is_auto_use() then
        owner_items[item] = unit
        item.owner = unit
        unit:event_notify("单位-拾取物品", unit, item)
        return true
      end
      if not item.handle then
        item:spawn()
      end
      jass.UnitAddItem(unit.handle, item.handle)
      return true
    end
  end,

  --返回单位物品所在物品栏位置
  get_item_slot_id = function(unit, item)
    for i = 1, 6 do
      local handle = UnitItemInSlot(unit.handle, i - 1)
      if handle == item.handle then
        return i
      end
    end
    return false
  end,

  --通过ID或名字查找单位身上的指定物品
  find_item = function(unit, slot_id)
    local item
    if type(slot_id) == "number" then
      local handle = UnitItemInSlot(unit.handle, slot_id - 1)
      item = item_map[handle]
      if item then
        return item
      end
    elseif type(slot_id) == "string" then
      for i = 1, 6 do
        local handle = UnitItemInSlot(unit.handle, i - 1)
        item = item_map[handle]
        if item and item:get_name() == slot_id then
          return item, i
        end
      end
    else
      local list = {}
      for i = 1, 6 do
        local handle = UnitItemInSlot(unit.handle, i - 1)
        item = item_map[handle]
        if item then
          table.insert(list, item)
        end
      end
      return list
    end
  end,

  --更新单位物品栏的信息
  update_item_bar = function(unit)
    if unit._order_skills == nil then
      unit._order_skills = {}
    end
    local list = {}
    unit.item_map = unit.item_map or {}
    for i = 1, 6 do
      local handle = UnitItemInSlot(unit.handle, i - 1)
      local object = item_map[handle]
      local order = get_order(i)
      if object ~= nil and order then
        unit._order_skills[order] = object.skill
        unit.item_map[i] = object
        object.slot_id = i
        table.insert(list, object)
      else
        unit._order_skills[order] = nil
        unit.item_map[i] = nil
      end
    end
    unit:event_notify("单位-刷新物品栏", unit, list)
  end,
  __index = function(self, name)
    local tbl = game.skill[name]
    self[name] = tbl
    return tbl
  end,
  __call = function(self, tbl)
    if #tbl == 0 then
      return
    end
    local key = tbl[1]
    local object = self[key]
    for i = 1, #tbl do
      self[tbl[i]] = object
    end
    return object
  end,

  --通过UUID获取物品
  from_uuid = function(uuid)
    return uuidmap[uuid]
  end,
  class = item_class,
  all_items = item_map
}
setmetatable(game.item, game.item)


game.instance:event_path("script\\game\\map\\item\\base.lua:1191")("单位-拾取物品")(function(_, unit, item)
  
  if item._remove_timer then
    item._remove_timer:remove()
    item._remove_timer = nil
    item._timeremaining = 9999
  end
  if item.disallow_pickup or unit:event_dispatch("单位-即将获得物品", unit, item) then
    unit:wait_path("script\\game\\map\\item\\base.lua:1203")(0, function()
      item.update_flag = true
      item:discard()
      item.update_flag = false
    end)
    return
  end
  if item.showing_tooltip then
    item.showing_tooltip = nil
    class.ui_base.remove_tooltip()
  end
  
  local list = unit:find_item()
  table.removeValue(list, item)
  if item.max_stack>0 and not item:is_auto_use() then
    local flag
    for index, it in ipairs(list) do
      if it:get_name() == item:get_name() and it:get_count() < it.max_stack then
        flag = true
        local count = it:get_count() + item:get_count()
        if count <= it.max_stack then
          it:set_count(count)
          item.owner = nil
          owner_items[item] = nil
          item:remove()
          unit:update_item_bar()
          unit:event_notify("单位-获得物品", unit, item)
          return
        else
          count = count - it.max_stack
          it:set_count(it.max_stack)
          item:set_count(count)
          if #list == 6 then
            item.owner = nil
            print("满格不拾取", item)
            return
          end
        end
      end
    end
    if #list == 6 and not flag then
      item.owner = nil
      print("假拾取", item)
      return
    end
  end
  
  item:update()
  unit:update_item_bar()
  unit:event_notify("单位-获得物品", unit, item)
  
  
  if item:is_auto_use() then
    item.owner = unit
    
    owner_items[item] = unit
    if item.skill then
      item.skill.owner = unit
    end
    
    unit:event_notify("物品-施法完成", unit, item)
  else
    item:on_add_state()
  end
end)


game.instance:event_path("script\\game\\map\\item\\base.lua:1275")("单位-丢弃物品")(function(_, unit, item)
  if item.showing_tooltip then
    item.showing_tooltip = nil
    class.ui_base.remove_tooltip()
  end
  if item.owner and item.owner ~= unit then
    log.error("单位丢弃物品但是owner不正确", item.owner, item, unit)
  end
  item.owner = unit
  owner_items[item] = unit
  if not item:is_type("秘纹") then
    item:on_remove_state()
  end
  item.owner = nil
  owner_items[item] = nil
  game.wait_path("script\\game\\map\\item\\base.lua:1292")(10, function()
    local x, y = jass.GetItemX(item.handle), jass.GetItemY(item.handle)
    item.x = x
    item.y = y
    item:update()
    unit:update_item_bar()
  end)
end)
if false then
  game.instance:event_path("script\\game\\map\\item\\base.lua:1346")("物品-移动坐标")(function(trg, item)
    if not item:is_type("消耗品") or not (item.max_stack > 1) then
      return
    end
    local p = item:get_point()
    local g = game.selector():in_range(p, 128):of_item():add_filter(function(it)
      return it ~= item and item:get_name() == it:get_name() and it.max_stack > it:get_count() and
      it.from_player == item.from_player
    end):sort_nearest_rune(p):get()
    local cur = item:get_count()
    for index, it in ipairs(g) do
      local count = it:get_count() + cur
      if count > item.max_stack then
        cur = cur - (count - item.max_stack)
        it:set_count(item.max_stack)
        item:set_count(cur)
      else
        cur = 0
        item:set_count(count)
        it:remove()
      end
      if cur <= 0 then
        break
      end
    end
  end)
end


game.instance:event_path("script\\game\\map\\item\\base.lua:1376")("单位-发布指令")(function(trg, unit, order, target,
                                                                                       player_order, order_id)
  if unit._item_order_timer then
    unit._item_order_timer:remove()
    unit._item_order_timer = nil
  end
  local item = target
  if not item or item.type ~= "item" or not item_map[item.handle] then
    return
  end
  if item._remove_timer then
    item._remove_timer:remove()
    item._remove_timer = nil
    item._timeremaining = 9999
  end
  local full_pickup = item.full_pickup
  local list = unit:find_item()
  if not full_pickup and item:is_type("消耗品") and item.max_stack > 1 and #list == 6 then
    for index, it in ipairs(list) do
      if it:get_name() == item:get_name() and it ~= item and it:get_count() < it.max_stack then
        full_pickup = true
        break
      end
    end
  end
  if order == "smart" and target and item_map[item.handle] and full_pickup and #list == 6 then
    unit:issue_order("move", item:get_point())
    unit._item_order_timer = unit:loop_path("script\\game\\map\\item\\base.lua:1409")(300, function()
      if item.owner or item.removed then
        if unit._item_order_timer then
          unit._item_order_timer:remove()
          unit._item_order_timer = nil
        end
        return
      end
      if unit:get_point() * item:get_point() <= (unit.pickup_range or 250) then
        item.owner = unit
        unit:event_notify("单位-拾取物品", unit, item)
        if unit._item_order_timer then
          unit._item_order_timer:remove()
          unit._item_order_timer = nil
        end
      end
    end)
    unit._item_order_timer:on_timer()
  end
  local id = order_id - 852001
  if 0 < id and id < 7 then
    game.wait_path("script\\game\\map\\item\\base.lua:1436")(10, function()
      local list = {}
      unit.item_map = unit.item_map or {}
      for slot_id, item in pairs(unit.item_map) do
        list[item] = slot_id
      end
      unit:update_item_bar()
      for slot_id = 1, 6 do
        local item = unit.item_map[slot_id]
        if item then
          if slot_id ~= list[item] then
            unit:event_notify("单位-移动物品", unit, item)
          elseif slot_id == id then
            unit:event_notify("单位-原地移动物品", unit, item)
          end
        end
      end
    end)
  end
end)

--储存所有物品
item_class.all_items = item_map
--储存被移除的物品
item_class.removed_items = removed_items
--储存单位所有者
item_class.owner_items = owner_items
--储存正在使用的物品
item_class.using_items = using_items
return item_class
