
local width = 320
local h = 42
return {
  ["选项模板"] = {
    w = 146,
    h = 38,
    x = 1920 - 146 / ui.scalew * 0.41,
    tx = 1920 - 146 / ui.scalew * 0.82,
    ox = 1920 - 146 / ui.scalew * 0.41,
    normal_image = "UI\\控制台底板\\悬浮按钮开关.tga",
    _enable_param = {
      "UI\\控制台底板\\悬浮按钮开关-禁用.tga"
    },
    alpha = 0.7,
    text = {
      px = 0.27,
      py = 0.2631578947368421,
      w = 96,
      h = 20,
      type = "text",
      text = "按钮文本",
      align = "left",
      font_size_auto = 11,
      color = 4292463776,
      level = 1,
      shadow = true,
      alpha = 0.7
    },
    high_light = {
      px = 0.12,
      py = 0.2894736842105263,
      w = 13,
      h = 14,
      type = "texture",
      normal_image = "UI\\控制台底板\\悬浮按钮高亮选择.tga",
      is_show = false,
      level = 3
    },
    checked = {
      px = 0.1,
      py = 0.2894736842105263,
      w = 18,
      h = 18,
      type = "texture",
      normal_image = "UI\\控制台底板\\悬浮开关选择.tga",
      is_show = false,
      level = 2
    }
  },
  ["回城按钮"] = {
    w = 106,
    h = 39,
    normal_image = "UI\\控制台底板\\快捷按钮\\f2回城暗.tga",
    hover_image = "UI\\控制台底板\\快捷按钮\\f2回城.tga",
    message_stop = true,
    has_highlight = true
  },
  ["练功房按钮"] = {
    w = 106,
    h = 39,
    normal_image = "UI\\控制台底板\\快捷按钮\\f3练功房暗.tga",
    hover_image = "UI\\控制台底板\\快捷按钮\\f3练功房亮.tga",
    message_stop = true,
    has_highlight = true
  },
  ["吞噬按钮"] = {
    w = 106,
    h = 39,
    normal_image = "UI\\控制台底板\\快捷按钮\\f4吞噬暗.tga",
    hover_image = "UI\\控制台底板\\快捷按钮\\f4吞噬亮.tga",
    message_stop = true,
    has_highlight = true
  },
  ["宝物按钮"] = {
    w = 106,
    h = 39,
    normal_image = "UI\\控制台底板\\快捷按钮\\魔女圣器.tga",
    hover_image = "UI\\控制台底板\\快捷按钮\\魔女圣器亮.tga",
    message_stop = true,
    has_highlight = true
  },
  ["属性按钮"] = {
    w = 106,
    h = 39,
    normal_image = "UI\\控制台底板\\快捷按钮\\TAB属性.tga",
    hover_image = "UI\\控制台底板\\快捷按钮\\TAB属性亮.tga",
    message_stop = true,
    has_highlight = true
  }
}
