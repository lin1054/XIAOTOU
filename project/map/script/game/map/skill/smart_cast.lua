
local japi = require("jass.japi")
local message = require("jass.message")
if not message then
  return
end
local keyboard = message.keyboard
local jass = require("jass.common")
local unit = game.unit
local order_id = war3.order2id
local table = table
local ipairs = ipairs
local ORDER_STOP = order_id.stop
local ORDER_ATTACK = order_id.attack
local ORDER_HOLD = order_id.holdposition
local ORDER_SMART = order_id.smart
local ORDER_PATROL = order_id.patrol
local FLAG_QUEUE = 1.0
local FLAG_INSTANT = 2.0
local FLAG_SINGLE = 4.0
local FLAG_RESUME = 32.0
local FLAG_FAIL = 256.0
--获取当前异步选择单位
local get_select = function()
  return unit.all_units[japi.GetRealSelectUnit() or 0]
end

--根据技能名获取智能施法类型
local get_smart_cast_type = function(name)
  local hero = game.player.self.hero
  if game.enable_smart_cast then
    return 1
  end
  do return 0 end
  if not hero then
    return 0
  end
  local skl = type(name) == "table" and name or hero:find_skill(name, "英雄")
  if skl then
    return skl.smart_cast_type or 0
  end
  return 0
end

--检查当前是否位于特定UI上
local is_select_ui = function()
  local ability, order = message.button(3, 2)
  return order == 851979
end

--检查当前是否位于特定UI上
local is_book_ui = function()
  local ability, order = message.button(3, 2)
  return order == 851975
end

--检查技能是否可施法
local can_cast = function(skl)
  return skl:can_order()
end

--目标单位或点
local find_target = function(skill, x, y)
  local target = game.point(x, y)
  local g = game.async_selector():in_range(target, 200):add_filter(game.target_filter(skill.owner, skill.target_data, true)):sort_nearest_type_hero(target):get()
  return g[1]
end

--检查技能是否可以下达指令
local on_can_order = function(skill, target)
  if not skill.on_can_order then
    return true
  end
  local suc, msg = skill:on_can_order(target)
  if suc then
    return true
  end
  if msg then
    skill.owner:get_owner():show_simple_message("|cffffcc00" .. msg .. "|r", 3)
  end
  return false
end

--处理技能释放具体逻辑
local last_skill, save_last_skill, clean_last_skill
local cast_item_spell = function(msg, hero, skl, slot_id)
  if skl.target_type == game.skill.TARGET_TYPE_NONE then
    message.order_target(852270, 0.5566, slot_id + 0.5, 0, FLAG_INSTANT)
    return true
  end
  return false
end
--施法相关消息
--施法者
--施法技能
--是否强制施法
--处理施法目标类型、范围检查等
local cast_spell = function(msg, hero, skill, force)
  local skl = skill
  if not skl then
    return false
  end
  --技能的拥有者是否是指定的英雄
  if skl.owner ~= hero then
    return false
  end
  --技能的技能类型是否为 "channel"（持续施法）
  if skl:get_slk("Order") ~= "channel" then
    return false
  end
  --消息类型是否为 "mouse_ability"（鼠标施法事件）
  if msg.type == "mouse_ability" then
    return false
  end
  local x, y = message.mouse()
  local order = skl:get_slk("DataF1")
  local order_id = order_id[order]
  --处理施法标志
  local flag = 0
  if skl.break_order == 0 then
    flag = flag + FLAG_RESUME
  end

  --点目标类型施法
  if skl.target_type == game.skill.TARGET_TYPE_POINT then
    if x == 0 and y == 0 or not force and get_smart_cast_type(skill) ~= 1 then
      save_last_skill(msg, hero, skill)
      return false
    end
    local target = game.point(x, y)
    if not on_can_order(skl, target) then
      return true
    end
    clean_last_skill()
    if skl:is_in_range(target) then
      flag = flag + FLAG_INSTANT
    end
    message.order_point(order_id, x, y, flag)
    return true
    --无目标类型
  elseif skl.target_type == game.skill.TARGET_TYPE_NONE then
    clean_last_skill()
    message.order_immediate(order_id, flag + FLAG_INSTANT)
    return true
  else
    --单位或点目标类型
    if x == 0 and y == 0 or not force and get_smart_cast_type(skill) ~= 1 then
      save_last_skill(msg, hero, skill)
      return false
    end
    local target = find_target(skl, x, y)
    if target or skl.target_type == game.skill.TARGET_TYPE_UNIT_OR_POINT then
      local target = target or game.point(x, y)
      if not on_can_order(skl, target) then
        return true
      end
      clean_last_skill()
      if skl:is_in_range(target) then
        flag = flag + FLAG_INSTANT
      end
      message.order_target(order_id, x, y, target and target.handle or 0, flag)
      return true
    end
  end

  --是否智能施法
  if get_smart_cast_type(skill) == 1 then
    return true
  end
  save_last_skill(msg, hero, skill)
  return false
