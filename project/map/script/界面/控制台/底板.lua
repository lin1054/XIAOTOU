-- japi.FrameClearAllPoints(japi.FrameGetTooltip())
function TrunXY(w, h)
  w = ((w / 1920) * 800) / 1000
  h = (h / 1080 * 600) / 1000
  return w, h
end

game.ui_base_parent = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1,
  normal_image = ""
})
for i = 1, 10 do
  game.ui_base_parent["l" .. i] = class.panel:builder({
    x = 0,
    y = 0,
    w = 1,
    h = 1,
    parent = game.ui_base_parent,
    normal_image = ""
  })
end
game.ui_base_parent.tooltip = class.panel:builder({
  x = 0,
  y = 0,
  w = 1,
  h = 1,
  parent = game.ui_base_parent
})

local server = require("ui.server.util")
local client = require("ui.client.util")
local shop_buttons = require('界面.控制台.商店按钮')
local inventory_slots = require('game.map.thief.inventory_slots')
local message = require('jass.message')
local function is_select_ui()
  local _, order = message.button(3, 2)
  return order == 851979
end
local baseX = 4
local scale_menu = 1
local function returnPort(art)
  if type(art) == 'string' and string.sub(art, string.len(art) - 3, string.len(art)) == ".mdl" then
    art = string.sub(art, 1, string.len(art) - 4) .. '_port.tga'
  end
  return art
end
function game.player.__index:show_npc_text(npc, s, cs)
  local u = game.get_NPC(npc)
  local mdx = u.XLS_data.char_img
  local len = string.len(s)
  u:loop(0.03 * 1000, function(ti)
    local c = ti.looped + 1
    if self:is_self() then
      UI['游戏界面']['NPC对话'].content.text:set_text(string.sub(s, 1, c))
    end
    if c >= len then
      if self:is_self() then
        UI['游戏界面']['NPC对话'].choose:show()
      end
      ti:remove()
    end
  end)
  if self:is_self() then
    UI['游戏界面']['NPC对话'].head['背景']['角色名']:set_text(u:get_name())
    UI['游戏界面']['NPC对话'].head['背景']:set_normal_image(mdx)
    if cs then
      for index, value in ipairs(cs) do
        UI['游戏界面']['NPC对话'].choose:add(value.title, function()
          if value.closed then
            UI['游戏界面']['NPC对话']:hideUI()
          end
          if value.on_clicked then
            pcall(value.on_clicked, value)
          end
        end)
      end
    end


    UI['游戏界面']['NPC对话']:show()
  end
end

