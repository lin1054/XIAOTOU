
require("ui.base.controls.class")
require("ui.base.controls.panel")
local font = [[
    Frame "TEXT" "text%d" {
        LayerStyle "IGNORETRACKEVENTS",
        FrameFont "resource\\fonts.ttf", %s, "", 
        FontHighlightColor 1.0 1.0 1.0 1.0,
        FontDisabledColor 0.2 0.2 0.2 1.0,
        //FontShadowColor 0.0 0.0 0.0 0.9,	
        //FontShadowOffset 0.001 -0.001,	
    }
]]
local font_shadow = [[
    Frame "TEXT" "text_shadow%d" {
        LayerStyle "IGNORETRACKEVENTS",
        FrameFont "resource\\fonts.ttf", %s, "", 
        FontHighlightColor 1.0 1.0 1.0 1.0,
        FontDisabledColor 0.2 0.2 0.2 1.0,
        FontShadowColor 0.0 0.0 0.0 0.9,	
        FontShadowOffset 0.00075 -0.00075,	
    }
]]
local font_title = [[
    Frame "TEXT" "text_title%d" {
        LayerStyle "IGNORETRACKEVENTS",
        FrameFont "resource\\fonts.ttf", %s, "", 
        FontHighlightColor 0.87 0.89 1.0 1.0,
        FontDisabledColor 0.2 0.2 0.2 1.0,
        FontShadowColor 0.0 0.17 0.44 1.0,	
        FontShadowOffset 0.0010 -0.0006,	
    }
]]
local font_map = {}
local font_map_shadow = {}
local font_map_title = {}
local load_font = function(font, size)
  size = math.floor(0.5 + size)
  if font_map[size] ~= nil then
    return
  end
  size = math.modf(size)
  font_map[size] = 1
  local data = string.format(font, size, size / 1000)
  load_fdf(data)
end
local load_font_shadow = function(font, size)
  size = math.floor(0.5 + size)
  if font_map_shadow[size] ~= nil then
    return
  end
  size = math.modf(size)
  font_map_shadow[size] = 1
  local data = string.format(font_shadow, size, size / 1000)
  load_fdf(data)
end
local load_font_title = function(font, size)
  size = math.floor(0.5 + size)
  if font_map_title[size] ~= nil then
    return
  end
  size = math.modf(size)
  font_map_title[size] = 1
  local data = string.format(font_title, size, size / 1000)
  load_fdf(data)
