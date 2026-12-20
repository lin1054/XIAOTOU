
local server = require("ui.server.util")
local client = require("ui.client.util")
local tween = util.tween
local resources = ui.resources["控制台"]
local pframe = japi.SimpleFrameFindByName("SimpleInfoPanelUnitDetail", 0)
local def_gis = function()
  return japi.FrameIsShow(pframe)
end
local get_attr_source = function(unit, what)
  if not unit then
    return ""
  end
  local t1 = unit:get_attr_source(what)
  local t2 = unit:get_attr_source(what .. "%")
  local all = {}
  for key, value in pairs(t1) do
    table.insert(all, {
      key,
      value,
      false
    })
  end
  for key, value in pairs(t2) do
    table.insert(all, {
      key,
      value,
      true
    })
  end
  table.sort(all, function(a, b)
    if a[3] and not b[3] then
      return false
    end
    if not a[3] and b[3] then
      return true
    end
    if math.abs(a[2]) == math.abs(b[2]) then
      return a[1] < b[1]
    end
    return math.abs(a[2]) > math.abs(b[2])
  end)
  for i = 1, #all do
    local v = all[i][2]
    if 0 < v then
      v = "|cff09ff00+" .. string.conver_number(v)
    else
      v = "|cffff0000-" .. string.conver_number(-v)
    end
    if all[i][3] then
      v = v .. "%"
    end
    all[i] = string.format("%s:%s|r", all[i][1], v)
    if 10 < i and not ui.is_holding("CTRL") then
      all[i + 1] = "|cff969696按住ctrl显示全部|r"
      for j = i + 2, #all do
        all[j] = nil
      end
      break
    end
  end
  if #all == 0 then
    return ""
  end
  return "|n----" .. what .. "----|n" .. table.concat(all, "|n")
