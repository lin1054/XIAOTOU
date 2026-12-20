
require("ui.base.controls.class")
require("ui.base.controls.panel")
class.button = extends(class.panel)({
  button_map = {},
  is_enable = true,
  has_ani = false,
  normal_image = "",
  hover_image = "",
  active_image = "",
  _type = "button",
  _base = "GLUETEXTBUTTON",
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
      is_scroll_button = self.is_scroll_button,
      _backdrop_panel = true
    })
    if panel == nil then
      print("按钮背景创建失败")
      return
    end
    self._id = japi.CreateFrameByTagName(self._base, self._name, panel._id, self._type, 0)
    if self._id == nil or self._id == 0 then
      class.ui_base.destroy(self)
      log.error("创建按钮失败")
      return
    end
    panel._control = self
    self._panel = panel
    self._panel.is_scroll_static = self.is_scroll_static
    self.button_map[self._id] = self
    japi.FrameSetEnable(self._id, false)
    self:reset()
    if self.has_ani or self.has_highlight or self.has_spac then
      self:add_traceable_animation()
    end
    return self
  end,
  reset = function(self)
    self:init()
    self._normal_image_inited = false
    self:set_normal_image(self.normal_image)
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
    self.button_map[self._id] = self
    japi.FrameSetEnable(self._id, false)
    self:reset()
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
    self.button_map[old_id] = nil
    japi.DestroyFrame(old_id)
    return true
  end,
  new = function(parent, image_path, x, y, width, height, has_ani)
    local ui = class.button:builder({
      parent = parent,
      normal_image = image_path,
      x = x,
      y = y,
      w = width,
      h = height,
      has_ani = has_ani
    })
    return ui
  end,
  destroy = function(self)
    if self._id == nil or self._id == 0 then
      return
    end
    self._panel:destroy()
    self.button_map[self._id] = nil
    class.ui_base.destroy(self)
  end,
  register_to_map = function(obj)
    class.button.button_map[obj._id] = obj
  end,
  unregister_to_map = function(obj)
    class.button.button_map[obj._id] = nil
  end,
  show = function(self)
    class.ui_base.show(self)
    self._panel:show()
  end,
  hide = function(self)
    class.ui_base.hide(self)
    self._panel:hide()
  end,
  add_traceable_animation = function(self)
    local oe = self.on_button_mouse_enter
    if self.has_highlight then
      self._high_light = self:add_texture("UI\\image\\高亮图层.tga", 0, 0,self.hight_light_w or  self.w, self.hight_light_h or self.h)
      self._high_light:hide()
    end
    
    function self:on_button_mouse_enter()
      if oe then
        oe(self)
      end
      if not self.is_enable then
        return
      end
      if self.has_ani and not self._is_ani then
        self._is_ani = true
        local w, h = self.w, self.h
        self._scale = 1.05
        self:set_relative_size(self.relative_size or 1, true)
        self:set_position(self.x - (self.w - w) / 2, self.y - (self.h - h) / 2)
      end
      if self.has_highlight then
        self._high_light:show()
      end
    end
    
    local ol = self.on_button_mouse_leave
    
    function self:on_button_mouse_leave()
      if ol then
        ol(self)
      end
      if not self.is_enable then
        return
      end
      if self.has_ani and self._is_ani then
        local w, h = self.w, self.h
        self._scale = 1
        self:set_relative_size(self.relative_size or 1, true)
        self:set_position(self.x - (self.w - w) / 2, self.y - (self.h - h) / 2)
        self._is_ani = false
      end
      if self.has_highlight then
        self._high_light:hide()
      end
    end
    
    local od = self.on_button_mousedown
    
    function self:on_button_mousedown()
      if od then
        od(self)
      end
      if not self.is_enable then
        return
      end
      if self.has_spac and not self._has_spac then
        self._has_spac = true
        local w, h = self.w, self.h
        self._scale = 0.95
        self:set_relative_size(self.relative_size or 1, true)
        self:set_position(self.x - (self.w - w) / 2, self.y - (self.h - h) / 2)
      end
      self:on_button_mouse_leave()
    end
    
    local ou = self.on_button_mouseup
    
    function self:on_button_mouseup()
      if ou then
        ou(self)
      end
      if not self.is_enable then
        return
      end
      if self.has_spac and self._has_spac then
        self._has_spac = false
        local w, h = self.w, self.h
        self._scale = 1
        self:set_relative_size(self.relative_size or 1, true)
        self:set_position(self.x - (self.w - w) / 2, self.y - (self.h - h) / 2)
      end
      local x, y = ui.get_mouse_pos()
      if self:point_in_rect(x, y) and self:get_is_show() then
        self:on_button_mouse_enter()
      else
        
        self:on_button_mouse_leave()
      end
    end
  end,
  add_cd_animation = function(self, x, y, width, height)
    if self._cd_animation == nil then
      local texture = self:add_texture("", x, y, width, height)
      texture.bx = x or 0
      texture.by = y or 0
      texture.bw = width or self.w
      texture.bh = height or self.h
      texture:set_alpha(0.7)
      texture:hide()
      self._cd_animation = texture
    end
  end,
  set_cd = function(self, currentValue, maxValue)
    if self._cd_animation == nil then
      self:add_cd_animation()
    end
    if currentValue ~= nil and 0 < currentValue then
      self:set_enable(false, true)
      self.is_cooldown = true
      self._cd = currentValue or self._max_cd
      self._max_cd = maxValue or self._max_cd
      self._cd_animation:set_normal_image("core\\black_icon.blp")
      self._cd_animation:show()
      ui.loop_path("script\\ui\\base\\controls\\button.lua:284")(50, function(timer)
        local button = self
        local texture = self._cd_animation
        button._cd = button._cd - (timer.interval or 50) / 1000
        button:event_callback("on_button_update_cooldown", math.max(button._cd, 0), button._max_cd)
        if button._cd >= 0 then
          local value = texture.bh * button._cd / button._max_cd
          texture:show()
          texture:set_position(texture.bx, texture.by + texture.bh - value)
          texture:set_control_size(texture.bw, value)
        else
          texture:set_normal_image("UI\\image\\white.tga")
          texture:set_alpha(0.6)
          texture:set_position(texture.bx, texture.by)
          texture:set_control_size(texture.bw, texture.bh)
          if button._cd < -0.1 then
            local texture = button._cd_animation
            button:set_enable(true)
            button.is_cooldown = nil
            texture:hide()
            button:event_callback("on_button_cooldown_end")
            timer:remove()
          end
        end
      end)
    end
  end,
  get_cd = function(self)
    return self._cd, self._max_cd
  end,
  set_enable_image = function(self, image_path, x, y, width, height)
    self._enable_param = {
      image_path or "core\\black_icon.blp",
      x,
      y,
      width,
      height
    }
  end,
  set_enable = function(self, is_enable, not_black)
    self.is_enable = is_enable
    if is_enable then
      if self._normal ~= nil then
        self._normal:destroy()
        self._normal = nil
      end
    elseif self._normal == nil and self.normal_image ~= "" and not_black ~= true then
      if self._enable_param then
        self._normal = self:add_texture(table.unpack(self._enable_param))
      else
        self._normal = self:add_texture("core\\black_icon.blp", 0, 0, self.w, self.h)
      end
      self._normal:set_alpha(0.7)
    end
  end,
  set_message_stop = function(self, is_stop)
    self.message_stop = is_stop
  end,
  set_enable_drag = function(self, enable)
    self.is_drag = enable
  end,
  set_enable_move_event = function(self, enable)
    self.is_move_event = enable
  end,
  set_normal_image = function(self, image_path, flag)
    self.normal_image = image_path
    if self._panel_type == nil then
      self._panel:set_normal_image(image_path, flag)
    end
  end,
  set_hover_image = function(self, image_path)
    self.hover_image = image_path
    if image_path == "" then
      image_path = "core\\Transparent.blp"
    end
    if self.is_enter and self._panel_type == nil then
      self._panel:set_normal_image(image_path)
    end
  end,
  set_active_image = function(self, image_path)
    self.active_image = image_path
    if image_path == "" then
      image_path = "core\\Transparent.blp"
    end
    if self.is_enter and self._panel_type == nil then
      self._panel:set_normal_image(image_path)
    end
  end,
  set_control_size = function(self, width, height)
    class.ui_base.set_control_size(self, width, height)
    if self._panel then
      self._panel:set_control_size(width, height)
    end
  end,
  set_position = function(self, x, y)
    class.ui_base.set_position(self, x, y)
    self._panel:set_position(x, y)
  end,
  set_alpha = function(self, alpha)
    self.alpha = alpha
    self._panel:set_alpha(alpha)
  end,
  set_level = function(self, level)
    class.panel.set_level(self, level)
    self._panel:set_level(level)
  end,
  __tostring = function(self)
    local str = string.format("按钮 %d", self._id or 0)
    return str
  end
})