UI['游戏界面'] = class.panel:builder {
  parent = game.ui_base_parent.l9,
  -- ['境界显示面板'] = {
  
  --   type = 'panel',
  --   x = 700,
  --   y = 750,
  --   ['修仙文本'] = {
  --     type = 'text',
  --     text = '修仙:',
      
  --     align = 'left',
  --     font_size = 8,
  --   },
  --   ['炼体文本'] = {
  --     type = 'text',
  --     text = '炼体:',
  --     y = 20,
  --     align = 'left',
  --     font_size = 8,
  --   },
  --   ['修神文本'] = {
  --     type = 'text',
  --     text = '修神:',
  --     y = 40,
  --     align = 'left',
  --     font_size = 8,
  --   },
  --   ['规则文本'] = {
  --     type = 'text',
  --     text = '规则:',
  --     y = 60,
  --     align = 'left',
  --     font_size = 8,
  --   },
  -- },
  ['秘法显示面板'] = {
    type = 'panel',
    -- 旧秘法系统未启用；其展开贴图缺失时会在(463,83)显示绿色占位块。
    is_show = false,
    ['秘法列表'] = {
      type = 'panel',
      list = {},
    },
  },
  ['选择秘法面板'] = {
    type = 'panel',
    normal_image = 'uicustom\\ui_chooseone1_2.tga',
    x = 192 * 1.875,
    y = 186 * 1.40625,
    w = 640 * 1.875,
    h = 330 * 1.40625,
    is_show = false,
    list = {},
    ['重随按钮'] = {
      type = 'button',
      has_highlight = true,
      normal_image = 'uicustom\\ui_anniu_chongsui1.tga',
      hover_image = 'uicustom\\ui_anniu_chongsui2.tga',
      x = 256 * 1.875,
      y = 277 * 1.40625,
      w = 126 * 1.875,
      h = 31 * 1.40625,
      ['文本'] = {
        x = 0 * 1.875,
        y = 0 * 1.40625,
        type = 'text',
        font_size = 13,
        text = '重随[2]',
        align = 'center',
      },
    }
  },
  ['歌词'] =
  {
    type = 'panel',
    x = 610,
    y = 90,
    w = 500,
    h = 50,
    --normal_image = 'xx.blp',
    text = {
      type = 'text',
      text = '',
      align = 'topright',
      y = 0,
      font_size = 12,
    }
  },
  ['NPC对话'] = {
    type = 'panel',
    normal_image = 'uicustom\\NPC对话框背景.tga',
    is_show = false,
    alpha = 200,
    x = 589,
    y = 484,
    level = 1000,
    w = 700,
    h = 200,
    head = {
      type = 'panel',
      normal_image = 'uicustom\\底部背景2.tga',
      
      x = 16,
      y = 19,
      w = 112,
      h = 162,
      ['背景'] = {
        type = 'panel',
        normal_image = "war3mapimported\\hero_youmu_port.tga",
        has_highlight = true,
        --hover_image = 'uicustom\\底部外发光6.tga',
        ['角色名'] = {
          type = 'text',
          align = 'bottom',
          text = '魂魄妖梦',
          font_size = 9,
          y = -5 * 1.40625,
        },
      },
      ['外边框'] = {
        type = 'panel',
        normal_image = 'uicustom\\外边框2.tga',
        x = -1 * 1.875,
        y = -1 * 1.40625,
        w = 112,
        h = 162,
      },
      
    },

    
    hideUI = function(self)
      for i = 1, #self.choose.list, 1 do
        local lui = table.remove(self.choose.list, 1)
        lui:destroy()
      end
      self:hide()
    end,
    content = {
      type = 'panel',
      text = {
        type = 'text',
        font_size = 9,
        text = '在下一向认真行事，决不允许行差踏错在下一向认真行事，决不允许行差踏错在下一向认真行事，决不允许行差踏错在下一向认真行事，决不允许行差踏错在下一向认真行事，决不允许行差踏错在下一向认真行事，决不允许行差踏错在下一向认真行事，决不允许行差踏错！',
        w = 543,
        h= 89,
        align = 'auto_height',
        x = 140,
        y = 27,

      }

    },

    choose = {
      type = 'panel',
      is_show = false,
      list = {},
      add = function(self, name, c)
        local li = class.button:builder {
          parent = self,
          x = 710,
          y = 155,
          w = 120,
          h = 40,
          normal_image = 'uicustom\\通用按钮11.tga',
          hover_image = 'uicustom\\通用按钮12.tga',
          text = {
            type = 'text',
            font_size = 8,
            align = 'center',
            text = name,
          },
          on_button_clicked = c
        }
        table.insert(self.list, li)
      end
    },
  },
  ['上控制台'] = {
    type = 'panel',
    level = 1, -- 在全屏 UI-CZT 底图之后创建，避免波次和倒计时被盖住。
    x = 590,
    y = 0,
    w = 740,
    h = 65,
    -- normal_image = 'uicustom\\控制台顶部.tga',
    ['菜单'] = {
      type = "button",
      normal_image = 'uicustom\\通用按钮6.tga',
      hover_image = 'uicustom\\通用按钮7.tga',
      w = 120,
      h = 32,
      x = 10, y = 6,
      ['文本'] = {
        type = 'text',
        font_size = 9,
        text = '菜单F10',
        align = 'center'
      },

    },

    ['关卡信息'] = {
      type = "panel",
      w = 172, h = 62,
      x = 285, y = 0,
      ['波数文本'] = {
        type = 'text',
        align = 'center',
        font_size = 9,
        w = 96, h = 18,
        x = 36, y = 8,
        text = "当前波数:1"
      },
      ['倒计时文本'] = {
        type = 'text',
        align = 'center',
        font_size = 9,
        w = 164, h = 20,
        x = 4, y = 34,
        text = "倒计时    120"
      },
    },
    ['金币面板'] = {
      type = 'button',
      w = 180,
      h = 55,
      x = 532,
      y = 3,
      -- normal_image = 'uicustom\\通用按钮6.tga',
      -- hover_image = 'uicustom\\通用按钮7.tga',
      -- ['图标'] = {
      --   type = 'panel',
      --   w = 20,
      --   h = 20,
      --   x = 10,
      --   y = 6,
      --   normal_image = 'uicustom\\ui_ziyuan1.tga',
      -- },
      ['数量文本'] = {
        type = 'text',
        w = 77,
        h = 40,
        x = 40,
        y = 6,
        align = 'center',
        font_size = 9,
        text = '3000',
      },
      on_button_mouse_enter = function(self)
        self:only_tip("当前拥有的金币资源|n金币主要通过杀敌和完成任务获得|n点击可将1万的金币转换成1000次元币|n按住Ctrl点击可将10万的金币转换成10000次元币", "bottom")
      end,
      on_button_clicked = function(self)
        client.send_message({
          type = "资源转换",
          func_name = "start",
          params = {
            "金币",
            ui.is_holding("CTRL")
          }
        })
      end
    },
    ['木头面板'] = {
      type = 'button',
       w = 180,
      h = 55,
      x = 740,
      y = 3,
      -- normal_image = 'uicustom\\通用按钮6.tga',
      -- hover_image = 'uicustom\\通用按钮7.tga',
      -- ['图标'] = {
      --   type = 'panel',
      --   w = 20,
      --   h = 20,
      --   x = 10,
      --   y = 6,
      --   normal_image = 'war3mapimported\\ciyuanbi.blp',
      -- },
      ['数量文本'] = {
        type = 'text',
        w = 110,
        h = 40,
        x = 40,
        y = 6,
        align = 'center',
        font_size = 9,
        text = '3000',
      },
      on_button_mouse_enter = function(self)
        self:only_tip("当前拥有的木材（支持小数）|n农民携带木材进入科技商店150码范围时自动交付，店顶绿色UI数量向上飘动1.5秒", "bottom")
      end,
    },
  },
  ['属性面板'] = {

    type = 'panel',
    w = 310 * 1.875,
    h = (135 + 21 + 10 + 10) * 1.40625,
    x = 0 * 1.875,
    y = 0 * 1.40625,
    --normal_image = 'uicustom\\ui_ditu_juesemianban.tga',

  },
  ['下控制台'] = {
    type = 'panel',
    normal_image = 'UI-CZT.tga',
    x = 0,
    y = 0,
    w = 1920,
    h = 1080,
    ['肖像面板'] = {
      type = 'panel',
      x = 573,
      y = 836,
      w = 136,
      h = 155,
      normal_image = 'core\\黑.blp',
      ['立绘'] = {
        type = "panel",
        level = 1000,
        normal_image = 'war3mapimported\\moon_shin_TR_port.blp'
      },
      ['战斗力文本'] = {
        type = 'text',
        align = 'top',
        y = -12,
        font_size = 9,
        text = "战斗力:0"
      },
      ['生命文本'] = {
        type = 'text',
        text = '0/100',
        x = -3,
        y = 165,
        w = 142,
        h = 20,
        level = 1,
        align = 'center',
        font_size = 8,
      },
      ['魔法文本'] = {
        type = 'text',
        text = '0/100',
        x = -3,
        y = 206,
        w = 142,
        h = 20,
        level = 1,
        align = 'center',
        font_size = 8,
      },
    },


    ['角色面板'] = {
      type = 'panel',
      --_type = 'tooltip_backdrop',
      --alpha = 125,
      list = {},
      x = 390,
      y = 790,
      ['名字'] = {
        type = 'text',
        text = '桐谷和人',
        font_size = 8,
        align = 'center',
        w = 359,
        h = 21,
        x = 380,
        y = 35,
      },
      ['BUFF面板'] = {
        type = 'panel',
        w = 358,
        h = 20,
        x = 382,
        y = 240,
        -- normal_image = 'xx.blp',
      },
      ['经验框'] = {
        type = 'panel',
        w = 358,
        h = 18,
        x = 381,
        y = 62,
        normal_image = 'uicustom\\经验条底纹.tga',
        bar = {
          type = 'texture',
          x = 4,
          y = 3,
          w = 350,
          h = 12,
          normal_image = 'uicustom\\经验条bar.tga',
          level = 1,
        },
        ['经验值'] = {
          type = 'text',
          text = '',
          font_size = 7,
          align = "center",
          y = -1,
          level = 5,
        },
        set_pro = function(self, v)
          v = math.min(v, 100)
          local max = 370
          local fw = v * 0.01 * max
          fw = math.max(0.01, fw)
          self.bar:set_width(fw)
        end,
      },
    },
  },


  ['技能面板'] = {
    type = 'panel',
    w = 232 * 1.875,
    h = 180 * 1.40625,
    x = 790 * 1.875,
    y = 577 * 1.40625,

  },
  ['物品面板'] = {
    type = 'panel',
    w = 95 * 1.875,
    h = 160 * 1.40625,
    x = 658 * 1.875,
    y = 598 * 1.40625,
    on_set_position = {},
    _btn = { type = "button" },
    set_position = function(self, x, y)
      class.panel.set_position(self, x, y)
      for index, value in ipairs(self.on_set_position) do
        if value.set_position_callback then
          value:set_position_callback(value:get_real_position())
        end
      end
    end,

  },
  -- ['LOGO'] = {
  --   type = 'panel',
  --   w = 125 * 1.875,
  --   h = 31 * 1.40625,
  --   x = 850 * 1.875,
  --   y = 2 * 1.40625,
  --   normal_image = 'uicustom\\ui_LOGOheng.tga',
  -- },
}
for i = 1, 20, 1 do
  local c = i - 1
  local panel = class.button:builder {
    parent = UI['游戏界面']['秘法显示面板']['秘法列表'],
    is_show = false,
    normal_image = 'ReplaceableTextures\\Commandbuttons\\BTNmfsq.blp',
    x = (247 + 41 * (c % 10)) * 1.875,
    y = (100 + 41 * math.floor(c / 10)) * 1.40625,
    w = 41 * 1.875,
    h = 41 * 1.40625,
    model = {
      type = 'model',
      model = 'ui\\feedback\\cooldown\\ui-cooldown-indicator.mdx',
      is_show = false, --默认隐藏
      animation = 0,
      animation_loop = true,
      scale_x = 0.45 * 1.875,
      scale_y = 0.60 * 1.40625,
      x = 0,
      y = 0,
    },
    set_cd = function(self, cd)
      local e = self.model
      e:show()
      e:set_animation(0, false)
      local j = 0
      game.loop(cd * 0.01 * 1000, function(ti)
        j = j + 1
        e:set_progress(j / 100)
        if j >= 100 then
          e:hide()
          ti:remove()
        end
      end)
    end,
    on_button_mouse_enter = function(self)
      if not self.data then
        return
      end

      local co = "|CffFFFFFF"
      self:only_tip(
        string.format("%s|n%s", self.data['名字'], string.format("%s【%s】|r%s", co, self.data['类型'], self.data['描述'])),
        "bottomright")
    end
  }
  panel:hide()
  table.insert(UI['游戏界面']['秘法显示面板']['秘法列表'].list, panel)
