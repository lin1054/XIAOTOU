local globals = require("jass.globals")
local unit_class = game.unit.__index
local id_count = 0
game["NPC列表"] = {}
game['NPCID列表'] = {}
store_class = {
  j_unit = function(handle)
    if handle == nil then
      return
    end
    local unit = game.unit.j_unit(handle)
    if unit == nil then
      return
    end
    return store_class.conver(unit)
  end,
  conver = function(unit, no_god)
    if unit.id_count then
      return unit
    end
    -- unit:add_ability("Asid")
    -- unit:add_ability("Apit")
    -- if unit:is_type("商店") then
    --   unit:add_ability("Aneu")
    -- else
    --   unit:add_ability("Ane2")
    -- end
    if not no_god then
      unit:add_restriction("物免")
      unit:add_restriction("魔免")
      unit:add_restriction("无敌")
    end
    unit:add_type("NPC")
    id_count = id_count + 1
    unit.id_count = id_count
    local meta = getmetatable(unit)
    local __index = meta.__index
    
    function meta:__index(key)
      return __index[key] or store_class[key]
    end
    
    local data = unit.XLS_data
    if data == nil then
      log.warn("商店没有基础数据(XLS_data)", unit:get_name())
      return
    end
    local sell = unit.sell or data["显示技能"] or {}
    if 0 < #sell then
      for index, name in ipairs(sell) do
        if name == "" then
          name = false
        end
        local skill = unit:add_sell(name or "占位商品",slot_id[index])
        
        if skill then
          skill.tooltip_class = "store"
          skill:fresh()
        end
      end
    end
    unit:event_notify("NPC-初始化", unit)
    return unit
  end,
  set_owner_player = function(store, player)
    store.owner_player = player
    if not player:get_data("NPC列表") then
      player:set_data("NPC列表", {})
    end
    if player:get_data("NPC列表")[store:get_name()] then
      log.warn("玩家创建了重复的NPC", store:get_name(), player, store, player:get_data("NPC列表")[store:get_name()])
    end
    player:get_data("NPC列表")[store:get_name()] = store
    store:event_notify("NPC-设置专属玩家", store, player)
    store:event_path("script\\game\\map\\store.lua:93")("单位-获得技能")(function(trg, _, skl)
      if skl.slot_type == "英雄" then
        skl:set("owner_player", player)
      end
    end)
    for sell in store:each_skill("英雄") do
      sell:set("owner_player", player)
    end
  end,
  create = function(player, name, x, y, face, no_god)
    local unit = player:create_unit_fromxls({
      name = name,
      pos = game.point(x, y),
      facing = face,
      no_skill = true
    })
    if not unit then
      log.warn("单位创建失败:" .. name)
      return
    end
    unit:init_attrib()
    return store_class.conver(unit, no_god)
  end,
  add_sell = function(self, name, ...)
    local skill = self:add_skill(name, "英雄", ...)
    skill.is_shop_item = true
    local store = self
    local get_art = skill.get_art
    
    function skill:get_art(path, bool)
      if not self:is_enable() or self.owner_player and not game.player.self:can_control(self.owner_player) then
        return get_art(self, self.art, true)
      end
      if self.enable_store_stock_control or get_art ~= game.skill_class.get_art then
        return get_art(self, self.art, bool)
      else
        return get_art(self, self.art)
      end
    end
    
    if skill.store_stock_max and skill.store_stock_max > 0 then
      skill:set("enable_store_stock_control", true)
      skill.store_stock_cur = skill.store_stock_cur or 1
      skill:set("cooldown_mode", 1)
      skill:set("charge_max_stack", skill.store_stock_max)
      skill:set("show_stack", 1)
      if skill.store_stock_cool and 0 < skill.store_stock_cool then
        skill:set("charge_cool", skill.store_stock_cool)
      else
        skill:set("charge_cool", 32768.0)
      end
      skill:set_stack(skill.store_stock_cur)
    end
    if skill.pay then
      function skill:get_pay_price()
        return skill.pay,skill.price
      end
     
      
    end
    skill:fresh()
    return skill
  end,
  remove_sell = function(self, name)
    local skill = self:find_skill(name)
    if skill then
      skill:remove()
    end
  end,
  remove_all_sell = function(self)
    for skl in self:each_skill() do
      if skl.is_shop_item then
        skl:remove()
      end
    end
  end
}
setmetatable(store_class, {__index = unit_class})
game.instance:event_path("script\\game\\map\\store.lua:190")("玩家-请求购买")(function(_, player, unit, store, skill, is_player, msg_player)
  game.wait_path("script\\game\\map\\store.lua:191")(0, game.fresh_all_tooltip)
  msg_player = msg_player or player
  if store == nil then
    log.warn("购买商品不存在商店", player, unit, store, skill, is_player, msg_player)
    return
  end
  if skill == nil then
    log.warn("购买商品不存在指定选项", player, unit, store, skill, is_player, msg_player)
    return
  end
  if skill.hide_sell then
    return
  end
  if not unit and not store.data.dont_need_change_target then
    log.warn("商店没有找到购买者", store, player, msg_player)
    msg_player:show_simple_message("附近没有可以购买物品的单位")
    return
  end
  if player:event_dispatch("玩家-即将购买商品", player, unit, skill, is_player, msg_player) then
    return
  end
end)
game.instance:event_path("script\\game\\map\\store.lua:219")("单位-出售物品")(function(_, unit, item, is_player)
  local type, price = item:get_sell_price(unit:get_owner())
  price = price * (100 + unit:get_owner():get_sell_allowance(item)) / 100
  if 0 < price then
    unit:add_resource(type, price)
    if is_player then
      unit:get_owner():sendMsg(string.format("出售%s|r获得%s%s",item:get_name(),price,type))
      --unit:get_controller():show_item_getting(game.get_resource_art(type), S("物品数量显示文本", type, string.conver_number(price)))
    end
  end
  item:remove()
end)
game.instance:event_path("script\\game\\map\\store.lua:231")("本地玩家-选择")(function(trg, u, l)
  if l and l:is_type("NPC") then
    game.instance:event_notify("本地玩家-取消选择商店", l)
  end
  if u and u:is_type("NPC") then
    game.instance:event_notify("本地玩家-选择商店", u)
  end
end)
game.instance:event_path("script\\game\\map\\store.lua:243")("玩家-选择单位")(function(self, player, unit)
  if unit:is_type("NPC") then
    return
  end
  game.instance:event_notify("玩家-选择商店", player, unit)
end)
local mt = game.player.__index
local GetStoreTarget = japi.GetStoreTarget