end
--保存上一个技能
save_last_skill = function (msg, hero, skill)
  --最后一个技能
  last_skill = function (code)
    if hero ~= get_select() then
      clean_last_skill()

      return false
    end
    if not is_select_ui() then
      clean_last_skill()
      return false
    end
    if code and (code ~= msg.code or get_smart_cast_type(skill) ~= 2) then
      return false
    end
    if cast_spell(msg, hero, skill, true) then
      return true
    end
    return false
  end
end
--清除上一个状态并取消UI操作
clean_last_skill = function ()
  if not last_skill then
    return false
  end
  last_skill = nil
  jass.ForceUICancel()
  return true
end
--是否是英雄
local is_select_hero = function()
  local hero = unit.all_units[japi.GetRealSelectUnit()]
  if hero and hero == game.player.self.hero then
    return hero
  end
  return false
end

--是否是商店
local is_select_shop = function()
  local shop = unit.all_units[japi.GetRealSelectUnit()]
  if shop and shop:is_type("NPC") then
    return true
  end
  return false
end

--是否是目标玩家的单位
local is_select_player_unit = function()
  local u = unit.all_units[japi.GetRealSelectUnit()]
  if u and u:get_owner() == game.player.self then
    return true
  end
  return false
end

--施法者是否是离线的英雄？
local is_select_off_line_hero = function()
  local u = unit.all_units[japi.GetRealSelectUnit()]
  if not u then
    return false
  end
  if not u:is_hero() then
    return false
  end
  if u == game.player.self.hero then
    return false
  end
  local p = u:get_owner()
  return jass.GetPlayerAlliance(p.handle, game.player.self.handle, 6) and u
end

--选择当前英雄 若没有选择，重新选择自己控制的英雄
local select_hero = function()
  local hero = is_select_hero()
  if hero then
    return hero
  end
  local hero = game.player.self.hero
  if hero then
    game.player.self:selectUnit(hero)
    return is_select_hero()
  end
  return false
end

--控制摄像机跟随或不跟随指定的英雄
local lock_hero = function(flag)
  if flag then
    local hero = game.player.self.async_selected
    if hero and hero:is_hero() then
      local owner_player = hero:get_owner()
      if not game.player.self:can_control(owner_player) then
        hero = game.player.self.hero
      end
    else
      hero = game.player.self.hero
    end
    if hero then
      jass.SetCameraTargetController(hero.handle, 0, 0, false)
    end
  else
    local p = game.player.self
    jass.SetCameraPosition(jass.GetCameraTargetPositionX(), jass.GetCameraTargetPositionY())
  end
end

--物品栏键位ID
local num_order_map = {
  [264] = 1,
  [265] = 2,
  [261] = 3,
  [262] = 4,
  [258] = 5,
  [259] = 6
}
keyboard.Esc = 512

local last_click = 0
local ht = jass.japi_ht
local hash = StringHash("jass")
local holding_item, fresh_all_tooltip
if not game.cancel_all_message then
  game.cancel_all_message = 0
end
local cancel_clock = game.clock()