end
for i = 1, 3, 1 do
  local panel = class.button:builder {
    parent = UI['游戏界面']['选择秘法面板'],
    normal_image = 'uicustom\\ui_chooseone2.tga',
    hover_image = 'uicustom\\ui_chooseone2_2.tga',
    x = (55 + 185 * (i - 1)) * 1.875, --192
    y = 52 * 1.40625,                 --186
    w = 160 * 1.875,
    h = 225 * 1.40625,
    ['图标'] = {
      type = 'panel',
      normal_image = 'ReplaceableTextures\\Commandbuttons\\BTNTF47.blp',
      x = 14 * 1.875,
      y = 12 * 1.40625,
      w = 53 * 1.875,
      h = 53 * 1.40625,

    },
    ['名称文本'] = {
      type = 'text',
      font_size = 12,
      text = "魔鬼椒",
      align = 'topleft',
      x = 73 * 1.875,
      y = 18 * 1.40625,
    },
    ['品级文本'] = {
      type = 'text',
      font_size = 18,
      text = "UR",
      align = 'topleft',
      x = 76 * 1.875,
      y = 42 * 1.40625,
    },
    -- ['外边框'] = {
    --   type = 'panel',
    --   is_show = false,
    --   normal_image = 'uicustom\\ui_chooseone2_2.tga',
    --   x = -1 * 1.875,
    --   y = 0 * 1.40625,
    --   w = 159 * 1.875,
    --   h = 224 * 1.40625,
    -- },
    ['描述面板'] = {
      type = 'panel',
      normal_image = 'uicustom\\ui_touming70.tga',
      x = 13 * 1.875,
      y = 80 * 1.40625,
      w = 130 * 1.875,
      h = 130 * 1.40625,
      ['底'] = {
        type = 'panel',
        ['文本'] = {
          type = 'text',
          font_size = 9,
          text = "每5秒从上空落下1个火球砸向自身周围500码内的随机敌人位置，对砸落范围内的敌人造成(技攻力*7.5)的伤害和【0.5秒晕眩】。",
          align = 'auto_height',
          w = 120 * 1.875,
          x = 7 * 1.875,
          y = 10 * 1.40625,
        },
      },
    },
    -- on_button_mouse_enter = function (self)
    --   self['外边框']:show()
    -- end,
    -- on_button_mouse_leave = function (self)
    --   self['外边框']:hide()
    -- end,
  }
  table.insert(UI['游戏界面']['选择秘法面板'].list, panel)
