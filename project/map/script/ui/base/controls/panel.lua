
require("ui.base.controls.class")
local effect_list = {
  [1] = "UI\\Buttons\\HeroLevel\\HeroLevel.mdx",
  [2] = "UI\\Feedback\\Autocast\\UI-ModalButtonOn.mdl",
  [3] = "UI\\effect\\wptx.mdx",
  [4] = "UI\\effect\\UI-ModalButtonOn-small.mdl",
  [5] = "UI\\effect\\UI圆圈.mdx",
  [6] = "UI\\effect\\blue.mdx",
  [7] = "UI\\effect\\金色边框.mdx",
  [8] = "UI\\effect\\UI技能刷新.mdx"
}
local num = 0

function level_sortpairs(t)
  local mt, func
  local sort = {}
  for k, v in pairs(t) do
    sort[#sort + 1] = {k, v}
  end
  table.sort(sort, function(a, b)
    local a_level = 0
    local b_level = 0
    if type(a[2]) == "table" then
      a_level = a[2].level or 0
    end
    if type(b[2]) == "table" then
      b_level = b[2].level or 0
    end
    return a_level < b_level
  end)
  local n = 1
  return function()
    local v = sort[n]
    if not v then
      return
    end
    n = n + 1
    return v[1], v[2]
  end
end

class.panel = extends(class.ui_base)({
  panel_map = {},
  normal_image = "",
  is_scroll = false,
  scroll_y = 0,
  _type = "panel",
  _base = "BACKDROP",
  builder = function(control_class, param)
    if param.parent then
      if param.pw then
        param.w = param.parent.w * param.pw
      end
      if param.ph then
        param.h = param.parent.h * param.ph
      end
      if param.px then
        param.x = param.parent.w * param.px
      end
      if param.py then
        param.y = param.parent.h * param.py
      end
      if param.parent.is_scroll_static then
        param.is_scroll_static = param.parent.is_scroll_static
      end
    end
    param.pw, param.ph, param.px, param.py = nil, nil, nil, nil
    local control = class.ui_base.create(param.parent, param._type or control_class._type, 0, 0, 32, 32, param)
    control.type = control_class._type
    for name, meta_method in pairs(control_class) do
      if name:sub(1, 2) == "__" then
        control[name] = meta_method
      end
    end
    control.__index = control_class
    for name, value in pairs(param) do
      control[name] = value
    end
    local parent = param.parent
    if parent then
      if param.w == nil then
        control.w = parent.w
      end
      if param.h == nil then
        control.h = parent.h
      end
    end
    local object = control:build()
    if object == nil then
      return
    end
    if parent then
      table.insert(parent.children, object)
    end
    for name, value in level_sortpairs(param) do
      if name ~= "parent" and type(value) == "table" and value.type then
        local child_class = rawget(class, value.type)
        if child_class then
          value.parent = object
          object[name] = child_class:builder(value)
        end
      end
    end
    return object
  end,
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
    if self.parent then
      self.parent_id = self.parent._id
    end
    self._id = japi.CreateFrameByTagName(self._base, self._name, self.parent_id, self._type, 0)
    if self._id == nil or self._id == 0 then
      class.ui_base.destroy(self)
      log.error("创建背景失败")
      return
    end
    self.panel_map[self._id] = self
    self:reset()
    if self.is_scroll and self.not_scroll_button == nil then
      self:add_scroll_button()
    end
    return self
  end,
  reset = function(self)
    self.scroll_y = 0
    self:init()
    if rawget(self, "normal_image") or self._type == class.panel._type then
      self:update_normal_image()
    end
  end,
  rebuild = function(self)
    if not self._id then
      log.error("rebuild失败,控件已经被销毁")
      return false
    end
    local old_id = self._id
    self._rebuild_num = (self._rebuild_num or 0) + 1
    self._id = japi.CreateFrameByTagName(self._base, self._name .. "_rebuild_" .. self._rebuild_num, self.parent_id, self._type, 0)
    if self._id == nil or self._id == 0 then
      class.ui_base.destroy(self)
      log.error("rebuild创建背景失败")
      self._id = old_id
      return false
    end
    self.panel_map[self._id] = self
    self:init()
    if rawget(self, "normal_image") or self._type == class.panel._type then
      self._normal_image_inited = false
      self:update_normal_image()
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
    self.panel_map[old_id] = nil
    japi.DestroyFrame(old_id)
    return true
  end,
  set_parent = function(self, parent, last_count, stack)
    if stack == nil then
      stack = 0
    end
    local panel = self._panel
    local old_panel_id
    if panel then
      local old_parent = panel.parent
      if old_parent and old_parent ~= parent then
        for index, child in ipairs(old_parent.children) do
          if child == panel then
            table.remove(old_parent.children, index)
            break
          end
        end
        if parent then
          table.insert(parent.children, panel)
        end
      end
      local parent_id = class.ui_base.parent_id
      if parent then
        parent_id = parent._id
      end
      num = num + 1
      local name = "_frame_" .. tostring(num)
      local new_id = japi.CreateFrameByTagName(panel._base, name, parent_id, panel._type, 0)
      old_panel_id = panel._id
      panel._id = new_id
      panel._name = name
      panel.parent = parent
      local map = panel[panel.type .. "_map"]
      if map then
        map[old_panel_id] = nil
        map[new_id] = panel
      end
      panel:reset()
    end
    local old_parent = self.parent
    if old_parent and old_parent ~= parent then
      for index, child in ipairs(old_parent.children) do
        if child == self then
          table.remove(old_parent.children, index)
          break
        end
      end
      if parent then
        table.insert(parent.children, self)
      end
    end
    self.parent = parent
    local parent_id = class.ui_base.parent_id
    if parent then
      parent_id = parent._id
    end
    num = num + 1
    local name = "_frame_" .. tostring(num)
    local new_id = japi.CreateFrameByTagName(self._base, name, panel and panel._id or parent_id, self._type, 0)
    local old_id = self._id
    self._id = new_id
    self._name = name
    local map = self[self.type .. "_map"]
    if map then
      map[old_id] = nil
      map[new_id] = self
    end
    for index, child in ipairs(self.children) do
      if child._panel or child._panel == nil and child._control == nil then
        child:set_parent(self, index, stack + 1)
      end
    end
    self:reset()
    japi.DestroyFrame(old_id)
    if old_panel_id then
      japi.DestroyFrame(old_panel_id)
    end
  end,
  cage_mouse = function(self, flag)
    japi.DzFrameCageMouse(self._id, flag)
  end,
  
  new = function(parent, image_path, x, y, width, height, scroll)

    local control = class.panel:builder({
      parent = parent,
      normal_image = image_path,
      x = x,
      y = y,
      w = width,
      h = height,
      is_scroll = scroll
    })
    return control
  end,
  destroy = function(self)
    if self._id == nil or self._id == 0 then
      return
    end
    self.panel_map[self._id] = nil
    class.ui_base.destroy(self)
  end,
  add = function(self, class, ...)
    return class.add_child(self, ...)
  end,
  add_effect = function(self, index, index2, ...)
    if index == 5 then
      local effect = class.model:builder({
        parent = self,
        type = "model",
        model = "UI\\effect\\UI圆圈.mdx",
        w = self.w,
        h = self.h,
        scale_x = 1,
        scale_y = 1.3333333333333333
      })
      ui.wait_path("script\\ui\\base\\controls\\panel.lua:370")(2000, function()
        effect:destroy()
      end)
    elseif index == 3 or index == 8 then
      local w, h = self.w, self.h
      local scale_x = 0.010638297872340425 * w
      local scale_y = 0.014285714285714285 * h
      local effect = class.model:builder({
        parent = self,
        type = "model",
        model = effect_list[index],
        w = w,
        h = h,
        scale_x = scale_x,
        scale_y = scale_y
      })
      ui.wait_path("script\\ui\\base\\controls\\panel.lua:390")(3000, function()
        effect:destroy()
      end)
    else
      if self._effect then
        return self._effect
      end
      if index2 then
        self:add_effect(index2, ...)
      end
      local w, h = self.w, self.h
      local scale_x = 0.010638297872340425 * w
      local scale_y = 0.014285714285714285 * h
      if index == 7 then
        local effect = class.model:builder({
          parent = self,
          type = "model",
          model = effect_list[index] or effect_list[2],
          w = w,
          h = h,
          x = -scale_x * 0.07 * 94,
          y = scale_y * 0.05 * 70,
          scale_x = scale_x * 1.1,
          scale_y = scale_y * 1.05
        })
        self._effect = effect
      else
        local effect = class.model:builder({
          parent = self,
          type = "model",
          model = effect_list[index] or effect_list[2],
          w = w,
          h = h,
          x = -scale_x * 0.05 * 94,
          y = -scale_y * 0.01 * 70,
          scale_x = scale_x * 1.1,
          scale_y = scale_y * 1.05
        })
        self._effect = effect
      end
    end
  end,
  clear_effect = function(self)
    if self._effect then
      self._effect:destroy()
      self._effect = nil
    end
  end,
  update_effect_size = function(self)
    local effect = self._effect
    if effect == nil then
      return
    end
    local w, h = self.w, self.h
    local scale_x = 0.010638297872340425 * w
    local scale_y = 0.014285714285714285 * h
    effect:set_scale(scale_x, scale_y, 1)
  end,
  add_title_button = function(self, image_path, title, x, y, width, height, font_size)
    local button = self:add_button(image_path, x, y, width, height)
    button.text = button:add_text(title, 0, 0, width, height, font_size, 4)
    button.message_stop = true
    button:set_enable_drag(true)
    
    function button:on_button_update_drag(icon_button, x, y)
      icon_button:set_control_size(1, 1)
      self.parent:set_position(x, y)
      return false
    end
    
    return button
  end,
  add_close_button = function(self, x, y, width, height)
    width = width or 36
    height = height or 36
    x = x or self.w - width * 1.5
    y = y or 14
    local button = self:add_button("image\\背包\\bar_CloseButton_normal.tga", x, y, width, height)
    
    function button:on_button_mousedown()
      self:set_normal_image("image\\背包\\bar_CloseButton_Press.tga")
      return false
    end
    
    function button:on_button_mouseup()
      self:set_normal_image("image\\背包\\bar_CloseButton_normal.tga")
      return false
    end
    
    function button:on_button_clicked()
      class.ui_base.remove_tooltip()
      self.parent:hide()
      return false
    end
    
    function button:on_button_mouse_enter()
      class.ui_base.set_tooltip(self, "关闭", 0, 0, 240, 64, 16)
      return false
    end
    
    return button
  end,
  set_scroll_x = function(self, x, not_ani)
    if x == 0 and self.scroll_ani_timer then
      self.scroll_ani_timer:remove()
    end
    local max_x = self:get_child_max_x()
    if x == 0 then
    elseif max_x < self.w then
      x = 0
    elseif max_x < x + self.w then
      x = max_x - self.w
    elseif x < 0 then
      x = 0
    end
    self.scroll_x = self.scroll_x or 0
    if self.scroll_ani and not not_ani and math.abs(self.scroll_x - x) > 1 then
      if self.scroll_ani_timer then
        self.scroll_ani_timer:remove()
      end
      self.scroll_ani_timer = ui.loop_path("script\\ui\\base\\controls\\panel.lua:529")(16, function()
        if not self._id then
          self.scroll_ani_timer:remove()
          self.scroll_ani_timer = nil
          return
        end
        if math.abs(self.scroll_x - x) > 1 then
          self:set_scroll_x((x - self.scroll_x) * 0.15 + self.scroll_x, true)
        else
          self.scroll_ani_timer:remove()
          self.scroll_ani_timer = nil
        end
      end)
      return
    end
    self.scroll_x = x
    for key, control in pairs(self.children) do
      if not control.is_scroll_button and not control.is_scroll_static then
        control.parent_max_x = max_x
        control:set_position(control.x, control.y)
      end
    end
    local value = x / (max_x - self.w)
    local button = self.scroll_button
    if button then
      button:set_position(button.x, value * (self.w - button.w))
    end
  end,
  set_scroll_y = function(self, y, not_ani)
    if self._scroll_button and not self.scroll_button then
      self.scroll_button = self._scroll_button
      self._scroll_button = nil
    end
    if y == 0 and self.scroll_ani_timer then
      self.scroll_ani_timer:remove()
    end
    local max_y = self:get_child_max_y()
    if y == 0 then
    elseif max_y < self.h then
      y = 0
    elseif max_y < y + self.h then
      y = max_y - self.h
    elseif y < 0 then
      y = 0
    end
    if self.scroll_ani and not not_ani and math.abs(self.scroll_y - y) > 1 then
      if self.scroll_ani_timer then
        self.scroll_ani_timer:remove()
      end
      self.scroll_ani_timer = ui.loop_path("script\\ui\\base\\controls\\panel.lua:579")(16, function()
        if not self._id then
          self.scroll_ani_timer:remove()
          self.scroll_ani_timer = nil
          return
        end
        if math.abs(self.scroll_y - y) > 1 then
          self:set_scroll_y((y - self.scroll_y) * 0.15 + self.scroll_y, true)
        else
          self.scroll_ani_timer:remove()
          self.scroll_ani_timer = nil
        end
      end)
      return
    end
    self.scroll_y = y
    for key, control in pairs(self.children) do
      if not control.is_scroll_button and not control.is_scroll_static then
        control.parent_max_y = max_y
        control:set_position(control.x, control.y)
      end
    end
    local value = y / (max_y - self.h)
    local button = self.scroll_button
    if button then
      if button.start_y and button.end_y then
        button:set_position(button.x, value * (button.end_y - button.start_y) + button.start_y - button.h / 2)
      else
        button:set_position(button.x, value * (self.h - button.h))
      end
    end
  end,
  force_refresh_scroll_button = function(self)
    if self.scroll_button and self:get_child_max_y() > self.h then
      self.scroll_button:show()
      if self.scroll_bg then
        self.scroll_bg:show()
      end
    else
      if self.scroll_button then
        self.scroll_button:hide()
      end
      if self.scroll_bg then
        self.scroll_bg:hide()
      end
    end
  end,
  add_scroll_button = function(self)
    local path = "image\\提示框\\Item_Prompt.tga"
    local button = self:add_button(path, self.w - 16, 0, 16, 64)
    button.message_stop = true
    button.is_scroll_button = true
    button._panel.is_scroll_button = true
    button:set_enable_drag(true)
    local clock = os.clock()
    
    function button:on_button_update_drag(icon_button, x, y)
      if os.clock() - clock < 0.03 then
        return false
      end
      clock = os.clock()
      local px, py = self.parent:get_real_position()
      local oy = self.y
      y = y - py
      if y + self.h > self.parent.h then
        y = self.parent.h - self.h
      elseif y < 0 then
        y = 0
      end
      icon_button:set_control_size(1, 1)
      self:set_position(self.x, y)
      local value = math.min(1, y / (self.parent.h - self.h))
      local sy = value * (self.parent:get_child_max_y() - self.h)
      self.parent:set_scroll_y(sy)
      return false
    end
    
    self.scroll_button = button
  end,
  set_control_size = function(self, width, height)
    class.ui_base.set_control_size(self, width, height)
    self:update_effect_size()
  end,
  on_panel_scroll_fix = function(self)
    self:set_scroll_y(self.wheel_scroll_y or self.scroll_y)
  end,
  __tostring = function(self)
    local str = string.format("面板 %d", self._id or 0)
    return str
  end,
  child_builder = function(self, param)
    local class = class[param.type or ""] or self:get_this_class()
    if class then
      param.parent = self
      return class:builder(param)
    end
  end
})
