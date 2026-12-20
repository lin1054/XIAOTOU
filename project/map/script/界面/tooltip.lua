function math.range(m, min, max)
  return math.min(math.max(m, min or m), max or m)
end

local screenw, screenh = japi.GetWindowWidth(), japi.GetWindowHeight()
screenw = math.range(screenw, screenh * 4 / 3, screenh * 4 / 3)
local scalew = math.min(1920 / screenw, 731 * 1.40625 / screenh)
local scaleh = math.max(1920 / screenw, 731 * 1.40625 / screenh)
if 1.8758892128279883 < screenw / screenh then
  scalew, scaleh = scaleh, scalew
end
scalew = math.floor(scalew * 10000) / 10000
scaleh = math.floor(scaleh * 10000) / 10000
ui.scalew = scalew / scaleh
ui.scaleh = 1
ui.screenw = screenw
ui.screenh = screenh
UI = UI or {}
ui.scalew = 1
ui.scaleh = 1
function color(r, g, b, a)
  a = a or 255
  return a * 16777216 + r * 65536 + g * 256 + b
end

japi.FrameClearAllPoints(japi.FrameGetTooltip())
local scalew = ui.scalew
local scaleh = ui.scaleh
local fresh_all_tip = {}

local japi = require("jass.japi")
local default_w = 200
local text_color = color(236, 237, 238, 255)
local tooltips = {}
local adaptive_hover

function UI.register_tooltip(name, tooltip)
  tooltip.parent = game.ui_base_parent.tooltip
  tooltip._type = tooltip._type or "tooltip_backdrop"
  tooltip.is_show = false
  tooltip.world_auto_remove = false
  tooltips[name] = class.panel:builder(tooltip)
end

function class.ui_base:disable_tool(which, ...)
  which = which or "skill"
  if not tooltips[which] then
    log.warn("没有注册的tooltip类型:" .. which)
    return
  end
  xpcall(tooltips[which].dis_object, error_handle, tooltips[which], self, ...)
end

function class.ui_base:extooltip(obj, which, ...)
  which = which or "skill"
  if not tooltips[which] then
    log.warn("没有注册的tooltip类型:" .. which)
    return
  end
  if game.disable_tooltip then
    return
  end
  if type(obj) == "table" then
    if obj.removed then
      return
    end
    which = obj.tooltip_class or which
  end
  which = adaptive_hover.route(obj, which)
  if not tooltips[which] then
    log.warn("指定的tooltip_class不存在:", which)
    which = "skill"
  end
  xpcall(tooltips[which].set_object, error_handle, tooltips[which], self, obj, ...)
  local args = {
    ...
  }
  if type(obj) == "table" then
    function fresh_all_tip.extooltip()
      class.ui_base.extooltip(self, obj, which, table.unpack(args))
    end
  end
  return tooltips[which]
end