end
for i = 1, 6, 1 do
  local index = i - 1
  class.panel:builder {
    parent = UI['游戏界面']['物品面板'],
    x = (12 + 38 * (index % 2)) * 1.875,
    y = (29 + 40.5 * math.floor(index / 2)) * 1.40625,
    w = 35.5 * 1.875,
    h = 35.5 * 1.40625,

  }
end
local atr_l = {
  {
    name = "攻击",
    icon = 'uicustom\\图标攻击.tga',
    show_per = true,
    get_per = function(u)
      return u:get("攻击力%")
    end,
    get_str = function(u)
      return string.format("%s|Cff00FF00 + %s|r",string.conver_number(math.floor(u:get("单位攻击"))), string.conver_number(math.floor(u:get("额外攻击") + u:get("攻击计算"))))
    end,
    on_button_mouse_enter = function(self)
      local hero = game.player.self.hero
      self:only_tip(string.format("攻击力|n当前攻击力为:%s|n普通攻击造成的基础伤害", string.conver_number(hero:get("攻击"))), "top")
    end,
  },
  {
    name = "护甲",
    icon = 'uicustom\\图标护甲.tga',
    show_per = true,
    get_per = function(u)
      return u:get("护甲百分比")
    end,
    get_str = function(u)
      return string.format("%s|Cff00FF00 + %s|r",string.conver_number(math.floor(u:get("单位护甲"))), string.conver_number(math.floor(u:get("额外护甲") + u:get("护甲计算"))))
    end,
    on_button_mouse_enter = function(self)
      local hero = game.player.self.hero
      local def = hero:get("护甲")
      local p = 0
      if def > 0 then
        p = def / (100 + def) * 100
      end
      self:only_tip(string.format("护甲|n当前护甲值为:%s|n减少%d%%受到的伤害", string.conver_number(def), math.floor(p)), "top")
    end,
  },
  {
    name = "移速",
    icon = 'uicustom\\图标速度.tga',
    show_per = true,
    get_per = function(u)
      return u:get("移速百分比")
    end,
    get_str = function(u)
      return string.format("%s", u:get("移速"))
    end,
    on_button_mouse_enter = function(self)
      local hero = game.player.self.hero
      local atk = hero:get("移动速度")
      self:only_tip(string.format("移动速度|n当前移动速度为:%s|n角色的移动速度", string.conver_number(atk)), "top")
    end,
  },

}
-- 左列战斗属性，右列分别展示三维总值及百分比加成。
local function primary_attribute(name,key,description)
  local function percent(u)
    local owner=u:get_owner()
    local state=owner and owner.thief
    if state and state.hero==u then
      local stats=state.stats
      local rate=1+((stats[key..'_percent'] or 0)+(stats.attributes_percent or 0))/100
      if state.auxiliary and state.auxiliary.attributes then rate=rate*1.3 end
      return (rate-1)*100
    end
    return u:get(name..'%')
  end
  return {
    name=name,primary=true,show_per=true,get_per=percent,
    get_str=function(u) return string.conver_number(u:get(name)) end,
    on_button_mouse_enter=function(self)
      local u=game.player.self.selected or game.player.self.hero
      if not u then return end
      self:only_tip(name..'|n当前总值：'..string.conver_number(u:get(name))..
        '|n百分比加成：'..string.conver_number(percent(u))..'%'..
        '|n总值已包含加成。|n'..description,'top')
    end,
  }