end
class.text = extends(class.panel)({
  _type = "text",
  _base = "TEXT",
  text = "",
  align = 0,
  font_size = 16,
  font_path = "resource\\fonts.ttf",
  normal_image = "",
  color = nil,
  shadow = false,
  text_map = {},
  align_map = {
    auto_newline = -1,
    auto_size = -2,
    auto_width = -3,
    auto_height = -4,
    topleft = 0,
    top = 1,
    topright = 2,
    left = 3,
    center = 4,
    right = 5,
    bottomleft = 6,
    bottom = 7,
    bottomright = 8,
    TEXT_lefttop = 11,
    TEXT_top = 17,
    TEXT_righttop = 37,
    TEXT_center = 18,
    TEXT_left = 10,
    TEXT_right = 34,
    TEXT_leftbottom = 12,
    TEXT_bottom = 20,
    TEXT_rightbottom = 36
  },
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
    self.align = class.text.align_map[self.align or ""] or self.align or 0
    if self.font_size_auto then
      self.font_size = self.font_size_auto / ui.scaleh
    end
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
      print("文字背景创建失败")
      return
    end
    panel._control = self
    self._panel = panel
    self._panel.is_scroll_static = self.is_scroll_static
    if self.font_size == nil then
      self.font_size = 16
    end
    if type(self.font_size) == "boolean" then
      self._type = "old_text"
    elseif not self.shadow and not self.title_font then
      load_font(font, self.font_size)
      self._type = string.format("%s%d", self._type, math.floor(0.5 + self.font_size))
    elseif self.title_font then
      load_font_title(font, self.font_size)
      self._type = string.format("%s_title%d", self._type, math.floor(0.5 + self.font_size))
    elseif self.shadow then
      load_font_shadow(font, self.font_size)
      self._type = string.format("%s_shadow%d", self._type, math.floor(0.5 + self.font_size))
    end
    self._id = japi.CreateFrameByTagName(self._base, self._name, panel._id, self._type, math.max(0, self.align))
    if self._id == nil or self._id == 0 then
      panel:destroy()
      class.ui_base.destroy(self)
      print("创建文字失败")
      return
    end
    self.text_map[self._id] = self
    self:reset()
    return self
  end,
  reset = function(self)
    if rawget(self, "normal_image") then
      self._panel:set_normal_image(self.normal_image)
    end
    self:init()
    if type(self.font_size) == "number" then
      self:set_font_size(self.font_size, self.font_path)
    end
    self:set_text(self.text)
    if self.color then
      self:set_color(self.color)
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
    self._id = japi.CreateFrameByTagName(self._base, self._name .. "_rebuild_" .. self._rebuild_num, self._panel._id, self._type, math.max(0, self.align))
    if self._id == nil or self._id == 0 then
      class.ui_base.destroy(self)
      log.error("rebuild创建背景失败")
      self._id = old_id
      return false
    end
    self.text_map[self._id] = self
    self:init()
    if type(self.font_size) == "number" then
      self:set_font_size(self.font_size, self.font_path)
    end
    if self._showing_text then
      japi.FrameSetText(self._id, self._showing_text)
    end
    if self.color then
      self:set_color(self.color)
    end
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
    self.text_map[old_id] = nil
    japi.DestroyFrame(old_id)
    return true
  end,
  new = function(parent, text, x, y, width, height, font_size, align, shadow)
    local control = class.text:builder({
      parent = parent,
      text = text,
      x = x,
      y = y,
      w = width,
      h = height,
      font_size = font_size,
      align = align,
      shadow = shadow
    })
    return control
  end,
  destroy = function(self)
    if self._id == nil or self._id == 0 then
      return self._id
    end
    self._panel:destroy()
    self.text_map[self._id] = nil
    class.ui_base.destroy(self)
  end,
  show = function(self)
    self._panel:show()
    class.ui_base.show(self)
  end,
  hide = function(self)
    self._panel:hide()
    class.ui_base.hide(self)
  end,
  get_width = function(self)
    return japi.FrameGetTextWidth(self._id) / 0.8 * 1920
  end,
  get_height = function(self)
    return japi.FrameGetTextHeight(self._id) / 0.6 * 1080
  end,
  set_align = function(self, align)
    self.align = class.text.align_map[align or ""] or align or 0
    if not self._id then
      return
    end
    japi.DzFrameSetTextAlignment(self._id, self.align)
  end,
  set_text = function(self, text, auto_refresh)
    if text == "" then
      text = " "
    end
    if text and self.auto_refresh_timer then
      self.auto_refresh_timer:remove()
      self.auto_refresh_timer = nil
    end
    text = text or self.text
    self.text = text
    if type(self.text) == "function" then
      local t
      text, t = self.text(self)
      if t then
        auto_refresh = t
      end
      if auto_refresh and not self.auto_refresh_timer then
        self.auto_refresh_timer = ui.loop_path("script\\ui\\base\\controls\\text.lua:352")(auto_refresh, function(timer)
          if game.GetFps() > game.config["低帧率阈值"] then
            timer.timeout = math.floor(0.5 + auto_refresh)
          else
            timer.timeout = math.floor(0.5 + auto_refresh * 3)
          end
          if not self.is_show then
            return
          end
          if not self._id then
            timer:remove()
            self.auto_refresh_timer = nil
            return
          end
          self:set_text()
        end)
      end
    end
    if self._showing_text == text then
      return
    end
    if self.extra_line then
      text = text .. string.rep("|n ", tonumber(self.extra_line) or 1)
    end
    self._showing_text = text
    if self._id then
      japi.FrameSetText(self._id, text)
    end
    if self.align < -1 then
      local _id = self._panel._id
      local width = self:get_width() + self.x + 8
      local height = self:get_height() + self.y + 6
      if self.align == -3 then
        height = self.h
        if 0 < height then
          self:set_height(height - self.font_size * 2)
        end
      elseif self.align == -4 then
        width = self.w
        if 0 < width then
          self:set_width(width - self.font_size * 2)
        end
      end
      width = width + (self.ext_w or 0)
      height = height + (self.ext_h or 0)
      if 0 < width and 0 < height then
        self:set_control_size(width, height)
        if self.parent and not self.dont_resize_parent then
          self.parent:set_control_size(width, height)
        end
      end
    elseif self.normal_image ~= "core\\Transparent.blp" then
    end
  end,
  get_text = function(self)
    if not self._id then
      return self.text or ""
    end
    return japi.FrameGetText(self._id)
  end,
  set_spacing = function(self, spacing)
    if not self._id then
      return
    end
    japi.FrameSetTextFontSpacing(self._id, spacing)
  end,
  set_size = function(self, size, path, flag)
    local real_size = size * self.font_size * (self.relative_size or 1) * (self.default_size or 1)
    self.size = size
    path = path or self.font_path or "resource\\fonts.ttf"
    if self._real_size == real_size and self.path == path then
      return
    end
    self._real_size = real_size
    self.font_path = path
    if not self._id then
      return
    end
    if japi.DzFrameSetFont then
      japi.DzFrameSetFont(self._id, path, real_size / 1000, flag or 1)
    else
      japi.FrameSetTextFont(self._id, path, math.floor(0.5 + real_size) / 1000)
    end
  end,
  set_font_size = function(self, size, path)
    local real_size = (self.size or 1) * size * (self.relative_size or 1) * (self.default_size or 1)
    path = path or self.font_path or "resource\\fonts.ttf"
    if self._real_size == real_size and self.path == path then
      return
    end
    self._real_size = real_size
    self.font_path = path
    if japi.DzFrameSetFont then
      japi.DzFrameSetFont(self._id, path, math.floor(0.5 + real_size) / 1000, 0)
    else
      japi.FrameSetTextFont(self._id, path, math.floor(0.5 + real_size) / 1000)
    end
  end,
  set_color = function(self, ...)
    local arg = {
      ...
    }
    local color = 0
    if #arg == 1 then
      local param = arg[1]
      if type(param) == "table" then
        self.color = param
        color = 4278190080 + param.r * 65536 + param.g * 256 + param.b
        self._panel:set_alpha(param.a)
      else
        if param == color then
          return
        end
        color = param
        local a = color << 32 >> 56
        local r = color << 40 >> 56
        local g = color << 48 >> 56
        local b = color << 56 >> 56
        self.color = {
          r = r,
          g = g,
          b = b,
          a = a / 255
        }
      end
    else
      local r, g, b, a = table.unpack(arg)
      self._panel:set_alpha(a)
      self.color = {
        r = r,
        g = g,
        b = b,
        a = a
      }
      color = 4278190080 + r * 65536 + g * 256 + b
    end
    if not self._id then
      return
    end
    japi.FrameSetTextColor(self._id, color)
  end,
  set_alpha = function(self, alpha)
    local r, g, b = 255, 255, 255
    if type(self.color) == "table" then
      r = self.color.r
      g = self.color.g
      b = self.color.b
    elseif self.color then
      local color = self.color
      r = color << 40 >> 56
      g = color << 48 >> 56
      b = color << 56 >> 56
    end
    if alpha < 0 then
      alpha = 0
    end
    self:set_color(r, g, b, alpha)
  end,
  set_width = function(self, width)
    class.panel.set_width(self, width)
    self._panel:set_width(width)
  end,
  set_height = function(self, height)
    class.panel.set_height(self, height)
    self._panel:set_height(height)
  end,
  set_control_size = function(self, width, height)
    self.w = width
    self.h = height
    self.parent_max_x = nil
    self.parent_max_y = nil
    self._panel.parent_max_x = nil
    self._panel.parent_max_y = nil
    if self.align == -1 then
      class.panel.set_control_size(self, width, height)
    end
    self._panel:set_control_size(width, height)
  end,
  set_position = function(self, x, y)
    class.ui_base.set_position(self, x, y)
    self._panel:set_position(x, y)
  end,
  set_scale = function(self, scale)
    class.ui_base.set_scale(self, scale)
  end,
  set_normal_image = function(self, path, flag)
    self._panel:set_normal_image(path, flag)
  end,
  set_level = function(self, level)
    class.panel.set_level(self, level)
    self._panel:set_level(level)
  end,
  __tostring = function(self)
    local str = string.format("文本 %d", self._id or 0)
    return str
  end
})