--控制游戏消息的显示和隐藏，通常用于屏幕遮罩的处理
function game.set_message_stop(flag)
  if flag then
    game.cancel_all_message = game.cancel_all_message + 1
  else
    game.cancel_all_message = game.cancel_all_message - 1
  end
  if game.cancel_all_message == 1 then
    game.show_screen_mask()
  elseif game.cancel_all_message == 0 then
    cancel_clock = game.clock()
    game.hide_screen_mask()
  end
end

game.instance:event_path("script\\game\\map\\skill\\smart_cast.lua:341")("本地玩家-选择")(function(trg)
  holding_item = nil
end)

--这是主要的处理消息的函数，涉及到很多游戏中的操作，比如技能施放、物品使用、单位选择
local function custom_shop_message(msg, store)
  if not store or not store.thief_custom_shop then return false end
  -- 原生 smart 先查询购买者，再进入 order_hook。固定商店不需要下达场景右键命令。
  if msg.type == 'mouse_down' and msg.code == 4 then return true end
  if msg.type ~= 'mouse_ability' then return false end
  -- 原生模板商品没有对应Lua技能也必须拦截；不能掉回原生售卖。
  if msg.code == 1 then
    local id = war3.id2string(msg.ability or 0)
    for skill in store:each_skill(store.skill_page or '英雄') do
      if skill.thief_product and skill.ability_id == id then
        skill:_call_event('on_local_mouse_click', true)
        break
      end
    end
  end
  return true
end

function message.hook(msg)
  if custom_shop_message(msg, unit.all_units[japi.GetRealSelectUnit()]) then return false end
  -- print("message", msg.code, msg.order, msg.type, msg.ability, message.common_selector())
  -- if game.show_message_hook then
  --   print("message", msg.code, msg.order, msg.type, msg.ability, message.common_selector())
  -- end
  if cancel_clock == game.clock() then
    return false
  end
  if game.cancel_all_message > 0 and (not msg.code or msg.code ~= 513) then
    return false
  end
  --刷新相关提示
  if not fresh_all_tooltip then
    fresh_all_tooltip = game.wait_path("script\\game\\map\\skill\\smart_cast.lua:360")(33, function()
      game.fresh_all_tooltip()
      fresh_all_tooltip = nil
    end)
  end
  local hero = unit.all_units[japi.GetRealSelectUnit()]
  local code = msg.code
  local order = msg.order
  local item_slot_id
  --如果选中的物品在指定范围内且消息代码为 4，则将物品存储到 holding_item 中
  if hero and order and 852008 <= order and order <= 852013 and code == 4 then
    holding_item = UnitItemInSlot(hero.handle, order - 852008)
    local it = game.item.j_item(holding_item)
    if not it or not it.can_drop then
      holding_item = nil
    end
  end
  --如果持有物品且消息代码为 1，则取消 UI 并下达使用物品的命令
  if holding_item and order and 852008 <= order and order <= 852013 and code == 1 then
    local it = game.item.j_item(holding_item)
    if it and it.owner == hero then
      jass.ForceUICancel()
      message.order_target(852002 + order - 852008, 0, 0, holding_item, 34)
      holding_item = nil
      return false
    else
      holding_item = nil
    end
  end
  if code == 1 then
    holding_item = nil
  end
  --物品栏ID
  if msg.type == "key_down" then
    item_slot_id = num_order_map[code]
    if item_slot_id then
      order = item_slot_id + 852007
    end
    --鼠标点击物品事件
  elseif msg.type == "mouse_item" and 852008 <= order and order <= 852013 and code == 1 and hero then
    item_slot_id = order - 852007
    local it = hero:find_item(item_slot_id)
    if it and game.player.self:event_dispatch("本地玩家-左键物品", hero, it) then
      jass.ForceUICancel()
      return false
    end

    local aid, ord = message.common_selector()
    local skl = get_skill_by_abilityid(hero.uuid .. "_" .. (hero.skill_page or "英雄") .. "_" .. string.pack(">I4", aid))
    --物品技能判断
    if skl and skl.data and skl.data.target_data and skl.data.target_data:find("物品") and is_select_ui() then
      local order = ord
      local x, y = hero:get_point():get()
      if order and it then
        jass.ForceUICancel()
        message.order_target(order, x, y, it.handle, 34)
        return false
      end
    end
    if (is_book_ui() or is_select_ui()) and aid ~= 0 then
      return false
    end
  end
  --检查当前不是书籍UI  不是选择UI界面  目标对象是否存在  物品ID存在  是否有选中英雄
  --施法物品技能
  if not is_book_ui() and not is_select_ui() and order and item_slot_id and hero then
    local item = hero:find_item(item_slot_id)
    if item then
      local skl = item.skill
      if not skl:can_order() then
        return false
      end
      if skl:_call_event("on_local_mouse_click", true) then
        return false
      end
      if cast_item_spell(msg, hero, skl, item_slot_id) then
        return false
      end
      return true
    end
  end