end
atr_l={atr_l[1],primary_attribute('力量','strength','每点提供50基础生命、1基础生命回复'),
  atr_l[2],primary_attribute('敏捷','agility','每点提供0.02%攻击速度'),
  atr_l[3],primary_attribute('智力','intelligence','每点提供2基础攻击力')}
for i, value in ipairs(atr_l) do
  local index = #UI['游戏界面']['下控制台']['角色面板'].list
  local panel = (value.primary and class.panel or class.button):builder {
    parent = UI['游戏界面']['下控制台']['角色面板'],
    w = 32,
    h = 32,
    x = (381 + 180 * (index % 2)),
    y = (94 + 55 * (math.floor(index / 2))),
    normal_image = value.icon,
    su_data = value,
    ['属性名'] = {
      type = 'text',
      w = 76, h = 16,
      x = 38,
      y = -3,
      text = "|CffD6BE5C" .. value.name .. ":|r",
      font_size = 8,
    },
    ['百分比文本'] = {
      type = 'text',
      w = 96, h = 16,
      x = 76,
      y = -3,
      text = "|Cff00FF00(90%)|r",
      font_size = 8,
    },
    ['文本'] = {
      type = 'text',
      w = 136, h = 18,
      x = 39,
      y = 22,
      text = "150|Cff00FF00 + 66|r",
      font_size = 8,
    },
    on_button_mouse_enter = value.on_button_mouse_enter
  }
  table.insert(UI['游戏界面']['下控制台']['角色面板'].list, panel)
