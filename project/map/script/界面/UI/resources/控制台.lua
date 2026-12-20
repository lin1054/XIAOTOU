
local width = 44
local sw = 23.5
return {
  ["头像图标背板"] = {
    type = "panel",
    w = 346,
    h = 56,
    normal_image = "UI\\panel\\主界面\\图标底板.tga",
    ["通行证"] = {
      type = "button",
      x = 6 / ui.scalew,
      y = -21 / ui.scaleh,
      w = 68,
      h = 72,
      normal_image = "UI\\panel\\主界面\\通行证.tga",
      has_highlight = true,
      on_button_clicked = function(self)
        game.sound.async("UI点击")
        if not UI["通行证面板"] then
          game.player.self:show_simple_message("尚未开启,敬请期待")
          return
        end
        if UI["通行证面板"].is_show then
          UI["通行证面板"]:hide()
        else
          UI["通行证面板"]:show()
        end
      end
    },
    ["公告"] = {
      type = "button",
      x = 84 / ui.scalew,
      y = -21 / ui.scaleh,
      w = 68,
      h = 72,
      normal_image = "UI\\panel\\主界面\\公告.tga",
      has_highlight = true,
      on_button_clicked = function(self)
        game.sound.async("UI点击")
        if not UI["公告面板"] then
          return
        end
        if UI["公告面板"].is_show then
          UI["公告面板"]:hide()
        else
          UI["公告面板"]:show()
        end
      end
    },
    ["存档"] = {
      type = "button",
      x = 162 / ui.scalew,
      y = -21 / ui.scaleh,
      w = 68,
      h = 72,
      normal_image = "UI\\panel\\主界面\\存档.tga",
      has_highlight = true,
      on_button_clicked = function(self)
        game.sound.async("UI点击")
        if not UI["图鉴面板"] then
          return
        end
        if UI["图鉴面板"].is_show then
          UI["图鉴面板"]:hide()
        else
          UI["图鉴面板"]:show()
        end
      end
    },
    ["成就"] = {
      type = "button",
      x = 240 / ui.scalew,
      y = -21 / ui.scaleh,
      w = 68,
      h = 72,
      normal_image = "UI\\panel\\主界面\\成就.tga",
      has_highlight = true,
      on_button_clicked = function(self)
        game.sound.async("UI点击")
        if not UI["成就面板"] then
          return
        end
        if UI["成就面板"].is_show then
          UI["成就面板"]:hide()
        else
          UI["成就面板"]:show()
        end
      end
    }
  },
  ["战斗力"] = {
    type = "texture",
    x = 0,
    y = 773,
    w = 298,
    h = 82,
    normal_image = "UI\\panel\\控制台\\战斗力.tga",
    num1 = {
      type = "texture",
      px = (101 + sw * 0) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num2 = {
      type = "texture",
      px = (101 + sw * 1) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num3 = {
      type = "texture",
      px = (101 + sw * 2) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num4 = {
      type = "texture",
      px = (101 + sw * 3) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num5 = {
      type = "texture",
      px = (101 + sw * 4) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num6 = {
      type = "texture",
      px = (101 + sw * 5) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num7 = {
      type = "texture",
      px = (101 + sw * 6) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num8 = {
      type = "texture",
      px = (101 + sw * 7) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num9 = {
      type = "texture",
      px = (101 + sw * 8) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    },
    num10 = {
      type = "texture",
      px = (101 + sw * 9) / 298,
      py = 0.24390243902439024,
      w = width,
      h = 44
    }
  },
  ["游戏等级"] = {
    type = "texture",
    w = 201,
    h = 24,
    normal_image = "UI\\panel\\控制台\\游戏等级.tga",
    text = {
      type = "text",
      text = "888",
      align = "left",
      font_size = 11,
      x = 140.7,
      y = 4,
      w = 74.37,
      h = 20.4,
      color = 4294959560,
      _dont_resize_scale = true
    },
    _dont_resize_scale = true
  },
  ["游戏等级1"] = {
    type = "texture",
    w = 7,
    h = 20,
    normal_image = "UI\\panel\\控制台\\1.tga"
  },
  ["游戏等级2"] = {
    type = "texture",
    w = 14,
    h = 20,
    normal_image = "UI\\panel\\控制台\\2.tga"
  },
  ["游戏等级3"] = {
    type = "texture",
    w = 13,
    h = 20,
    normal_image = "UI\\panel\\控制台\\3.tga"
  },
  ["游戏等级4"] = {
    type = "texture",
    w = 15,
    h = 20,
    normal_image = "UI\\panel\\控制台\\4.tga"
  },
  ["游戏等级5"] = {
    type = "texture",
    w = 14,
    h = 20,
    normal_image = "UI\\panel\\控制台\\5.tga"
  },
  ["游戏等级6"] = {
    type = "texture",
    w = 12,
    h = 20,
    normal_image = "UI\\panel\\控制台\\6.tga"
  },
  ["游戏等级7"] = {
    type = "texture",
    w = 13,
    h = 20,
    normal_image = "UI\\panel\\控制台\\7.tga"
  },
  ["游戏等级8"] = {
    type = "texture",
    w = 12,
    h = 20,
    normal_image = "UI\\panel\\控制台\\8.tga"
  },
  ["游戏等级9"] = {
    type = "texture",
    w = 12,
    h = 20,
    normal_image = "UI\\panel\\控制台\\9.tga"
  },
  ["游戏等级0"] = {
    type = "texture",
    w = 12,
    h = 20,
    normal_image = "UI\\panel\\控制台\\0.tga"
  },
  ["控制台遮罩"] = {
    type = "texture",
    x = 712,
    y = 809,
    w = 517,
    h = 271,
    _dont_resize_scale = true,
    normal_image = "UI\\Console\\Human\\console_mask.tga"
  },
  ["控制台血量遮罩"] = {
    type = "texture",
    x = 505,
    y = 1022,
    w = 216,
    h = 58,
    _dont_resize_scale = true,
    normal_image = "UI\\Console\\Human\\console_mask2.tga"
  },
  ["单位面板"] = {
    type = "panel",
    x = 10,
    y = 25,
    w = 480,
    h = 234,
    _dont_resize_scale = true
  },
  ["怒气条"] = {
    type = "panel",
    _dont_resize_scale = true,
    y = -15,
    h = 40,
    x = -48,
    w = 460,
    normal_image = "UI\\panel\\控制台\\UI_Bar_nuqi.tga",
    text = {
      level = 2,
      type = "text",
      text = "这里是怒气条",
      align = "center",
      font_size_auto = 10,
      x = 194,
      y = 9,
      w = 192,
      h = 17,
      _dont_resize_scale = true
    },
    bar = {
      level = 1,
      type = "button",
      normal_image = "",
      x = 195,
      w = 192,
      h = 40,
      _dont_resize_scale = true,
      bg = {
        _dont_resize_scale = true,
        type = "texture",
        y = 9,
        w = 192,
        h = 17,
        normal_image = "UI\\panel\\控制台\\UI_Bar_nuqi_xuetiao.tga"
      }
    }
  },
  ["单位名称"] = {
    type = "text",
    _dont_resize_scale = true,
    y = 40,
    h = 30,
    text = "单位名称要凑足十一个字",
    align = "center",
    font_size_auto = 14,
    shadow = true
  },
  ["经验条"] = {
    type = "button",
    _dont_resize_scale = true,
    y = 70,
    h = 44,
    x = 60,
    w = 361,
    normal_image = "UI\\控制台底板\\经验底.tga",
    hover_image = "UI\\控制台底板\\经验底亮.tga",
    text = {
      level = 2,
      type = "text",
      text = "这里是经验条",
      align = "center",
      font_size_auto = 10,
      _dont_resize_scale = true,
      shadow = true
    },
    bar = {
      level = 1,
      type = "panel",
      normal_image = "",
      x = 14,
      y = 15,
      w = 336,
      h = 17,
      _dont_resize_scale = true,
      bg = {
        type = "texture",
        w = 336,
        h = 17,
        normal_image = "UI\\控制台底板\\经验条.tga",
        image_n = "UI\\控制台底板\\经验条.tga",
        image_f = "UI\\控制台底板\\经验条满.tga",
        _dont_resize_scale = true
      }
    }
  },
  ["攻击图标"] = {
    type = "button",
    w = 39,
    h = 38,
    x = 150,
    y = 114,
    normal_image = "UI\\控制台底板\\攻击.tga",
    normal_image_p = "UI\\控制台底板\\攻击.tga",
    normal_image_m = "UI\\控制台底板\\魔法.tga"
  },
  ["防御图标"] = {
    type = "button",
    w = 39,
    h = 38,
    x = 50,
    y = 196,
    normal_image = "UI\\控制台底板\\防御.tga"
  },
  ["攻击文本"] = {
    type = "text",
    w = 64,
    h = 38,
    px = 1.22,
    y = 0,
    text = "|cff90b6c0攻击:|r|cff5ef837↑9999%|r",
    align = "left",
    font_size_auto = 10
  },
  ["攻击数值"] = {
    type = "label",
    w = 64,
    h = 38,
    px = 1.22,
    y = 18,
    text = "9999万+|cff5ef8379999万|r",
    align = "left",
    font_size_auto = 10
  },
  ["护甲文本"] = {
    type = "text",
    w = 64,
    h = 18,
    px = 1.22,
    y = -12 + 12,
    text = "|cffe6be0d护甲:|r|cff5ef837↑9999%|r",
    align = "left",
    font_size_auto = 10
  },
  ["护甲数值"] = {
    type = "label",
    w = 64,
    h = 18,
    px = 1.22,
    y = 18,
    text = "9999万+|cff5ef8379999万|r",
    align = "left",
    font_size_auto = 10
  },
  ["魔抗文本"] = {
    type = "text",
    w = 64,
    h = 18,
    px = 1.22,
    y = 24,
    text = "|cffe6be0d魔抗:|r|cff5ef837↑9999%|r",
    align = "left",
    font_size_auto = 10
  },
  ["魔抗数值"] = {
    type = "label",
    w = 64,
    h = 18,
    px = 1.22,
    y = 42,
    text = "9999万+|cff5ef8379999万|r",
    align = "left",
    font_size_auto = 10
  },
  ["主属性图标"] = {
    type = "button",
    w = 64,
    h = 64,
    x = 250,
    y = 154,
    normal_image = "",
    ["力量"] = "UI\\控制台底板\\力量.tga",
    ["敏捷"] = "UI\\控制台底板\\敏捷.tga",
    ["智力"] = "UI\\控制台底板\\智力.tga"
  },
  ["力量文本"] = {
    type = "text",
    w = 64,
    h = 20,
    px = 1.22,
    y = -30,
    text = "|cffe6be0d力量:|r|cff5ef837↑9999%|r",
    align = "left",
    font_size_auto = 10
  },
  ["力量数值"] = {
    type = "label",
    w = 64,
    h = 20,
    px = 1.22,
    y = -10,
    text = "9999万+|cff5ef8379999万|r",
    align = "left",
    font_size_auto = 10
  },
  ["敏捷文本"] = {
    type = "text",
    w = 64,
    h = 20,
    px = 1.22,
    y = 12,
    text = "|cffe6be0d敏捷:|r|cff5ef837↑9999%|r",
    align = "left",
    font_size_auto = 10
  },
  ["敏捷数值"] = {
    type = "label",
    w = 64,
    h = 20,
    px = 1.22,
    y = 32,
    text = "9999万+|cff5ef8379999万|r",
    align = "left",
    font_size_auto = 10
  },
  ["智力文本"] = {
    type = "text",
    w = 64,
    h = 20,
    px = 1.22,
    y = 54,
    text = "|cffe6be0d智力:|r|cff5ef837↑9999%|r",
    align = "left",
    font_size_auto = 10
  },
  ["智力数值"] = {
    type = "label",
    w = 64,
    h = 20,
    px = 1.22,
    y = 74,
    text = "9999万+|cff5ef8379999万|r",
    align = "left",
    font_size_auto = 10
  },
  ["血条"] = {
    type = "button",
    w = 162,
    h = 26,
    _dont_resize_scale = true,
    bar1 = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\控制台底板\\绿条.tga"
      },
      level = 3
    },
    bar2 = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\控制台底板\\白条.tga"
      },
      level = 2,
      is_show = false
    },
    bar3 = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\控制台底板\\红条.tga"
      },
      level = 1
    },
    value = {
      level = 4,
      y = 0,
      type = "text",
      text = "9999万/9999万",
      align = "center",
      font_size_auto = 11,
      shadow = true,
      color = color(255, 255, 255)
    }
  },
  ["蓝条"] = {
    type = "button",
    w = 162,
    h = 26,
    _dont_resize_scale = true,
    mana_bar = {
      type = "panel",
      texture = {
        type = "texture",
        normal_image = "UI\\控制台底板\\血条.tga"
      },
      level = 1
    },
    value = {
      level = 4,
      y = 0,
      type = "text",
      text = "9999万/9999万",
      align = "center",
      font_size_auto = 11,
      shadow = true,
      color = color(255, 255, 255)
    }
  }
}