end
local player = game.player.self
class.label = extends(class.button)({
  build = function(self)
    self.value = {
      type = "text",
      font_size = self.font_size,
      font_size_auto = self.font_size_auto,
      align = self.align,
      text = self.text,
      color = self.color,
      parent = self
    }
    self.font_size = nil
    self.font_size_auto = nil
    self.align = nil
    self.text = nil
    self.color = nil
    class.button.build(self)
    self.value = class.text:builder(self.value)
    self:set_control_size(self.value:get_width(), self.value:get_height())
    return self
  end
})
local cn = string.conver_number
class.console_hero = extends(class.panel)({
  new = function()
    local panel
    panel = resources("单位面板")({
      get_is_show = def_gis,
      parent = UI["主控台"]["主控面板"],
      x = 480,
      y = -15,
      ["单位名称"] = resources("单位名称")({}),
      ["经验条"] = resources("经验条")({
        get_is_show = def_gis,
        on_button_clicked = function()
          if not game.config.admin then
            return
          end
          if ui.is_holding("K") then
            client.send_message({
              type = "快捷指令",
              func_name = "cmd",
              params = {
                "level " .. game.player.self.hero.level + 100
              }
            })
            return
          end
        end
      }),
      ["攻击图标"] = resources("攻击图标")({
        level = 2,
        ["攻击文本"] = resources("攻击文本")({}),
        ["攻击数值"] = resources("攻击数值")({}),
        get_is_show = def_gis,
        on_button_mouse_enter = function(self)
          local u = player.async_selected
          if not u or u.type ~= "unit" or u.removed then
            panel:hide()
            return
          end
          if not u.get_attack_type then
            panel:hide()
            return
          end
          local s = {
            ("普攻类型:%s"):format((game.get_attr_val_fmt(u:get_attack_type() .. "伤害")))
          }
          table.insert(s, ("%s:%.0f"):format(game.get_attr_val_fmt("攻击距离"), u:get("攻击距离")))
          table.insert(s, ("%s:%.0f%%"):format(game.get_attr_val_fmt("攻击速度"), u:get("攻击速度")))
          table.insert(s, ("%s:%.2f/秒"):format(game.get_attr_val_fmt("攻击间隔"), u:get("攻击间隔")))
          table.insert(s, ("%s:%.1f次/秒"):format(game.get_attr_val_fmt("攻击频率"), u:get("攻击频率")))
          table.insert(s, ("%s:%.1f%%"):format(game.get_attr_val_fmt("技能冷却"), u:get("技能冷却时间")))
          table.insert(s, ("%s:%.1f%%"):format(game.get_attr_val_fmt("效果命中"), u:get("效果命中")))
          self:only_tip(table.concat(s, "|n"), "top")
        end,
        on_button_clicked = function()
          if not game.config.admin then
            return
          end
          if ui.is_holding("K") then
            client.send_message({
              type = "快捷指令",
              func_name = "cmd",
              params = {"秒杀"}
            })
            return
          end
        end
      }),
      ["防御图标"] = resources("防御图标")({
        level = 2,
        ["护甲文本"] = resources("护甲文本")({}),
        ["护甲数值"] = resources("护甲数值")({}),
        get_is_show = def_gis,
        on_button_mouse_enter = function(self)
          local u = player.async_selected
          if not u or u.type ~= "unit" or u.removed then
            panel:hide()
            return
          end
          local s = {}
          local v = u:get("护甲")
          table.insert(s, ("%s:%s"):format(game.get_attr_val_fmt("护甲"), cn(v)))
          v = u:get("魔抗")
          table.insert(s, ("%s:%s"):format(game.get_attr_val_fmt("魔抗"), cn(v)))
          table.insert(s, ("%s:%.0f"):format(game.get_attr_val_fmt("移动速度"), u:get("移动速度")))
          self:only_tip(table.concat(s, "|n"), "top")
        end,
        on_button_clicked = function()
          if not game.config.admin then
            return
          end
          if ui.is_holding("K") then
            client.send_message({
              type = "快捷指令",
              func_name = "cmd",
              params = {"免死"}
            })
            return
          end
        end
      }),
      ["主属性图标"] = resources("主属性图标")({
        level = 1,
        ["力量文本"] = resources("力量文本")({}),
        ["力量数值"] = resources("力量数值")({}),
        ["敏捷文本"] = resources("敏捷文本")({}),
        ["敏捷数值"] = resources("敏捷数值")({}),
        ["智力文本"] = resources("智力文本")({}),
        ["智力数值"] = resources("智力数值")({}),
        on_button_mouse_enter = function(self)
          local u = player.async_selected
          if not u or u.type ~= "unit" or u.removed then
            panel:hide()
            return
          end
          if not u:is_hero() then
            return
          end
          local s = {
            "力量：",
            "--每点力量增加1点伤害",
            "敏捷：",
            "--每点敏捷增加1点破甲",
            "智力：",
            "--每点智力增加1点法术伤害"
          }
          if u.main_attribute == "力量" then
            table.insert(s, 2, "--主属性：每点力量增加1攻击力")
          elseif u.main_attribute == "敏捷" then
            table.insert(s, 4, "--主属性：每点敏捷增加1攻击力")
          elseif u.main_attribute == "智力" then
            table.insert(s, 6, "--主属性：每点智力增加1攻击力")
          end
          self:only_tip(table.concat(s, "|n") .. get_attr_source(u, (ui.is_holding("ALT") and "额外" or "基础") .. "主属性"), "top")
        end,
        on_button_clicked = function()
          if not game.config.admin then
            return
          end
          if ui.is_holding("K") then
            client.send_message({
              type = "快捷指令",
              func_name = "cmd",
              params = {
                "attrex 局内全属性 100000"
              }
            })
            return
          end
        end
      })
    })
    panel = class.console_hero:builder(panel)
    panel["经验条"].bar:set_view_port(true)
    return panel
  end,
  on_button_mouse_enter = function(self, btn)
    if btn == self["经验条"] and not self["经验条"].hide_tooltip then
      local u = game.player.self.async_selected
      if not u or u.type ~= "unit" or u.removed then
        return
      end
      if not u:is_hero() then
        return
      end
      btn:only_tip(string.format("经验值:%s/%s|r", string.conver_number(u:get_xp()), string.conver_number(u:get_levelup_xp())), "top", 245)
    end
  end
})
local c1 = "|cff5ef837+"
local c2 = "|cffda3b1f-"
local r1 = "|cff5ef837↑"
local r2 = "|cffda3b1f↓"
local cs = function(v)
  if math.abs(v) < 0.01 then
    return ""
  end
  if 0 < v then
    v = c1 .. cn(v) .. "|r"
  elseif v < 0 then
    v = c2 .. cn(v) .. "|r"
  else
    v = ""
  end
  return v