end
-- 三维共用一个全属性图标，置于右列中间一行左侧。
class.button:builder {
  parent = UI['游戏界面']['下控制台']['角色面板'],
  x = 522, y = 133, w = 64, h = 64,
  normal_image = 'uicustom\\图标三维.tga',
  on_button_mouse_enter = function(self)
    self:only_tip('全属性|n力量、敏捷、智力|n右侧分别显示当前总值及百分比加成。','top')
  end,
}
for i = 1, 12, 1 do
  local index = i - 1
  class.panel:builder {
    parent = UI['游戏界面']['技能面板'],
    --normal_image = 'uicustom\\ui_gezi1.tga',
    x = (41.7 + 46.0 * (index % 4)) * 1.875,
    y = (35.5 + 45.2 * math.floor(index / 4)) * 1.40625,
    w = 38.7 * 1.875,
    h = 38 * 1.40625,

  }
end
UI["主控台"] = class.panel:builder({
  w = 1 * 1.875,
  h = 1 * 1.40625,
  x = 0,
  y = 0,
  parent = game.ui_base_parent.l10,
  ["底板"] = { type = "panel" },
  HUD = {
    type = "panel",
    --normal_image = "UI\\控制台底板\\HUD.tga",
    w = 372,
    h = 63,
    x = 774.0,
    y = 0,
    level = 1
  },
  -- ["主控面板"] = {
  --   type = "panel",
  --   --normal_image = "UI\\控制台底板\\主控台.tga",
  --   w = 971,
  --   h = 275,
  --   x = 200,
  --   y = 805,
  --   level = 1,
  --   _btn1 = {type = "button", w = 289},
  --   _btn2 = {
  --     type = "button",
  --     x = 468,
  --     w = 503
  --   },
  --   set_position = function(self, x, y)
  --     --set_portxy(x + 497 - 200, y + 821 - 805)
  --     set_mapxy(x + 233 - 200, y + 828 - 805)
  --     class.panel.set_position(self, x, y)
  --   end
  -- },
  ["物品栏"] = {
    type = "panel",
    --normal_image = "UI\\控制台底板\\物品栏.tga",
    w = 203 * 1.875,
    h = 278 * 1.40625,
    x = 1171 * 1.875,
    y = 802 * 1.40625,
    level = 1,
    on_set_position = {},

  },
  ["技能栏"] = {
    type = "panel",
    --normal_image = "UI\\控制台底板\\技能栏.tga",
    w = 386 * 0.72 * 1.875,
    h = 279 * 0.76 * 1.40625,
    x = 1374 * 0.72 * 1.875,
    y = 801 * 0.76 * 1.40625,
    level = 2,
    on_set_position = {},
    _btn = { type = "button" },
    set_position = function(self, x, y)
      class.panel.set_position(self, x, y)
      for index, value in ipairs(self.on_set_position) do
        if value.set_position_callback then
          value:set_position_callback(value:get_real_position())
        end
      end
    end
  },

  show = function(self)
    if self.ani_showing then
      return
    end
    if self.ani_timer then
      self.ani_timer:remove()
    end
    local cur = {
      y1 = self.HUD.y,
      y2 = self["主控面板"].y,
      --y3 = self['秘法显示'].y,
      x4 = self["物品栏"].x,
      y4 = self["物品栏"].y,
      y5 = self["技能栏"].y,
      --y6 = self["角色列表框"].y
    }
    local vTween = tween.new(300, cur, {
      y1 = 0,
      y2 = 1080 - self["主控面板"].h,
      --y3 = 850,
      x4 = self["技能栏"].x - self["物品栏"].w,
      y4 = 1080 - self["物品栏"].h,
      y5 = 1080 - self["技能栏"].h,
      --y6 = 0,
    }, tween.easing.outBack)
    self.ani_timer = ui.loop_path("script\\界面\\控制台\\底板.lua:164")(16, function(timer)
      local f = vTween:update(timer.interval or 16)
      self.HUD:set_position(self.HUD.x, cur.y1)
      --self["主控面板"]:set_position(self["主控面板"].x, cur.y2)
      --self["秘法显示"]:set_position(self["秘法显示"].x, cur.y3)
      self["物品栏"]:set_position(cur.x4, cur.y4)
      self["技能栏"]:set_position(self["技能栏"].x, cur.y5)
      --self["角色列表框"]:set_position(self["角色列表框"].x, cur.y6)
      if f then
        timer:remove()
        self.ani_timer = nil
        self.ani_showing = nil
      end
    end)
    self.ani_showing = true
  end,
  hide = function(self)
    if self.ani_hiding then
      return
    end
    if self.ani_timer then
      self.ani_timer:remove()
    end
    local cur = {
      y1 = self.HUD.y,
      y2 = self["主控面板"].y,
      --y3 = self['秘法显示'].y,
      x4 = self["物品栏"].x,
      y4 = self["物品栏"].y,
      y5 = self["技能栏"].y,
      --y6 = self["角色列表框"].y,
    }
    local vTween = tween.new(500, cur, {
      y1 = -self.HUD.h,
      y2 = 1080,
      --y3 = 1080,
      x4 = self["技能栏"].x,
      y4 = 1080,
      y5 = 1080,
      --y6 = 1080,
    }, tween.easing.outQuad)
    self.ani_timer = ui.loop_path("script\\界面\\控制台\\底板.lua:194")(16, function(timer)
      local f = vTween:update(timer.interval or 16)
      self.HUD:set_position(self.HUD.x, cur.y1)
      --self["主控面板"]:set_position(self["主控面板"].x, cur.y2)
      --self["秘法显示"]:set_position(self["秘法显示"].x, cur.y3)
      self["物品栏"]:set_position(cur.x4, cur.y4)
      self["技能栏"]:set_position(self["技能栏"].x, cur.y5)
      --self["角色列表框"]:set_position(self["角色列表框"].x, cur.y6)
      if f then
        timer:remove()
        self.ani_timer = nil
        self.ani_hiding = false
      end
    end)
    self.ani_hiding = true
  end
})
-- 构造顺序和原生绘制优先级均显式高于下控制台的全屏底图。
UI['游戏界面']['上控制台']:set_level(1)
UI['游戏界面']:hide()
ui.register_event({
  on_mouse_down = function()
    local x, y = ui.get_mouse_pos()
    local aid, ord, what = message.common_selector()
    for index, name in ipairs({
      "物品栏",
      "技能栏"
    }) do
      if UI["主控台"][name]:point_in_rect(x, y) and not UI["头像黑底"]:point_in_rect(x, y) and not UI["小地图"]:point_in_rect(x, y) then
        local btn = ui.point_in_native_skill_btn(x, y)
        if btn then
          if ord == 852001 and btn.slot_type == "物品" then
            return
          end
          local u = japi.GetRealSelectUnit() or 0
          u = game.unit.all_units[u]
          if u then
            -- 原生物品没有 Lua 技能对象时，也必须允许原生按钮处理使用/整理。
            if btn.slot_type == '物品' and inventory_slots.handle(u, btn.slot_id) then return end
            local skill
            if btn.get_slot_skill then
              skill = btn:get_slot_skill(u)
            else
              skill = u:find_skill(btn.slot_id, btn.slot_type or u.skill_page or "英雄")
            end
            if not shop_buttons.empty(skill) then
              if is_select_ui() then
                if btn.slot_type == "物品" or btn.type_name == "技能" and btn.slot_id == 4 then
                  return
                end
              else
                return
              end
            elseif shop_buttons.allow_empty_cancel(u,btn,is_select_ui()) then
              return
            end
          end
        end
        ui.block_window_event = true
        return
      end
    end
  end
})
if game.hotfix_loading then
  UI['游戏界面']:show()
