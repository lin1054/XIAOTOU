
return {
  ["背景"] = {
    x = 1080,
    y = 2,
    w = 613,
    h = 30,
    _dont_resize_scale = true,
    message_stop = true,
    warn_area = {
      type = "texture",
      px = 1,
      w = 50,
      _dont_resize_scale = true
    }
  },
  ["标签"] = {
    type = "resource_label",
    _dont_resize_scale = true,
    resource_type = "金币",
    w = 30,
    h = 40,
    normal_image = "UI\\控制台\\UI_游戏界面_资源背景栏.blp"
  },
  ["其他资源"] = {
    type = "button",
    y = -3,
    x = 613 - 64 / ui.scalew,
    w = 64,
    h = 33,
    normal_image = "UI\\panel\\资源栏\\其他资源.tga"
  }
}