end
local rs = function(v)
  if math.abs(v) < 0.01 then
    return ""
  end
  if 0 < v then
    v = r1 .. cn(v) .. "%|r"
  elseif v < 0 then
    v = r2 .. cn(v) .. "%|r"
  else
    v = ""
  end
  return v
end

local panel = UI['新主控台']['主控面板']--class.console_hero.new()
UI["单位控制台面板"] = panel
UI["控制台大头像血条"] = panel['生命条']
UI["控制台大头像蓝条"] = panel['魔法条']
local atk_type = {
  ["法术"] = "normal_image_m",
  ["真实"] = "normal_image_m",
  ["物理"] = "normal_image_p"
}
local hfreq_fresh_panel = function(timer)
  local gt = timer.interval + (timer.exc or 0)
  timer.exc = gt % 16
  if not japi.FrameIsShow(pframe) then
    --panel:hide()
    return
  end
  --panel:show()
  local u = game.player.self.async_selected
  if not u or u.type ~= "unit" or u.removed then
    return
  end
  local u = game.player.self.async_selected
  if not u or u.type ~= "unit" or u.removed then
    return
  end
  local shield = u:get("护盾")
  local life = math.max(1, u:get("生命"))
  local max_life = math.max(u:get("生命上限"), life)
  UI["控制台大头像血条"]['生命文本']:set_text(cn(life + shield) .. "/" .. cn(max_life))