end
--local a = 0
--game.loop(0.1*1000,function ()
--  a=a+1
--  if a>100 then
--    a=1
--  end
--  UI['游戏界面']['镇魂炼化面板']:set_point(a)
--end)
local tie = {
  0, 0, 0
}
local tie2 = {
  7, 50, 0
}
game.loop_path("界面\\控制台\\底板.lua:4198")(1 * 1000, function(tu)
  tie[3] = tie[3] + 1
  if tie[3] == 60 then
    tie[2] = tie[2] + 1
    tie[3] = 0
  end
  if tie[2] == 60 then
    tie[1] = tie[1] + 1
    tie[2] = 0
  end
  if tie[1] == tie2[1] and tie[2] == tie2[2] and tie[3] == tie2[3] then
    game.player.self:sendMsg("您已达到单局游戏时间上限,10秒后退出游戏")
    game.wait(10 * 1000, function()
      EndGame(true)
    end)
    tu:remove()
    UI['游戏界面']:hide()
  end
end)

local portrait_panel = UI["游戏界面"]["下控制台"]["肖像面板"]
local portrait_padding = 6 -- 肖像按背景框的内侧尺寸显示，避免人物盖住边框
local w7, h7 = portrait_panel.w - portrait_padding * 2, portrait_panel.h - portrait_padding * 2
local x7, y7 = portrait_panel.x + portrait_padding, portrait_panel.y + portrait_padding
UI["头像黑底"] = UI["头像黑底"] or class.texture:builder({
  x = x7,
  y = y7,
  w = w7,
  h = h7,
  parent_id = UI["底板"],
  normal_image = "core\\黑.blp",
  level = 0,
  is_show = false,
  destroy = function()
  end
})
local port = japi.FrameGetPortrait()
UI["头像黑底"]:set_control_size(w7, h7)
if not game.hotfix_loading then
  local temp = class.model:builder({
    parent_id = UI["底板"],
    x = x7 - 2,
    y = y7 - 70 + h7 + 38,
    w = 32,
    h = 32,
    model = "core\\_model_backdrop.mdx",
    scale_x = w7 / 100,
    scale_y = h7 / 100,
    destroy = function()
    end
  })
  temp:set_color(83886079)
  japi.DzFrameSetParent(port, temp._id)
