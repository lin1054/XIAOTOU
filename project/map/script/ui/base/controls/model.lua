
require("ui.base.controls.class")
require("ui.base.controls.panel")
class.model = extends(class.panel)({
  model_map = {},
  model = "",
  color = 4294967295,
  texture_map = nil,
  size = 1,
  animation = 0,
  animation_loop = true,
  animation_index = 0,
  scale_x = 1,
  scale_y = 1,
  scale_z = 1,
  rotate_x = 0,
  rotate_y = 0,
  rotate_z = 0,
  team_color = 0,
  offset_x = 0,
  offset_y = 0,
  speed = 1,
  _type = "model",
  _base = "SPRITE",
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
    local panel
    if self.parent then
      self.parent_id = self.parent._id
    end
    self._id = japi.CreateFrameByTagName(self._base, self._name, self.parent_id, self._type, 0)
    if self._id == nil or self._id == 0 then
      class.ui_base.destroy(self)
      print("创建模型失败")
      return
    end
    self.model_map[self._id] = self
    self.texture_map = {}
    self:reset()
    return self
  end,
  reset = function(self)
    self:set_model(self.model)
    self:set_animation(self.animation, self.animation_loop)
    if rawget(self, "animation_index") then
      self:set_animation_by_index(self.animation_index)
    end
    self:set_progress(self.progress_value or 1)
    self:set_speed(self.speed)
    self:set_size(self.size)
    self:init()
    self:set_scale(self.scale_x, self.scale_y, self.scale_z)
    self:set_rotate_x(self.rotate_x)
    self:set_rotate_y(self.rotate_y)
    self:set_rotate_z(self.rotate_z)
    self:set_model_offset(self.offset_x, self.offset_y)
    self:set_team_color(self.team_color)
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
    self.model_map[self._id] = self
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
    self.model_map[old_id] = nil
    japi.DestroyFrame(old_id)
    return true
  end,
  new = function(parent, model_path, x, y, width, height)
    local control = class.model:builder({
      parent = parent,
      model = model_path,
      x = x,
      y = y,
      w = width,
      h = height
    })
    return control
  end,
  destroy = function(self)
    if self._id == nil or self._id == 0 then
      return
    end
    self.model_map[self._id] = nil
    class.ui_base.destroy(self)
  end,
  set_progress = function(self, rote)
    if self.progress_value == rote then
      return
    end
    self.progress_value = rote
    japi.FrameSetAnimateOffset(self._id, rote)
  end,
  set_animation = function(self, index, bool)
    japi.FrameSetAnimate(self._id, index, bool == true)
  end,
  set_animation_by_index = function(self, index)
    if self._ani_index == index then
      return
    end
    self._ani_index = index
    japi.FrameSetAnimationByIndex(self._id, index)
  end,
  set_model = function(self, path)
    self.model = path
    self.texture_map = {}
    japi.FrameSetModel(self._id, path, 0, 0)
  end,
  set_color = function(self, color)
    self.color = color
    japi.FrameSetModelColor(self._id, color)
  end,
  set_size = function(self, size)
    self.size = size
    local real_size = (self.relative_size or 1) * size
    japi.FrameSetModelSize(self._id, real_size)
  end,
  get_size = function(self)
    return japi.FrameGetModelSize(self._id)
  end,
  set_scale = function(self, x, y, z)
    self.scale_x = x
    self.scale_y = y
    self.scale_z = z
    local size = self.relative_size or 1
    x = size * x
    y = size * y
    z = size * z
    japi.FrameSetModelScale(self._id, x, y, z)
  end,
  set_rotate_x = function(self, value)
    japi.FrameSetModelRotateX(self._id, 0)
    japi.FrameSetModelRotateX(self._id, value)
    self.rotate_x = value
  end,
  set_rotate_y = function(self, value)
    japi.FrameSetModelRotateY(self._id, 0)
    japi.FrameSetModelRotateY(self._id, value)
    self.rotate_y = value
  end,
  set_rotate_z = function(self, value)
    japi.FrameSetModelRotateZ(self._id, 0)
    japi.FrameSetModelRotateZ(self._id, value)
    self.rotate_z = value
  end,
  get_speed = function(self)
    self.speed = japi.FrameGetModelSpeed(self._id)
    return self.speed
  end,
  set_speed = function(self, value)
    self.speed = value
    japi.FrameSetModelSpeed(self._id, self.speed)
  end,
  set_model_offset = function(self, x, y)
    self.offset_x = x
    self.offset_y = y
    x = x / 1920 * 0.8
    y = -y / 1080 * 0.6
    japi.FrameSetModelXY(self._id, x, y)
  end,
  get_model_offset = function(self)
    local x = japi.FrameGetModelX(self._id)
    local y = japi.FrameGetModelY(self._id)
    x = x / 0.8 * 1920
    y = y / 0.6 * 1080 * -1
    return x, y
  end,
  replace_id_texture = function(self, image_path, _id)
    if self.texture_map[_id] == image_path then
      return
    end
    self.texture_map[_id] = image_path
    if image_path == "" then
      image_path = "core\\Transparent.blp"
    end
    japi.FrameSetModelTexture(self._id, image_path, _id)
  end,
  _color_map = {
    ["红"] = 0,
    ["蓝"] = 1,
    ["青"] = 2,
    ["紫"] = 3,
    ["黄"] = 4,
    ["橙"] = 5,
    ["绿"] = 6,
    ["粉"] = 7,
    ["灰"] = 8,
    ["淡蓝"] = 9,
    ["暗绿"] = 10,
    ["棕"] = 11
  },
  set_team_color = function(self, color_id)
    local path1, path2 = "", ""
    if color_id or color_id ~= "" then
      if type(color_id) == "string" then
        color_id = self._color_map[color_id] or 0
      end
      self.team_color = color_id
      path1 = string.format("ReplaceableTextures\\TeamColor\\TeamColor%02d.blp", color_id)
      path2 = string.format("ReplaceableTextures\\TeamGlow\\TeamGlow%02d.blp", color_id)
    end
    self:replace_id_texture(path1, 1)
    self:replace_id_texture(path2, 2)
    self:replace_id_texture("ReplaceableTextures\\LordaeronTree\\LordaeronSummerTree.blp", 31)
  end,
  __tostring = function(self)
    local str = string.format("模型 %d", self._id or 0)
    return str
  end
})