--是否按下  是否为释放按键  是否选中单位  是否为NPC
--购买物品逻辑
  if msg.type == "key_down" and msg.state == 0 and hero and hero:is_type("NPC") then
    local store = hero
    if os.clock() - last_click <= 0.2 then
      return
    end
    last_click = os.clock()
    --遍历NPC技能
    for skill in store:each_skill(store.skill_page or "英雄") do
      if code == keyboard[skill:get_hotkey()] then
        if not can_cast(skill) then
          return false
        end
        --检查技能拥有者
        local buy_player = skill.owner_player or game.player.self
        if skill.owner_player and skill.owner_player ~= game.player.self and not game.player.self:can_control(skill.owner_player) then
          game.player.self:show_simple_message(S("这个NPC属于%s", skill.owner_player:get_name()))
          return false
        end
        --UI点击声音
        game.sound.async("UI点击")
        --购买者
        local who_buy = store:get_point()*buy_player.hero:get_point() <=512 and buy_player.hero or nil-- buy_player:get_pay_unit(store)
        if not who_buy and not store.data.dont_need_change_target then
          game.player.self:show_simple_message("附近没有可以购买物品的单位")
          return false
        end
        if skill.async_on_prepare_buy and skill:async_on_prepare_buy(who_buy) == false then
          game.sound.async("UI点击")
          return false
        end
        -- if not game.instance:event_dispatch("本地玩家-即将发送购买命令", buy_player, skill, who_buy) then
        --   game.instance:event_notify("本地玩家-发送购买命令", buy_player, skill, who_buy)
        -- end
        return false
      end
    end
  end
--处理英雄的技能和命令
  if msg.type == "key_down" and msg.state == 0 and hero and hero:get_owner():is_self() then
    --禁用技能按键
    local disable_key = {
      "A",
      "S",
      "H",
      "P",
      "D"
    }
    --处理基础向命令按键
    for index, value in ipairs(disable_key) do

      if code == keyboard[value] then

        if value == "A" and get_smart_cast_type("攻击") == 1 then
          local x, y = message.mouse()
          if x == 0 and y == 0 then
            return false
          end
          message.order_target(ORDER_ATTACK, x, y, 0, FLAG_INSTANT)
          message.order_target(ORDER_ATTACK, x, y, 0, 0)
          return false
        end
        if value == "S" then
          message.order_immediate(ORDER_STOP, 0, 0, 0, FLAG_INSTANT)
          return true
        end
        if value == "H" then
          --message.order_immediate(ORDER_HOLD, 0, 0, 0, FLAG_INSTANT)
          return true
        end
        if value == "D" and hero:is_hero() then
          return false
        end
        -- if value == "P" then
        --   local x, y = message.mouse()
        --   if x == 0 and y == 0 then
        --     return false
        --   end
        --   message.order_target(ORDER_PATROL, x, y, 0, FLAG_INSTANT)
        --   message.order_target(ORDER_PATROL, x, y, 0, 0)
        --   return false
        -- end
      end
    end
    if is_book_ui() then
      return true
    end
    --处理技能按键
    local list = {
      "Q",
      "W",
      "E",
      "R",
      "D",
      "F",
      "G",
      "Z",
      "X",
      "C",
      "V",
      "H",
      "M",
      "Esc",
      "A"
    }
    for index, key in ipairs(list) do
      if code == keyboard[key] then
        local skill
        local page = hero.skill_page or "英雄"
        --技能未隐藏、不是被动技能，并且热键匹配，则选择该技能
        for skl in hero:each_skill(page) do
          if not skl:is_hide() and code == keyboard[skl:get_hotkey()] and not skl.passive then
            skill = skl
            break
          end
        end
        --释放技能
        if not skill then
          if msg.code == 512 then
            return true
          end
          return false
        end
        local name = skill.name

        if not can_cast(skill) then
          if msg.code == 512 then
            return true
          end
          return false
        end
        if cast_spell(msg, hero, skill) then
          if msg.code == 512 then
            return true
          end
          return false
        end
      end
    end
  end