end
local width, height = converScreenSize(w7, h7)
japi.FrameClearAllPoints(port)
japi.FrameSetSize(port, width, height)
local set_portxy = function(x, y)
  local ax = x / 1920 * 0.8
  local ay = (1080 - y - h7) / 1080 * 0.6
  local bx = (x + w7) / 1920 * 0.8
  local by = (1080 - y) / 1080 * 0.6
  japi.FrameSetPoint(port, 6, game_ui, 6, ax, ay)
  japi.FrameSetPoint(port, 2, game_ui, 6, bx, by)
  UI["头像黑底"]:set_position(x, y)
end
set_portxy(x7, y7)


local naive_menu = {
  ["任务按钮"] = japi.SimpleFrameFindByName("UpperButtonBarQuestsButton", 0),
  ["菜单按钮"] = japi.SimpleFrameFindByName("UpperButtonBarMenuButton", 0),
  ["盟友按钮"] = japi.SimpleFrameFindByName("UpperButtonBarAlliesButton", 0),
  ["聊天按钮"] = japi.SimpleFrameFindByName("UpperButtonBarChatButton", 0)
}
japi.FrameClearAllPoints(naive_menu["任务按钮"])
japi.FrameClearAllPoints(naive_menu["菜单按钮"])
japi.FrameClearAllPoints(naive_menu["盟友按钮"])
japi.FrameClearAllPoints(naive_menu["聊天按钮"])
-- japi.FrameSetPoint(naive_menu["任务按钮"], 0, game_ui, 0, (UI["主控台"].HUD.x - 700) / 1080 * 0.8, -3 / 1080 * 0.6)
-- japi.FrameSetSize(naive_menu["任务按钮"], 0.07083333333333335, 0.023333333333333334)
-- japi.FrameShow(naive_menu["任务按钮"], false)
japi.FrameSetPoint(naive_menu["菜单按钮"], 0, game_ui, 0, (UI["主控台"].HUD.x - 420) / 1080 * 0.8, -10 / 1080 * 0.6)
-- japi.FrameSetSize(naive_menu["菜单按钮"], 0.07083333333333335, 0.023333333333333334)
-- local x = UI['游戏界面']['上控制台']['菜单'].x
-- local y = UI['游戏界面']['上控制台']['菜单'].y
local w7 = UI['游戏界面']['上控制台']['菜单'].w * 0.8
local h7 = UI['游戏界面']['上控制台']['菜单'].h * 0.8
-- local ax = x / 1920 * 0.8
--   local ay = (1080 - y - h7) / 1080 * 0.6
--   local bx = (x + w7) / 1920 * 0.8
--   local by = (1080 - y) / 1080 * 0.6
  local width, height = converScreenSize(w7, h7)
japi.FrameSetSize(naive_menu["菜单按钮"], width, height)
--   japi.FrameSetPoint(naive_menu["菜单按钮"], 6, game_ui, 6, ax, ay)
--   japi.FrameSetPoint(naive_menu["菜单按钮"], 2, game_ui, 6, bx, by)


-- japi.FrameSetPoint(naive_menu["聊天按钮"], 0, game_ui, 0, (UI["主控台"].HUD.x - 350) / 1080 * 0.8, -3 / 1080 * 0.6)
-- japi.FrameSetSize(naive_menu["聊天按钮"], 0.07083333333333335, 0.023333333333333334)
--japi.FrameSetPoint(naive_menu["聊天按钮"], 0, game_ui, 0, (UI["主控台"].HUD.x - 175) / 1080 * 0.8, -3 / 1080 * 0.6)
--japi.FrameSetSize(naive_menu["聊天按钮"], 0.07083333333333335, 0.023333333333333334)