local tar_list = { "点目标", "无目标", "单位目标" }
local ele_list = { "物理", "法术", "火焰", "冰霜", "闪电", "神圣", "邪恶", "战士", "法师", "游侠", "召唤" }
local skill_hover=require "界面.技能提示框"
adaptive_hover=require "界面.自适应提示框"
UI.register_tooltip("adaptive_skill", adaptive_hover.definition('skill'))
UI.register_tooltip("adaptive_item", adaptive_hover.definition('item'))
UI.register_tooltip("adaptive_store", adaptive_hover.definition('store'))
UI.register_tooltip("skill", skill_hover.definition())
UI.register_tooltip("item", {
  w = 350 * 1.875,
  h = 100 * 1.40625,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  alpha = 0.9,
  icon = {
    type = 'panel',
    x = 10 * 1.875,
    y = 10 * 1.40625,
    w = 52 * 1.875,
    h = 52 * 1.40625,
  },
  title = {
    type = "text",
    x = (10 + 48 + 5 + 5) * 1.875,
    w = 360 * 1.875,
    y = 15 * 1.40625,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  -- tip = {
  --   type = "text",
  --   x = 20,
  --   w = 380,
  --   y = 60,
  --   align = "auto_height",
  --   font_size = 12,
  --   shadow = true,
  --   color = text_color
  -- },
  pay_icon = {
    type = 'panel',
    x = (10 + 48 + 5 + 5) * 1.875,
    y = 40 * 1.40625,
    w = 20 * 1.875,
    h = 20 * 1.40625,
  },
  pay_price = {
    type = "text",
    x = (10 + 48 + 5 + 5 + 25) * 1.875,
    w = 360 * 1.875,
    y = 47 * 1.40625,
    text = "",
    align = "topleft",
    font_size = 10,
    shadow = true
  },
  quality = {
    type = "text",
    x = (10 + 3) * 1.875,
    w = 360 * 1.875,
    y = (47 + 15 + 10) * 1.40625,
    text = "",
    align = "topleft",
    font_size = 12,
    shadow = true
  },
  tip = {
    type = "text",
    x = (10 + 3 + 1) * 1.875,
    w = 280 * 1.875,
    y = (47 + 15 + 10 + 15 + 10) * 1.40625,
    text = "",
    align = "auto_height",
    font_size = 12,
    shadow = true
  },
  tip2 = {
    type = "text",
    x = (10 + 3 + 1) * 1.875,
    w = 280 * 1.875,
    y = (47 + 15 + 10 + 15 + 10) * 1.40625,
    text = "",
    align = "auto_height",
    font_size = 12,
    shadow = true
  },
  set_object = function(self, parent, skill, anchor)
    local title, tip
    if type(skill) == "table" and not skill.type then
      title = skill.title or ""
      if (skill.data.bag_type or skill.item.data.bag_type) == "装备" then
        title = skill.item:get_quality_name(true) .. title .. "|r"
      end
      tip = skill.tip or ""
    else
      title = skill:get_title()
      if (skill.data.bag_type or skill.item.data.bag_type) == "装备" then
        title = skill.item:get_quality_name(true) .. title .. "|r"
      end
      tip = skill:get_tip()
    end
    self.icon:set_normal_image(skill:get_art())
    self.pay_icon:set_normal_image("uicustom\\ui_ziyuan1.tga")
    local st, sp = skill.item:get_sell_price(game.player.self)
    self.pay_price:set_text("|CffD6BE5C" .. (sp) .. "|r")
    self.quality:set_text("")
    local cry = (47 + 15 + 10) * 1.40625
    if skill.data and skill.data.equip_position and skill.data.equip_level and skill.data.equip_quality > 0 then
      cry = self.quality.y + self.quality:get_height() + 7
      self.quality:set_text(skill.item:get_quality_name() .. "|r  |CffD6BE5C" .. skill.data.equip_position .. "|r")
    end
    local str = ""
    local ab = {}
    if skill.item.get_data then
      local strlv = skill.item:get_data("强化等级")
      if strlv > 0 then
        str = " |CFF8DD65C+" .. strlv .. "|r"
      end
      local wrate = skill.item:get_wear_rate()
      if skill.item:get_data("可打磨") then
        table.insert(ab, "|CffD6BE5C磨损率： " .. wrate .. "%|r")
      end

      -- if skill.data.attribute then
      --   for key, value in ipairs(skill.data.attribute) do
      --     if #value==2 then
      --       table.insert(ab,"|Cff5CD6D6"..value[1].."： "..value[2]..(XLS['属性列表By名字'][value[1]]['百分比'] and "%" or "").."|r")
      --     end
      --   end
      -- end
      -- if skill.data.attribute or skill.data.attribute then
      --   table.insert(ab,"")
      -- end
      local one_atr = skill.item:get_data("唯一词条")
      if #one_atr > 0 then
        for key, value in ipairs(one_atr) do
          if #value == 3 then
            table.insert(ab, "|CffD6BE5C" .. value[1] .. "： " .. value[2] .. "|r")
          end
        end
        table.insert(ab, "")
      end


      local version_atr = skill.item:get_data("辨识词条")
      for key, value in ipairs(version_atr) do
        if #value == 3 then
          table.insert(ab, "|Cff8DD65C" .. value[1] .. "： " .. value[2] .. "|r")
        end
      end

      self.tip2:set_position(self.tip2.x, cry)
      self.tip2:set_text(table.concat(ab, "|n"))
    end

    if tip and tip ~= "" then
      table.insert(ab, "|Cff5CD6D6" .. tip .. "|r")
    end
    local it = skill.item
    if it then
      if it.funsion_list then
        table.insert(ab, "|n合成配方:")
        for index, value in ipairs(it.funsion_list) do
          local fd = {}
          for index2, value2 in ipairs(value.need_item) do
            local item = game.player.self.selected:find_item(value2.name)
            local b
            if not game.data.item[value2.name] then
              print("不存在的物品数据",value2.name)
            end
            if item then
              if item:get_count() >= value2.count then
                b = true
              end
            end
            if b then
              table.insert(fd,
                string.format("|Cff00FF00%s%s|r", value2.name,
                  (game.data.item[value2.name].max_stack > 1) and (game.data.item[value2.name]['杀敌进阶类型']~="" and string.format("(%d层)",value2.count) or "*" .. value2.count) or ""))
            else
              table.insert(fd,
                string.format("|Cffa4a4a4%s%s|r", value2.name,
                  (game.data.item[value2.name].max_stack > 1) and (game.data.item[value2.name]['杀敌进阶类型']~="" and string.format("(%d层)",value2.count) or "*" .. value2.count) or ""))
            end
          end
          table.insert(ab, table.concat(fd, "+") .. "=" ..game.data.item[value.result].title)
        end
      end
      if it['杀敌进阶类型'] and it['杀敌进阶类型'] ~='' then
        table.insert(ab, string.format("|Cffff80c0魂器装备:|n击杀%s单位可获得层数|n达到%d层进阶为%s|r",it['杀敌进阶类型'],it['杀敌进阶需求'],it['杀敌进阶物品']))
      end
    end
    cry = self.tip2.y + self.tip2:get_height()
    self.title:set_text(title .. str)
    self.tip:set_position(self.tip.x, cry)
    self.tip:set_text(table.concat(ab, "|n"))
    cry = self.tip.y + self.tip:get_height() + 50
    local topY = 0

    local h = self.tip.y + self.tip:get_height() + 15 + topY
    self:set_control_size(self.tip.x + self.tip.w, h)
    if parent and anchor then
      parent:set_tooltip_follow(self, anchor)
    else
      self:set_real_position(1920 - self.w, 560 * 1.40625 - self.h)
    end
    self:show()
  end
})
UI.register_tooltip("store", {
  w = 400 * 1.875,
  h = 100 * 1.40625,
  alpha = 0.9,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  icon = {
    type = 'panel',
    x = 10 * 1.875,
    y = 10 * 1.40625,
    w = 52 * 1.875,
    h = 52 * 1.40625,
  },
  title = {
    type = "text",
    x = (10 + 48 + 5 + 5 + 2) * 1.875,
    w = 360 * 1.875,
    y = 15 * 1.40625,
    h = 40 * 1.40625,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  pay_icon = {
    type = 'panel',
    x = (10 + 48 + 5 + 5 + 2) * 1.875,
    y = 40 * 1.40625,
    w = 20 * 1.875,
    h = 20 * 1.40625,
    normal_image = "ReplaceableTextures\\CommandButtons\\BTNziyuan02.blp"
  },
  pay_price = {
    type = "text",
    x = (10 + 48 + 5 + 5 + 25 + 2) * 1.875,
    w = 360 * 1.875,
    y = 47 * 1.40625,
    text = "|CffD6BE5C925|r",
    align = "topleft",
    font_size = 10,
    shadow = true
  },
  require_tip = {
    type = "text",
    x = (10 + 3) * 1.875,
    w = 360 * 1.875,
    y = (47 + 15 + 10) * 1.40625,
    text = "|CffD6BE5C要求装备分： 378|n每日进入限制： 2/2|r",
    align = "auto_height",
    font_size = 12,
    shadow = true
  },
  tip = {
    type = "text",
    x = (5 + 2) * 1.875,
    w = 380 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  set_object = function(self, parent, skill, anchor)
    local title = skill:get_title()
    local tip = skill:get_tip()
    local pay_tip
    local pay, price = skill.pay, skill.price
    local player = game.player.self
    self.icon:set_normal_image(skill:get_art())
    if skill.owner_player and skill.owner_player ~= game.player.self then
      if game.player.self:can_control(skill.owner_player) then
        player = skill.owner_player
        tip = string.format("|cff84e2ff[%s]已共享操作|r|n%s", player:get_name(), tip)
      elseif not skill.owner_player:is_self() then
        tip = string.format("|cffffce84[%s]未开启单位共享,无法操作|r|n%s", skill.owner_player:get_name(), tip)
      end
    end
    local hero = player.hero or player.pet
    local discount
    self.title:set_text(title)
    local cury = self.icon.y + self.icon:get_height() + 15
    --local cury = self.require_tip.y + self.require_tip:get_height()+15
    if skill.get_pay_price then
      pay, price = skill:get_pay_price(player)
    end
    if price then
      discount = 0 --player:get_pay_discount(skill)
    end
    if pay and 0 < price then
      self.pay_icon:show()
      self.pay_price:show()
      --cury = 0--self.pay_title.y + self.pay_title:get_height() + 3
      self.pay_icon:set_normal_image(game.get_resource_art(pay))
      --self.pay_icon:set_position(self.pay_icon.x, cury)
      --price = price * (1 - discount / 100)
      --local cur = string.format("（拥有%s）", string.conver_number(player:get_resource(pay)))
      --local ps = string.conver_number(price)
      -- if discount and discount ~= 0 then
      --   ps = ps .. (0 < discount and "|cff62f037(" or "|cffee6f34(") .. string.conver_number(math.abs(discount)) .. (0 < discount and "%↓)|r" or "%↑)|r")
      -- end
      --pay_tip = string.format("%s%s", string.format("%s×%s", game.get_show(pay), ps), cur)
      self.pay_price:set_text(price)
      --self.pay_tip:set_position(self.pay_icon.x + self.pay_icon.w + 4, cury)
      self.pay_icon:show()
      self.pay_price:show()
      --cury = self.pay_tip.y + h + 3
    else
      self.pay_icon:hide()
      self.pay_price:hide()
    end
    if skill:get_name() == "进入镇龙渊" then
      local pos = player:get_save_pos()
      tip = tip ..
      "|n每日进入限制:" ..
      (player:get_save("角色属性"):get_save_data("镇龙渊挑战次数") or player:get_save_balance("镇龙渊挑战次数" .. pos)) ..
      "/" .. (XLS['技能Byname'][skill:get_name()]['每日次数限制'] or 0)
    end
    self.require_tip:set_position(self.require_tip.x, cury)
    if skill.get_sell_require then
      local flag, str = skill:get_sell_require(player)
      if str and 0 < #str then
        self.require_tip:set_text("|CffD6BE5C要求装备分： " .. skill.equip_point .. "|n计入副本奖励时间|r")
        cury = self.require_tip.y + self.require_tip:get_height() + 15
      else
        self.require_tip:set_text("")
      end
    else
      self.require_tip:set_text("")
    end
    self.tip:set_position(self.tip.x, cury)
    self.tip:set_text(tip)
    self:set_control_size(self.tip.x + self.tip.w, cury + self.tip:get_height() + 20)
    if parent and anchor then
      parent:set_tooltip_follow(self, anchor)
    else
      self:set_real_position(1920 - self.w, 560 * 1.40625 - self.h)
    end
    self:show()
  end
})





UI.register_tooltip("tipIcon", {
  w = 400 * 1.875,
  h = 100 * 1.40625,
  alpha = 0.9,
  title = {
    type = "text",
    x = 20 * 1.875,
    w = 360 * 1.875,
    y = 20 * 1.40625,
    h = 40 * 1.40625,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  -- pay_title = {
  --   type = "text",
  --   x = 20,
  --   w = 380,
  --   y = 60,
  --   align = "auto_height",
  --   font_size = 12,
  --   shadow = true,
  --   color = text_color,
  --   text = "|cffffff00需求:|r"
  -- },
  pay_icon = {
    type = "texture",
    h = 22 * 1.40625,
    w = 22 * 1.875,
    x = 20 * 1.875
  },
  pay_tip = {
    type = "text",
    x = 46 * 1.875,
    w = 354 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  require_tip = {
    type = "text",
    x = 20 * 1.875,
    w = 200 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  tip = {
    type = "text",
    x = 20 * 1.875,
    w = 200 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  dis_object = function(self, parent, skill, anchor)
    self:hide()
  end,
  set_object = function(self, parent, skill, anchor)
    local title = skill:get_title()
    local tip = skill:get_tip()
    local pay_tip
    local pay, price = skill.pay, skill.price
    --local player = game.player.self
    --if skill.owner_player and skill.owner_player ~= game.player.self then
    --  if game.player.self:can_control(skill.owner_player) then
    --    player = skill.owner_player
    --    tip = string.format("|cff84e2ff[%s]已共享操作|r|n%s", player:get_name(), tip)
    --  elseif not skill.owner_player:is_self() then
    --    tip = string.format("|cffffce84[%s]未开启单位共享,无法操作|r|n%s", skill.owner_player:get_name(), tip)
    --  end
    --end
    --local hero = player.hero or player.pet
    --local discount
    self.title:set_text(title)
    local cury = self.title.y + self.title.h
    --if skill.get_pay_price then
    --  pay, price = skill:get_pay_price(player)
    --end
    --if price then
    --  discount = player:get_pay_discount(skill)
    --end
    --if pay and 0 < price then
    --  self.pay_title:show()
    --  cury = self.pay_title.y + self.pay_title:get_height() + 3
    --  self.pay_icon:set_normal_image(game.get_resource_art(pay))
    --  self.pay_icon:set_position(self.pay_icon.x, cury)
    --  price = price * (1 - discount / 100)
    --  local cur = string.format("（拥有%s）", string.conver_number(player:get_resource(pay)))
    --  local ps = string.conver_number(price)
    --  if discount and discount ~= 0 then
    --    ps = ps .. (0 < discount and "|cff62f037(" or "|cffee6f34(") .. string.conver_number(math.abs(discount)) .. (0 < discount and "%↓)|r" or "%↑)|r")
    --  end
    --  pay_tip = string.format("%s%s", string.format("%s×%s", pay, ps), cur)
    --  self.pay_tip:set_text(pay_tip)
    --  local h = self.pay_tip:get_height()
    --  self.pay_icon:set_control_size(h, h)
    --  self.pay_icon:show()
    --  self.pay_tip:set_position(self.pay_icon.x + self.pay_icon.w + 4, cury)
    --  self.pay_tip:show()
    --  cury = self.pay_tip.y + h + 3
    --else
    --  self.pay_title:hide()
    --  self.pay_icon:hide()
    --  self.pay_tip:hide()
    --end
    self.require_tip:set_position(self.require_tip.x, cury)
    --if skill.get_sell_require then
    --  local flag, str = skill:get_sell_require(player)
    --  if str and 0 < #str then
    --    self.require_tip:set_text(str)
    --    cury = self.require_tip.y + self.require_tip:get_height() + 3
    --  else
    --    self.require_tip:set_text("")
    --  end
    --else
    --  self.require_tip:set_text("")
    --end
    self.tip:set_position(self.tip.x, cury)
    self.tip:set_text(tip)
    self:set_control_size(self.tip.x + self.tip.w, cury + self.tip:get_height() + 20)
    if parent and anchor then
      parent:set_tooltip_follow(self, anchor)
    else
      self:set_real_position(1920 - self.w, 560 * 1.40625 - self.h)
    end
    self:show()
  end
})


UI.register_tooltip("tipRune", {
  w = 400 * 1.875,
  h = 100 * 1.40625,
  alpha = 0.9,
  title = {
    type = "text",
    x = 60 * 1.875,
    w = 360 * 1.875,
    y = 24 * 1.40625,
    h = 40 * 1.40625,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  tags = {
    type = "text",
    x = 10 * 1.875,
    w = 380 * 1.875,
    y = 90 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color,
    text = ""
  },
  icon = {
    type = "texture",
    y = 20 * 1.40625,
    h = 33 * 1.40625,
    w = 33 * 1.875,
    x = 20 * 1.875
  },
  pay_tip = {
    type = "text",
    x = 46 * 1.875,
    w = 354 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  require_tip = {
    type = "text",
    x = 20 * 1.875,
    w = 200 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  tip = {
    type = "text",
    x = 15 * 1.875,
    w = 200 * 1.875,
    y = 60 * 1.40625,
    align = "auto_height",
    font_size = 12,
    shadow = true,
    color = text_color
  },
  dis_object = function(self, parent, skill, anchor)
    self:hide()
  end,
  set_object = function(self, parent, skill, anchor)
    local title = skill:get_title()
    local tip = skill:get_tip()
    local pay_tip
    local rune, price = skill.rune, skill.price
    --local player = game.player.self
    --if skill.owner_player and skill.owner_player ~= game.player.self then
    --  if game.player.self:can_control(skill.owner_player) then
    --    player = skill.owner_player
    --    tip = string.format("|cff84e2ff[%s]已共享操作|r|n%s", player:get_name(), tip)
    --  elseif not skill.owner_player:is_self() then
    --    tip = string.format("|cffffce84[%s]未开启单位共享,无法操作|r|n%s", skill.owner_player:get_name(), tip)
    --  end
    --end
    --local hero = player.hero or player.pet
    --local discount
    self.title:set_text(title)
    local cury = self.title.y + self.title.h
    self.icon:set_normal_image(rune['图标'])
    local tags = " " .. rune['类型'] .. '\n\n'
    for _, v in pairs(rune['标签']) do
      if v then
        v = code.XLS_RuneGetStr(v, "显示名称")
      end

      tags = tags .. " " .. v or v
    end
    self.tags:set_text(tags)
    cury = self.tags.y + self.tags:get_height() + 30
    --if skill.get_pay_price then
    --  pay, price = skill:get_pay_price(player)
    --end
    --if price then
    --  discount = player:get_pay_discount(skill)
    --end
    --if pay and 0 < price then
    --  self.pay_title:show()
    --  cury = self.pay_title.y + self.pay_title:get_height() + 3
    --
    --  self.pay_icon:set_position(self.pay_icon.x, cury)
    --  price = price * (1 - discount / 100)
    --  local cur = string.format("（拥有%s）", string.conver_number(player:get_resource(pay)))
    --  local ps = string.conver_number(price)
    --  if discount and discount ~= 0 then
    --    ps = ps .. (0 < discount and "|cff62f037(" or "|cffee6f34(") .. string.conver_number(math.abs(discount)) .. (0 < discount and "%↓)|r" or "%↑)|r")
    --  end
    --  pay_tip = string.format("%s%s", string.format("%s×%s", pay, ps), cur)
    --  self.pay_tip:set_text(pay_tip)
    --  local h = self.pay_tip:get_height()
    --  self.pay_icon:set_control_size(h, h)
    --  self.pay_icon:show()
    --  self.pay_tip:set_position(self.pay_icon.x + self.pay_icon.w + 4, cury)
    --  self.pay_tip:show()
    --  cury = self.pay_tip.y + h + 3
    --else
    --  self.pay_title:hide()
    --  self.pay_icon:hide()
    --  self.pay_tip:hide()
    --end
    self.require_tip:set_position(self.require_tip.x, cury)
    --if skill.get_sell_require then
    --  local flag, str = skill:get_sell_require(player)
    --  if str and 0 < #str then
    --    self.require_tip:set_text(str)
    --    cury = self.require_tip.y + self.require_tip:get_height() + 3
    --  else
    --    self.require_tip:set_text("")
    --  end
    --else
    --  self.require_tip:set_text("")
    --end
    self.tip:set_position(self.tip.x, cury)
    self.tip:set_text(tip)
    self:set_control_size(self.tip.x + self.tip.w, cury + self.tip:get_height() + 20)
    if parent and anchor then
      parent:set_tooltip_follow(self, anchor)
    else
      self:set_real_position(1920 - self.w, 560 * 1.40625 - self.h)
    end
    self:show()
  end
})

UI.register_tooltip("skill_icon", skill_hover.definition())
local tool = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  x = 1390 * 1.875,
  y = 400 * 1.40625,
  w = 530 * 1.875,
  h = 400 * 1.40625,
  level = 5,
  is_show = false,
  alpha = 0.8,
  icon = {
    type = "texture",
    x = 27 * 1.875,
    y = 52 * 1.40625,
    w = 18 * 1.875,
    h = 18 * 1.40625,
    normal_image = "core\\黑.blp",
    text = {
      type = "text",
      x = 25 * 1.875,
      y = -2 * 1.40625,
      w = 100 * 1.875,
      h = 24 * 1.40625,
      font_size = 11,
      align = "left",
      text = "",
      shadow = true
    }
  },
  title = {
    type = "text",
    x = 20 * 1.875,
    y = 20 * 1.40625,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  tip = {
    type = "text",
    x = 20 * 1.875,
    y = 72 * 1.40625,
    w = default_w * 1.875,
    align = "auto_height",
    font_size = 12,
    extra_line = true,
    shadow = true,
    color = text_color
  }
})
local item_tool = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  x = 1390,
  y = 400,
  w = 530 / scalew,
  h = 400,
  level = 5,
  is_show = false,
  alpha = 0.99,
  icon = {
    type = "texture",
    x = 20,
    y = 20,
    w = 64 / scalew,
    h = 64 / scaleh,
    normal_image = "",
    mask = { type = "texture", normal_image = "" }
  },
  title = {
    type = "text",
    x = 8 + 64 / scalew + 8 + 12,
    y = 52,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  level_tip = {
    type = "text",
    x = 8 + 64 / scalew + 8 + 12,
    y = 8,
    h = 40,
    text = "等级说明",
    align = "bottomleft",
    font_size = 14,
    shadow = true
  },
  tip = {
    type = "text",
    x = 20,
    y = 64 / scaleh + 18,
    align = "auto_height",
    font_size = 12,
    extra_line = true,
    shadow = true,
    w = default_w / scalew,
    color = text_color
  }
})
local store_tool = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  x = 1390,
  y = 400,
  w = 530,
  h = 400,
  level = 5,
  is_show = false,
  alpha = 0.99,
  title = {
    type = "text",
    x = 20,
    y = 20,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  icon = {
    type = "texture",
    x = 20,
    y = 48,
    w = 32 / scalew,
    h = 32 / scaleh,
    normal_image = ""
  },
  price_tip = {
    type = "text",
    x = 8 + 32 / scalew + 8 + 12,
    y = 32 / scaleh + 14,
    h = 32 / scaleh,
    text = "价格",
    align = "bottomleft",
    font_size = 14,
    shadow = true
  },
  tip = {
    type = "text",
    x = 20,
    y = 32 / scaleh + 41 + 12,
    align = "auto_height",
    font_size = 12,
    extra_line = true,
    text = "-----------------------------" .. "|n说明",
    w = default_w,
    shadow = true,
    color = text_color
  }
})
local challenge_tool = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  x = 1390,
  y = 400,
  w = 530,
  h = 400,
  level = 5,
  is_show = false,
  alpha = 0.99,
  title = {
    type = "text",
    x = 20,
    y = 20,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  tip = {
    type = "text",
    x = 20,
    y = 50,
    align = "auto_height",
    font_size = 12,
    extra_line = true,
    text = "-----------------------------" .. "|n说明",
    w = default_w,
    shadow = true,
    color = text_color
  }
})
local skill_tool = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  x = 1390,
  y = 400,
  w = 530,
  h = 400,
  level = 5,
  is_show = false,
  alpha = 0.9,
  icon = {
    type = "texture",
    x = 20,
    y = 47,
    w = 24,
    h = 24,
    normal_image = "",
    text = {
      type = "text",
      x = 0,
      y = 2,
      w = 100,
      h = 24,
      font_size = 13,
      align = "left",
      text = "",
      shadow = true
    }
  },
  title = {
    type = "text",
    x = 20,
    y = 20,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  tip = {
    type = "text",
    x = 20,
    y = 74,
    align = "auto_height",
    font_size = 12,
    extra_line = true,
    shadow = true,
    w = default_w / (1 + (scalew - 1) / 2),
    color = text_color
  }
})
local skill_tool_no_cost = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  _type = "",
  x = 1390,
  y = 400,
  w = 530,
  h = 400,
  level = 5,
  is_show = false,
  alpha = 0.9,
  title = {
    type = "text",
    x = 20,
    y = 20,
    text = "测试标题",
    align = "topleft",
    font_size = 16,
    shadow = true
  },
  tip = {
    type = "text",
    x = 20,
    y = 60,
    align = "auto_height",
    font_size = 12,
    extra_line = true,
    shadow = true,
    w = default_w / (1 + (scalew - 1) / 2),
    color = text_color
  }
})
local text_tool = class.panel:builder({
  world_auto_remove = false,
  normal_image = 'UI\\new\\black_alpha.tga',
  --_type = "tooltip_backdrop",
  x = 1390 * 1.875,
  y = 400 * 1.40625,
  w = 290 * 1.875,
  h = 200 * 1.40625,
  level = 5,
  is_show = false,
  alpha = 0.8,
  tip = {
    type = "text",
    x = 20 * 1.875,
    y = 20 * 1.40625,
    align = "auto_height",
    font_size = 10,
    shadow = true,
    extra_line = true,
    w = default_w * 1.875,
    color = text_color
  }
})

local split = function(self, sep)
  sep = sep or "\t"
  local fields = {}
  local pattern = string.format("([^%s]+)", sep)
  self:gsub(pattern, function(c)
    fields[#fields + 1] = c
  end)
  return fields
end
local SubStringGetByteCount = function(str, index)
  local curByte = string.byte(str, index)
  local byteCount = 1
  if curByte == nil then
    byteCount = 0
  elseif 0 < curByte and curByte <= 127 then
    byteCount = 1
  elseif 192 <= curByte and curByte <= 223 then
    byteCount = 2
  elseif 224 <= curByte and curByte <= 239 then
    byteCount = 3
  elseif 240 <= curByte and curByte <= 247 then
    byteCount = 4
  end
  return byteCount
end
local utf8len = function(str, index)
  local curIndex = 0
  local i = 1
  local lastCount
  repeat
    lastCount = SubStringGetByteCount(str, i)
    i = i + lastCount
    curIndex = curIndex + 1
  until lastCount == 0
  return curIndex - 1
end
local get_str_line_width = function(str)
  local line = 0
  str = tostring(str)
  str = str:lower():gsub("|c%w%w%w%w%w%w%w%w", ""):gsub("|r", ""):gsub("\r", "\n"):gsub("|n", "\n"):gsub("%%", "百")
  local arr = split(str, "\n")
  for k, s in ipairs(arr) do
    local len = utf8len(s)
    local chinese_count = (#s - len) / 2
    local english_num = len - chinese_count
    local num_num
    _, num_num = str:gsub("[0-9]", "")
    english_num = english_num - num_num
    line = math.max(math.ceil(chinese_count * 16.3 * 1.3 + english_num * 10.3 * 1.3 + num_num * 6 * 1.3), line)
  end
  return line
end
local get_str_line = function(str, width)
  local line = 0
  str = tostring(str)
  str = str:lower():gsub("|c%w%w%w%w%w%w%w%w", ""):gsub("|r", ""):gsub("\r", "\n"):gsub("|n", "\n"):gsub("%%", "百")
  local arr = split(str, "\n")
  line = line + #arr
  for k, s in ipairs(arr) do
    local len = utf8len(s)
    local chinese_count = (#s - len) / 2
    local english_num = len - chinese_count
    local num_num
    _, num_num = str:gsub("[0-9]", "")
    english_num = english_num - num_num
    line = line +
        math.floor(math.ceil(chinese_count * 16.3 * 1.3 + english_num * 10.3 * 1.3 + num_num * 6 * 1.3) / width)
  end
  return line
end
local showing_item, tools

tools = {
  only_tip = function(self, tip, anchor, width, auto_fresh, anchor2)
    if game.disable_tooltip then
      return
    end
    if type(tip) == 'string' and (not anchor or type(anchor) == 'string') and not (self and self.tooltip_artifact) then
      local view=class.ui_base.extooltip(self,{title='信息说明',tip=tip,sub_title='信息说明',tooltip_width=width},'adaptive_skill',anchor)
      if view and self and anchor and anchor2 then self:set_tooltip_followA(view,anchor,anchor2) end
      return view
    end
    text_tool.tip:set_text(tip)
    text_tool:set_width(text_tool:get_width() + text_tool.tip.x * 2)
    if text_tool.bind_world then
      text_tool:unbind_world()
    end
    if anchor then
      if type(anchor) == "table" and anchor.type == "unit" then
        text_tool:bind_unit_overhead(anchor, "top")
        text_tool:set_position(1920, 1080)
      else
        self:set_tooltip_followA(text_tool, anchor, anchor2 or anchor)
      end
    else
      local x, y = 1390, 780 - text_tool.h
      text_tool:set_position(x, y)
    end
    text_tool:show()
    return text_tool
  end,
  tooltip = function(self, title, tip, anchor, width, x, y, auto_fresh)
    if game.disable_tooltip then
      return
    end
    if type(title) == 'string' and type(tip) == 'string' and (not anchor or type(anchor) == 'string') and not (self and self.tooltip_artifact) then
      local view=class.ui_base.extooltip(self,{title=title,tip=tip,sub_title='信息说明',tooltip_width=width},'adaptive_skill',anchor)
      if view and not anchor and (x or y) then
        view:set_real_position(math.max(0,math.min(1920-view.w,x and x-view.w/2 or 1920-view.w-12)),
          math.max(0,math.min(1080-view.h,y and y-view.h or 800-view.h)))
      end
      return view
    end
    tool.tip:set_text(tip)
    tool.tip:set_width((width or default_w) + tool.tip.x * 2)
    tool.icon:hide()
    tool.title:set_text(title)
    tool.tip:set_text(tip)
    game.wait_path("script\\界面\\预置\\tooltip.lua:775")(0, function()
      tool.tip:set_text()
    end)
    if anchor then
      self:set_tooltip_follow(tool, anchor)
    else
      tool:set_position(x and x - tool.w / 2 or 1390, y and y - tool.h or 780 - tool.h)
    end
    tool:show()
  end,
  skill_tooltip = function(self, skill, anchor)
    if game.disable_tooltip then
      return
    end
    if type(skill) ~= "function" then
      if skill.hide_sell then
        return
      end
      if skill.slot_type == "吞噬" then
        return tools.item_tooltip(self, skill, anchor, true)
      end
      do
        return self:extooltip(skill, skill.is_shop_item and 'store' or skill.item and 'item' or 'skill', anchor)
      end
    end

    function fresh_all_tip.skill_tooltip()
      tools.skill_tooltip(self, skill, anchor)
    end

    if type(skill) ~= "function" and skill.is_shop_item then
      return tools.store_tooltip(self, skill, anchor)
    end
    local x, y
    if type(skill) ~= "function" then
      local title = skill:get_title()
      if skill.net_store and skill:is_enable() then
        title = title .. S("已激活")
      end
      local tip = skill:get_tip()
      local cost = skill:get_cost()
      local equipment_tip
      local hero = skill.owner
      if skill.owner and skill.slot_type == "英雄" and skill:is_type("可移除") and skill.owner:get_owner():is_self() then
        if ui.is_holding("X") then
          tip = tip .. "|n|cff808080点击左键遗忘技能,返还木材:" .. (skill.data.recover_cost[skill.level] or 0) .. "|r"
        elseif skill.level < skill.max_level then
          tip = tip .. "|n|cff808080按住X+左键遗忘技能|r"
        else
          tip = tip .. "|n|cff808080按住X+左键遗忘技能|r"
        end
      end
      local pre_str = ""
      if skill.max_level > 1 and skill.UI_show_teir_text then
        local teirs = game.data["品质文本"]
        if teirs and teirs[skill.level] then
          pre_str = teirs["颜色名称"][skill.level]
        end
      end
      if cost <= 0 and not skill.mana_recover then
        skill_tool_no_cost.title:set_text(pre_str .. title .. (equipment_tip and "  " .. equipment_tip or ""))
        skill_tool_no_cost.tip:set_text(tip)
        if anchor then
          self:set_tooltip_follow(skill_tool_no_cost, anchor)
        else
          skill_tool_no_cost:set_position(x and x - skill_tool_no_cost.w / 2 or 1890 - skill_tool_no_cost.w,
            y and y - skill_tool_no_cost.h or 780 - skill_tool_no_cost.h)
        end
        skill_tool_no_cost:show()
        return
      end
      skill_tool.icon:hide()
      skill_tool.title:set_text(pre_str .. title .. (equipment_tip and "  " .. equipment_tip or ""))
      skill_tool.tip:set_text(tip)
      if anchor then
        self:set_tooltip_follow(skill_tool, anchor)
      else
        skill_tool:set_position(1890 - skill_tool.w, y and y - skill_tool.h or 780 - skill_tool.h)
      end
      skill_tool:show()
      skill_tool.icon:set_normal_image("")
      if skill.mana_recover then
        skill_tool.icon.text:set_text(string.format("|cff00bdecｓ获得魔法:%s|r", string.conver_number(skill.mana_recover)))
      else
        skill_tool.icon.text:set_text(string.format("|cffec9900ｓ消耗魔法:%s|r", string.conver_number(cost)))
      end
      skill_tool.icon:show()
    else
      local showing = skill(skill_tool_no_cost, skill_tool)
      if not showing then
        return
      end
      if anchor then
        self:set_tooltip_follow(showing, anchor)
      elseif showing == skill_tool_no_cost then
        skill_tool_no_cost:set_position(x and x - skill_tool_no_cost.w / 2 or 1890 - skill_tool_no_cost.w,
          y and y - skill_tool_no_cost.h or 780 - skill_tool_no_cost.h)
      else
        skill_tool:set_position(1890 - skill_tool.w, y and y - skill_tool.h or 780 - skill_tool.h)
      end
      showing:show()
    end
  end,
  store_tooltip = function(self, skill, anchor)
    if game.disable_tooltip then
      return
    end
    if skill.hide_sell then
      return
    end
    do
      return self:extooltip(skill, 'store', anchor)
    end
    local player = game.player.self
    local hero = player.hero
    local title = hero and skill.get_sell_title and skill:get_sell_title(hero) or skill:get_base_title()
    local tip = hero and skill.get_sell_tip and skill:get_sell_tip(hero) or skill:get_base_tip()
    local pay = skill.pay
    local price = skill.price
    local x, y, discount
    if skill.get_pay_price then
      pay, price = skill:get_pay_price(player)
    end
    if price then
      discount = price * player:get_pay_discount(skill) / 100
    end
    if not (pay and price) or price <= 0 then
      local str = ""
      if hero and skill.get_sell_require then
        str = S("接取需求格式", skill:get_sell_require(hero))
      end
      challenge_tool.title:set_text(title)
      if 0 < #str then
        challenge_tool.tip:set_text(str .. "|n" .. "-----------------------------" .. "|n" .. S("商品说明格式", tip))
      else
        challenge_tool.tip:set_text(S("商品说明格式", tip))
      end
      if anchor then
        self:set_tooltip_follow(challenge_tool, anchor)
      else
        challenge_tool:set_position(x and x - challenge_tool.w / 2 or 1390,
          y and y - challenge_tool.h or 780 - challenge_tool.h)
      end
      challenge_tool:show()
      return
    else
      store_tool.icon:set_normal_image(game.get_resource_art(tostring(pay)))
      store_tool.icon:show()
      local cur = S("拥有资源", S(pay .. "数量格式", string.conver_number(player:get_resource(pay))))
      local ps = string.conver_number(price)
      if discount and discount ~= 0 then
        ps = ps .. (0 < discount and "(-" or "(+") .. string.conver_number(discount) .. ")"
      end
      store_tool.price_tip:set_text(S("商品价格显示格式", S(pay .. "数量格式", ps), cur))
    end
    if skill.enable_store_stock_control then
      title = title .. S("商品库存文本", skill:get_stack())
    end
    store_tool.title:set_text(title)
    local str = ""
    if hero and skill.get_sell_require then
      str = skill:get_sell_require(hero)
      if str and 0 < #str then
        str = S("接取需求格式", str) .. "|n"
      end
      str = str or ""
    end
    store_tool.tip:set_text(str .. "-----------------------------" .. "|n" .. S("商品说明格式", tip))
    if anchor then
      self:set_tooltip_follow(store_tool, anchor)
    else
      store_tool:set_position(x and x - store_tool.w / 2 or 1390, y and y - store_tool.h or 780 - store_tool.h)
    end
    store_tool:show()
  end,
  item_tooltip = function(self, item, anchor, fb)
    if game.disable_tooltip then
      return
    end
    do
      return self:extooltip(item.skill or item, 'item', anchor)
    end
    function fresh_all_tip.item_tooltip()
      if item.removed then
        return
      end
      tools.item_tooltip(self, item, anchor, fb)
    end

    local removing_tip = ""
    if not fb then
      if showing_item then
        showing_item.showing_tooltip = nil
      end
      item.showing_tooltip = true
      showing_item = item
      if item._remove_timer then
        removing_tip = "|n" .. S("清道夫倒计时", item._remove_timer:get_remaining() / 1000)
        game.wait_path("script\\界面\\预置\\tooltip.lua:995")(1000, game.fresh_all_tooltip)
      end
      if item._life_timer then
        removing_tip = string.format("|n有效期剩余%.0f秒", item._life_timer:get_remaining() / 1000)
        game.wait_path("script\\界面\\预置\\tooltip.lua:999")(1000, game.fresh_all_tooltip)
      end
    end
    local skl = item.skill
    if fb then
      skl = item
    end
    local title = skl:get_base_title()
    local level = skl:get_show_level()
    local level_tip, skill_tip
    if not fb and not item.ui_hide_count and item:get_count() > 1 and item.max_stack and 1 < item.max_stack then
      title = title .. S("物品堆叠文本", item:get_count())
    end
    if level >= skl.max_level + (skl.base_level or 0) then
      level_tip = skl.ui_max_level_format and skl.ui_max_level_format:format(level) or S("装备等级说明_满级", level)
    else
      level_tip = skl.ui_level_format and skl.ui_level_format:format(level) or S("装备等级说明", level)
    end
    local isbook = skl.name:find("技能书%-")
    local str = {}
    skill_tip = skl:get_tip()
    if skill_tip and 0 < #skill_tip then
      table.insert(str, skill_tip)
    end
    if skl.name:find("^技能书-") then
      table.insert(str, S("技能书分解说明", skl.data.recover_cost[skl.level]))
    end
    str = table.concat(str, "|n" .. "-----------------------------" .. "|n")
    str = str:gsub("'(.-)'", function(key)
      if skl.key then
        return tostring(skl.key)
      else
        if skl.data and skl.data[key] then
          local v
          if type(skl.data[key]) == "table" then
            v = skl.data[key][skl.level]
          else
            v = skl.data[key]
          end
          if type(v) == "number" then
            v = string.conver_number(v)
          end
          return tostring(v)
        end
        return "[缺失字段(" .. key .. ")]"
      end
    end)
    if not fb then
      local st, sv = item:get_sell_price(game.player.self)
      if sv ~= 0 then
        local extra = sv * game.player.self:get_sell_allowance(item) / 100
        local s = string.conver_number(sv)
        if 0 < extra then
          s = s .. "(+" .. string.conver_number(extra) .. ")"
        elseif extra < 0 then
          s = s .. "(-" .. string.conver_number(extra) .. ")"
        end
        str = str .. "|n" .. "-----------------------------" .. "|n" .. S("卖价文本", s, st)
      end
      str = str .. removing_tip
    end
    local x, y
    local scalew = 1 + (scalew - 1) / 2
    item_tool.tip:set_width(default_w / scalew)
    local pre_str = ""
    if 1 < skl.max_level and skl.UI_show_teir_text then
      local teirs = game.data["品质文本"]
      if teirs and teirs[skl.level] then
        pre_str = teirs["颜色名称"][skl.level]
        title = teirs["颜色"][skl.level] .. title .. "|r"
      end
    end
    item_tool.title:set_text(pre_str .. title)
    item_tool.tip:set_text("-----------------------------" .. "|n" .. str)
    if skl.name:find("^技能书-") then
      item_tool.icon:set_normal_image(item.skill.skill_art or item:get_ui_art())
    else
      item_tool.icon:set_normal_image(item:get_ui_art())
    end
    item_tool.level_tip:set_text(level_tip or "")
    if skl.UI_need_icon_mask then
      item_tool.icon.mask:show()
      item_tool.icon.mask:set_normal_image(string.format("UI\\image\\%d星.blp", skl:get_show_level()))
    else
      item_tool.icon.mask:hide()
    end
    if anchor then
      self:set_tooltip_follow(item_tool, anchor)
    else
      item_tool:set_position(x and x - item_tool.w / 2 or 1890 - default_w / scalew,
        y and y - item_tool.h or 780 - item_tool.h)
    end
    item_tool:show()
  end,
  float_tooltip = function(mx, my, tip, pos, pWidth, pHeight)
    if game.disable_tooltip then
      return
    end
    text_tool.tip:set_width(pWidth or default_w)
    text_tool.tip:set_text(tip, 300)
    text_tool:set_position(mx, my)
    text_tool:show()
  end,
  remove_tooltip = function()
    text_tool:hide()
    tool:hide()
    skill_tool:hide()
    skill_tool_no_cost:hide()
    item_tool:hide()
    store_tool:hide()
    challenge_tool:hide()
    for index, value in pairs(tooltips) do
      value:hide()
    end
    fresh_all_tip = {}
    if showing_item then
      showing_item.showing_tooltip = nil
    end
  end
}

function game.fresh_all_tooltip()
  local t = table.clone(fresh_all_tip)
  fresh_all_tip = {}
  for index, value in pairs(t) do
    value()
  end
end

function game.ref_all_tooltip(player)
  if player:is_self() then
    game.wait_path("script\\game\\map\\store.lua:191")(0, game.fresh_all_tooltip)
  end
end

for name, func in pairs(tools) do
  class.ui_base[name] = func
end

local item_panel = class.panel:builder({ w = 1, h = 32, normal_image = '' })
game.item_panel = item_panel
game.instance:event_path("script\\界面\\预置\\tooltip.lua:1186")("物品-显示tooltip")(function(trg, it)
  local x, y, z = it:get_point():get()
  item_panel:set_world_position(x, y, z, "top")
  item_panel:update_world_position()
  if not it.skill.title then
    item_panel:only_tip(it.skill:get_tip(), "top")
  else
    item_panel:extooltip(it.skill, "item", "top")
  end
end)
ui.register_event({
  on_item_mouse_enter = function(handle)
    local it = game.item.j_item(handle)
    if not it then
      return
    end
    local x, y = ui.get_mouse_pos()
    local create_tip = function()
      if not it._index then
        return S("数据错误")
      end
      local tip = it:get_tip()
      if it._timeremaining and it._timeremaining < 200 and it._timeremaining ~= -1 then
        tip = tip .. "|n" .. S("%.1f秒后启动清理", it._timeremaining)
      end
      if it._life_timer then
        tip = string.format("%s|n有效期剩余%.0f秒", tip, it._life_timer:get_remaining() / 1000)
      end
      return tip
    end

    game.instance:event_notify("物品-显示tooltip", it)
    it.showing_tooltip = true
  end,
  on_item_mouse_leave = function(handle)
    local it = (handle)
    if not it then
      return
    end
    item_panel.showing_tooltip = nil
    -- game.tb[it].showing_tooltip = nil
    item_panel.remove_tooltip()
  end
})
local st
-- ui.register_event({
--   on_unit_mouse_enter = function(handle)
--     local unit = game.unit.all_units[handle]
--     if not unit then
--       return
--     end
--     if unit.mouse_tooltip then
--       st = class.ui_base.only_tip(nil, unit.mouse_tooltip, unit, 180)
--     elseif unit:is_hero() then
--     elseif unit:is_type("宠物") then
--       st = class.ui_base.only_tip(nil, S("指向宠物tooltip", unit:get_owner():get_show_name()), unit, 180)
--     end
--   end,
--   on_unit_mouse_leave = function(handle)
--     local unit = game.unit.all_units[handle]
--     if not unit then
--       return
--     end
--     if st then
--       if st.bind_world then
--         st:unbind_world()
--       end
--       st:hide()
--       st = nil
--     end
--   end
-- })