--按下空格后视角锁定到英雄身上
  if msg.type == "key_down" and code == 32 and game.player.self.hero then
    lock_hero(true)
    return true
  end
  --松开后解除
  if msg.type == "key_up" then
    local code = msg.code
    local state = msg.state
    if state ~= 0 then
      return true
    end
    if code == 32 then
      lock_hero(false)
      return false
    end
    if last_skill then
      last_skill(code)
    end
  end
  --是否是鼠标按下事件
  if msg.type == "mouse_down" then
    local unit = unit.all_units[japi.GetRealSelectUnit()]
    local code = msg.code
    if code == 1 then
      return true
    end

    --是否按下了鼠标的滚轮键
    if code == 4 then
      local is_cancel = is_select_ui()
      if clean_last_skill() then
        return not is_cancel
      end
      if is_select_off_line_hero() then
        return true
      end
      
      if unit then
        return true
      end
      local x, y = message.mouse()
      message.order_target(ORDER_SMART, x, y, 0, FLAG_INSTANT)
      return true
    end
  end
--是否事件类型为鼠标技能
  if msg.type == "mouse_ability" then
    local code = msg.code
    local order = msg.order
    local ability = msg.ability
    local name = war3.id2string(ability or 0)
    local store = game.unit.all_units[japi.GetRealSelectUnit()]
    --处理NPC   似乎好像是重复的
    if store and store:is_type("NPC") then
      if os.clock() - last_click <= 0.05 then
        return
      end
      last_click = os.clock()
      for skill in store:each_skill(store.skill_page or "英雄") do
        if skill.ability_id == name then
          if not can_cast(skill) then
            return false
          end
          local buy_player = skill.owner_player or game.player.self
          if skill.owner_player and skill.owner_player ~= game.player.self and not game.player.self:can_control(skill.owner_player) then
            game.player.self:show_simple_message(S("这个NPC属于%s", skill.owner_player:get_name()))
            return false
          end
          --game.sound.async("UI点击")
          local who_buy =  store:get_point()*buy_player.hero:get_point() <=512 and buy_player.hero or nil-- buy_player:get_pay_unit(store)
          if not who_buy and not store.data.dont_need_change_target then
            game.player.self:show_simple_message("附近没有可以购买物品的单位")
            return false
          end
          if skill.async_on_prepare_buy and skill:async_on_prepare_buy(who_buy) == false then
            --game.sound.async("UI点击")
            return false
          end
          if not game.instance:event_dispatch("本地玩家-即将发送购买命令", buy_player, skill, who_buy) then
            game.instance:event_notify("本地玩家-发送购买命令", buy_player, skill, who_buy)
          end
          return false
        end
      end
    end
    if name == "Asid" then
      return true
    end

    --处理鼠标左键点击事件
    if code == 1 then
      --无关联技能
      if ability == 0 then
        return true
      end
      --处于商店选择界面
      if is_select_shop() then
        return true
      end
      --处于魔法书技能界面
      if is_book_ui() then
        return true
      end
      local hero = get_select()
      if not hero then
        return true
      end
      local page = hero.skill_page or "英雄"
      local skill
      --遍历英雄的技能 找到与ID匹配的技能
      for skl in hero:each_skill(page) do
        if skl.ability_id == name then
          name = skl.name
          skill = skl
          if skill:_call_event("on_local_mouse_click", true) then
            return false
          end
          break
        end
      end
      if not skill then
        return true
      end
      --技能是否可以施法

      if not can_cast(skill) then
        return false
      end
      --释放技能
      if cast_spell(msg, get_select(), skill) then
        return false
      end
    end
  end
  return true