function mt:get_pay_unit(store)
  return game.unit.all_units[GetStoreTarget(store.handle, self.handle)]
end

function mt:get_NPC(name)
  local list = self:get_data("NPC列表")
  if not list then
    return
  end
  return list[name]
end

function game.get_NPC(name)
  local list = game["NPC列表"]
  if not list then
    return
  end
  return list[name]
end

function game.add_NPC(name, store)
  if not store then
    return
  end
  local list = game["NPC列表"]
  if not list then
    list = {}
    game["NPC列表"] = list
  end
  list[name] = store
  return
end

function game.is_local_player_selecting_store()
  local u = game.unit.all_units[japi.GetRealSelectUnit()]
  if not u then
    return false
  end
  if u:is_type("NPC") then
    return u
  end
  return false
end

local skl = {}
skl.get_pay_price = nil
skl.pay = nil
skl.price = nil
skl.allow_full_bar_buy = nil

function game.can_buy_commodity(player, commodity, target)
  local l = target:find_item()
  if #l == 6 and not commodity.allow_full_bar_buy then
    return false, "物品栏已满"
  end
  if commodity.get_pay_price then
    local pay, price = commodity:get_pay_price(player)
    price = price * (100 - player:get_pay_discount(commodity)) / 100
    if price > player:get_resource(pay) then
      player:popup_img(("UI\\杂项\\%s不足.tga"):format(pay), 102, 27)
      return false, "货币不足，需要" .. string.conver_number(price) .. pay
    end
    return true
  end
  if commodity.pay and commodity.price and player:get_resource(commodity.pay) < commodity.price then
    player:popup_img(("UI\\杂项\\%s不足.tga"):format(commodity.pay), 102, 27)
    return false, "货币不足，需要" .. string.conver_number(commodity.price) .. commodity.pay
  end
  return true
end

return stores