end
local fresh_panel = function()
  if not japi.FrameIsShow(pframe) then
    --panel:hide()
    return
  else
    --panel:show()
  end
  local u = game.player.self.async_selected
  if not u or u.type ~= "unit" or u.removed then
    return
  end
  local sta = math.max(1, u:get("魔法"))
  local max_sta = math.max(u:get("魔法上限"), sta)
  local sta_rate = sta / max_sta
  if u:is_hero() then
    if 0 < max_sta then
      --UI["控制台大头像蓝条"]:show()
      UI["控制台大头像蓝条"]['魔法文本']:set_text(cn(sta) .. "/" .. cn(max_sta))
    else
      --UI["控制台大头像蓝条"]:hide()
    end
  else
    --UI["控制台大头像蓝条"]:hide()
  end
  -- if u:is_hero() then
  --   --panel["经验条"]:show()
  --   panel["经验条"].text:set_text(string.format("Lv %d", u.level))
  --   if u.level < u.max_level then
  --     panel["经验条"].bar.bg:set_normal_image(panel["经验条"].bar.bg.image_n)
  --     panel["经验条"].bar:set_width(math.max(1, u:get_xp() / u:get_levelup_xp() * panel["经验条"].bar.bg.w))
  --   else
  --     panel["经验条"].bar.bg:set_normal_image(panel["经验条"].bar.bg.image_f)
  --     panel["经验条"].bar:set_width(panel["经验条"].bar.bg.w)
  --   end
  -- else
  --   --panel["经验条"]:hide()
  -- end
  local sn
  if u.XLS_data then
    sn= u:get_xls_name()
  else
    sn= u:get_show_name()
  end

  panel["单位名称"]:set_text(sn)
  local base_atk, extra_atk, base_atk_rate = cn(u:get("攻击")), "", ""
  local base_arm, extra_arm, base_arm_rate = cn(u:get("护甲")), "", ""
  local ext_atk, ext_mag, ext_arm, ext_mrt = "", "", "", ""
  if 1 >= u:get("攻击") then
    base_atk = "|cff70c54e无害的|r"
    extra_atk = ""
  end
  if u["秒杀"] then
    ext_atk = "|cffff4d40 秒杀|r"
  end
  if u:has_restriction("物免") then
    base_arm = "|cfff8da55无敌的|r"
    extra_arm = ""
  end
  if u:has_restriction("魔免") then
    base_mrt = "|cffff40f5无敌的|r"
    extra_mrt = ""
  end
  if u:has_restriction("免死") then
    ext_mrt = "|cff40ff59 免死|r"
    ext_arm = "|cff40ff59 免死|r"
  end
  panel['攻速']['攻速文本']:set_text(  u:get("攻速").."%|"..u:get("攻击间隔").."/s")
  panel['攻击']['攻击文本']:set_text(  base_atk .. extra_atk .. ext_atk)
  panel['护甲']['护甲文本']:set_text(  base_arm .. extra_arm .. ext_arm)

  --panel["防御图标"]["护甲文本"]:set_text("|cff90b6c0护甲:" .. base_arm_rate)
  --panel["攻击图标"]["攻击数值"].value:set_text(base_atk .. extra_atk .. ext_atk)
  --panel["防御图标"]["护甲数值"].value:set_text(base_arm .. extra_arm .. ext_arm)
  --panel["攻击图标"]:set_normal_image(panel["攻击图标"][atk_type[u:get_attack_type()]])
  if u then
    if u.XLS_data then
      local art = u.XLS_data.art or ''
      if  string.sub(art,-4)==".blp" or art == '' then
        art = "[UI]\\空.png"
      end
      if art ==  "[UI]\\空.png" and u:is_enemy(game.player.self) then
        art = "[UI]\\角色立绘\\游戏界面_怪物立绘1.png"
      end
      panel['角色肖像背景']['角色肖像']:set_resource(gl.get_resource(art or "[UI]\\空.png", "LINEAR")  )
    end

  end

  if u:is_hero() then
    local main_attribute = u.main_attribute
    local base_str, extra_str, base_str_rate = cn(u:get("力量")), "", ""
    local base_agi, extra_agi, base_agi_rate = cn(u:get("敏捷")), "", ""
    local base_int, extra_int, base_int_rate = cn(u:get("智力")), "", ""
    local main_c = "|cffffd3ae"
    panel['力量']['力量文本']:set_text(  base_str .. extra_str)
    panel['敏捷']['敏捷文本']:set_text(  base_agi .. extra_agi)
    panel['智力']['智力文本']:set_text(  base_int .. extra_int)

    --panel["主属性图标"]["力量文本"]:set_text((main_attribute == "力量" and main_c or "|cff90b6c0") .. "力量:" .. base_str_rate)
    --panel["主属性图标"]["敏捷文本"]:set_text((main_attribute == "敏捷" and main_c or "|cff90b6c0") .. "敏捷:" .. base_agi_rate)
    --panel["主属性图标"]["智力文本"]:set_text((main_attribute == "智力" and main_c or "|cff90b6c0") .. "智力:" .. base_int_rate)
    --panel["主属性图标"]["力量数值"].value:set_text(base_str .. extra_str)
    --panel["主属性图标"]["敏捷数值"].value:set_text(base_agi .. extra_agi)
    --panel["主属性图标"]["智力数值"].value:set_text(base_int .. extra_int)
    --panel["主属性图标"]:set_normal_image(panel["主属性图标"][u.main_attribute])
    --panel["主属性图标"]:show()
  else

    --panel["主属性图标"]:hide()
  end
end
game.loop_path("script\\界面\\UI\\控制台.lua:523")(100, fresh_panel)
game.instance:event_path("script\\界面\\UI\\控制台.lua:524")("本地玩家-选择")(function(trg)
  fresh_panel(true)
end)
ui.loop_path("script\\界面\\UI\\控制台.lua:527")(16, hfreq_fresh_panel)
japi.FrameClearAllPoints(japi.SimpleFrameFindByName("SimpleInfoPanelUnitDetail", 0) - 180)
server.register_event("快捷指令", {
  cmd = function(cmd)
    local player = server.player
    player:event_notify("玩家-发送聊天消息", player, string.format("-%s", cmd))
  end
})

local btns = {}
game.instance:event_path("script\\界面\\UI\\控制台.lua:681")("排列顶部UI")(function(trg, ui, level)
  level = level or 1
  local id = #btns + 1
  btns[id] = {
    ui = ui,
    level = level,
    id = id
  }
  table.sort(btns, function(a, b)
    if a.level == b.level then
      return a.id < b.id
    end
    return a.level > b.level
  end)
  local curx = 150
  local spacex = 5
  local cury = 37
  for index, data in ipairs(btns) do
    data.ui:set_position(curx, cury)
    curx = curx + data.ui.w + spacex
  end
end)