end
--
local find_order_item = function(u, order)
  --检查命令是否是物品栏命令范围
  if order < 852008 or 852013 < order then
    return
  end
  return u:find_item(order - 852007)
end
local slk = require("jass.slk")
--获取技能DataF1字符串
local get_skill_order = function(self)
  return self.ability_id and slk.ability[self.ability_id] and slk.ability[self.ability_id].DataF1
end
--根据施法命令查找单位身上的技能进行匹配
local find_order_skill = function(u, order)
  order = jass.OrderId2String(order)
  local page = u.skill_page or "英雄"
  for skl in u:each_skill(page) do
    if get_skill_order(skl) == order then
      return skl
    end
  end
end

local event_map = {
  --立即处理命令逻辑
  order_immediate = function(u, info)
    local name, order_id, unknow, flag = table.unpack(info)
    local it = find_order_item(u, order_id)
    local fug
    u:event_notify("单位-即将发布命令",u,order_id,fug)
    if it then
      message.order_immediate(order_id, flag | 32)
      return false
    end
    local skl = find_order_skill(u, order_id)
    if skl then
      message.order_immediate(order_id, flag | 32)
      return false
    end
    return true
  end,
  --指定点命令处理逻辑
  order_point = function(u, info)
    local name, order_id, unknow, x, y, flag = table.unpack(info)
    print(85,order_id, unknow, x, y, flag)
    local it = find_order_item(u, order_id)
    local fug
    u:event_notify("单位-即将发布命令",u,order_id,x,y,fug)
    if fug then
      return not fug
    end
    if it then
      if unknow then
        message.order_point(order_id, unknow, x, y, flag | 32)
      else
        message.order_point(order_id, x, y, flag | 32)
      end
      return false
    end
    local skl = find_order_skill(u, order_id)
    if skl then
      if unknow then
        message.order_point(order_id, unknow, x, y, flag | 32)
      else
        message.order_point(order_id, x, y, flag | 32)
      end
      return false
    end
    return true
  end,
  -- 指定目标命令处理逻辑
  order_target = function(u, info)
    local name, order_id, unknow, x, y, handle, flag = table.unpack(info)
    local it = find_order_item(u, order_id)
    local fug
    u:event_notify("单位-即将发布命令",u,order_id,x,y,fug)
    if u:is_type("NPC") and order_id ==851971 then
      return false
    end
    if it then
      if unknow then
        message.order_target(order_id, unknow, x, y, handle, flag | 32)
      else
        message.order_target(order_id, x, y, handle, flag | 32)
      end
      return false
    end
    local skl = find_order_skill(u, order_id)
    if skl then
      if unknow then
        message.order_target(order_id, unknow, x, y, handle, flag | 32)
      else
        message.order_target(order_id, x, y, handle, flag | 32)
      end
      return false
    end
    return true
  end,
  --智能命令处理逻辑
  order_smart = function(u, info)
    local name, order_id, unknow, handle, flag = table.unpack(info)
    return true
  end,

  --丢弃命令处理逻辑
  order_discard = function(u, info)
    local name, order_id, unknow, x, y, unit, handle, flag = table.unpack(info)
    return true
  end
}

--处理所有单位的命令钩子
function message.order_hook(info)
  local unit_handle = japi.GetRealSelectUnit()
  local u = game.unit.all_units[unit_handle]
  -- 固定商店没有移动/施法/原生售卖命令；商品操作走独立shop_buy同步消息。
  if u and u.thief_custom_shop then return false end
  if not u then
    return false
  end
  if u:has_buff("僵直") then
    return false
  end
  --根据 info 中的命令类型（如 order_immediate, order_point 等）调用相应的事件处理函数。如果找不到单位或事件处理函数，则返回 false 或 true 表示命令是否被处理。
  local event = event_map[info[1]]
  if event then
    return event(u, info)
  end
  return true
end
