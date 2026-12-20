
require("ui.base.controls.class")
require("ui.base.controls.panel")
local edit_fpf = [[
    Frame "EDITBOX" "edit%d" {
        EditTextFrame "edit_text%d",
        Frame "TEXT" "edit_text%d" {
            LayerStyle "IGNORETRACKEVENTS",
            FrameFont "resource\\fonts.ttf", %f, "", 
        }
    }
]]
local edit_map = {}
local load_edit = function(fpf, size)
  if edit_map[size] ~= nil then
    return
  end
  size = math.modf(size)
  edit_map[size] = 1
  local data = string.format(fpf, size, size, size, size / 1000)
  load_fdf(data)
end
class.edit = extends(class.panel)({
  _type = "edit",
  _base = "EDITBOX",
  edit_map = {},
  font_size = 18,
  font_path = "resource\\fonts.ttf",
  text = "edit",
  build = function(self)
    if self.parent then
      if self.pw then
        self.w = self.parent.w * self.pw
      end
      if self.ph then
        self.h = self.parent.h * self.ph
      end
      if self.px then
        self.x = self.parent.w * self.px
      end
      if self.py then
        self.y = self.parent.h * self.py
      end
    end
    self.pw, self.ph, self.px, self.py = nil, nil, nil, nil
    local panel = class.panel:builder({
      _type = self._panel_type,
      parent_id = self.parent_id,
      parent = self.parent,
      w = self.w,
      h = self.h,
      is_scroll_static = self.is_scroll_static,
      _backdrop_panel = true
    })
    if panel == nil then
      log.error("文本框背景创建失败")
      return
    end
    panel._control = self
    self._panel = panel
    self._panel.is_scroll_static = self.is_scroll_static
    load_edit(edit_fpf, self.font_size)
    self._type = string.format("%s%d", self._type, self.font_size)
    self._id = japi.CreateFrameByTagName(self._base, self._name, panel._id, self._type, 0)
    if self._id == nil or self._id == 0 then
      panel:destroy()
      class.ui_base.destroy(self)
      log.error("创建文本框失败")
      return
    end
    japi.RegisterFrameEvent(self._id)
    self.edit_map[self._id] = self
    self:reset()
    return self
  end,
  reset = function(self)
    self:init()
    self:apply_font()
    self:set_text(self.text)
  end,
  apply_font = function(self)
    if japi.DzFrameSetFont then
      japi.DzFrameSetFont(self._id, self.font_path, self.font_size / 1000, 0)
    else
      japi.FrameSetTextFont(self._id, self.font_path, self.font_size / 1000)
    end
  end,
  rebuild = function(self)
    if not self._id then
      log.error("rebuild失败,控件已经被销毁")
      return false
    end
    self._panel.parent_id = self.parent_id
    if not self._panel:rebuild() then
      log.error("rebuild失败,_panel重建失败")
      return false
    end
    local old_id = self._id
    self._rebuild_num = (self._rebuild_num or 0) + 1
    self._id = japi.CreateFrameByTagName(self._base, self._name .. "_rebuild_" .. self._rebuild_num, self._panel._id, self._type, 0)
    if self._id == nil or self._id == 0 then
      class.ui_base.destroy(self)
      log.error("rebuild创建背景失败")
      self._id = old_id
      return false
    end
    japi.RegisterFrameEvent(self._id)
    self.edit_map[self._id] = self
    self:init()
    self:apply_font()
    self:set_text(self.text)
    local list = {}
    for index, child in ipairs(self.children) do
      if not child._backdrop_panel then
        if child.rebuild then
          table.insert(list, child)
        else
          log.error("子控件没有rebuild方法", child.type or child._type)
        end
      end
    end
    table.sort(list, function(a, b)
      aa = a.level or -1
      bb = b.level or -1
      if aa == bb then
        return a._index < b._index
      end
      return aa < bb
    end)
    for index, child in ipairs(list) do
      if not rawget(child, "parent_id") or rawget(child, "parent_id") == old_id then
        child.parent_id = self._id
      end
      child:rebuild()
    end
    self.edit_map[old_id] = nil
    japi.DestroyFrame(old_id)
    return true
  end,
  new = function(parent, text, x, y, width, height, font_size)
    local control = class.edit:builder({
      parent = parent,
      text = text,
      x = x,
      y = y,
      w = width,
      h = height,
      font_size = font_size or 16
    })
    return control
  end,
  destroy = function(self)
    if self._id == nil or self._id == 0 then
      return
    end
    self._panel:destroy()
    self.edit_map[self._id] = nil
    class.ui_base.destroy(self)
  end,
  set_text = function(self, text)
    self.text = text
    japi.FrameSetText(self._id, text)
  end,
  get_text = function(self)
    return japi.FrameGetText(self._id)
  end,
  set_focus = function(self, is_enable)
    if is_enable then
      japi.SetEditFocus(self._id)
      japi.SendMessage(519, 0, 0)
      japi.SendMessage(520, 0, 0)
      japi.FrameSetFocus(self._id, is_enable)
      for i = 1, self:get_text():len() do
        japi.SendMessage(256, KEY.RIGHT, 0)
        japi.SendMessage(257, KEY.RIGHT, 1)
      end
    else
      japi.FrameSetFocus(self._id, is_enable)
    end
  end,
  set_control_size = function(self, width, height)
    class.ui_base.set_control_size(self, width, height)
    self._panel:set_control_size(width, height)
  end,
  set_position = function(self, x, y)
    class.ui_base.set_position(self, x, y)
    self._panel:set_position(x, y)
  end,
  set_level = function(self, level)
    class.panel.set_level(self, level)
    self._panel:set_level(level)
  end,
  __tostring = function(self)
    local str = string.format("文本框 %d", self._id or 0)
    return str
  end
})
