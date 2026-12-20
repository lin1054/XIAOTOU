
local mt = game.buff["免死"]

function mt:on_add()
  self.target:add_restriction("免死")
  game.instance:event_notify("UI飘字", {
    type = "上浮文本",
    text = "|cffe7ff91+获得免死效果",
    point = self.target:get_point(),
    size = 2
  })
end

function mt:on_remove()
  self.target:remove_restriction("免死")
  game.instance:event_notify("UI飘字", {
    type = "上浮文本",
    text = "|cff979797-失去免死效果",
    point = self.target:get_point(),
    size = 2
  })
end

mt.on_cover = game.BUFF.TIME_COVER
