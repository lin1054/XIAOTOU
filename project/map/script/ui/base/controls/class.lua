

game_ui = japi.GetGameUI()
global_blp_map = {}
local waiting_download = {}
local u2a
local sha1 = require("jass.bignum").sha1
local hex = require("jass.bignum").hex
local message = require("jass.message")

local function download(url, fname, callback)
  if not u2a then
    u2a = Plugins.unicode.u2a
  end
  local path = japi.GetWar3Path() .. "\\" .. mapPath("resource", fname)
  log.debug("下载资源", url, path)
  if japi.downloadFile and japi.downloadFile(u2a(url), u2a(path), 3) == 1 then
    game.loop_path("script\\ui\\base\\controls\\class.lua:23")(10, function(timer)
      if japi.is_downloadFile_doing(3) == 0 then
        timer:remove()
        xpcall(callback, error_handle, path)
        if 0 < #waiting_download then
          download(table.unpack(table.remove(waiting_download, 1)))
        end
      end
    end)
    return true
  end
  table.insert(waiting_download, {
    url,
    fname,
    callback
  })
  return false
end

function blp_rect(path, left, top, right, bottom)
  left = math.modf(left)
  top = math.modf(top)
  right = math.modf(right)
  bottom = math.modf(bottom)
  local key = string.format("%i_%i_%i_%i", left, top, right, bottom)
  local newPath = path:gsub("%.blp", key .. ".blp")
  if global_blp_map[newPath] == nil then
    japi.EXBlpRect(path, newPath, left, top, right, bottom)
    global_blp_map[newPath] = true
  end
  return newPath
end

function blp_sector(path, x, y, r, angle, section)
  x = math.modf(x)
  y = math.modf(y)
  angle = math.modf(angle)
  r = math.modf(r)
  section = math.modf(section)
  local key = string.format("%i_%i_%i_%i_%i", x, y, r, angle, section)
  local newPath = path:gsub("%.blp", key .. ".blp")
  if global_blp_map[newPath] == nil then
    japi.EXBlpSector(path, newPath, x, y, r, angle, section)
    global_blp_map[newPath] = true
  end
  return newPath
end

storm.save("ui\\loaded.fdf", "")

function load_fdf(data)
  storm.save("ui\\loaded.fdf", storm.load("ui\\loaded.fdf") .. data)
  storm.save("ui\\Load.fdf", data)
  storm.save("ui\\Load.toc", "ui\\Load.fdf\r\n")
  japi.LoadToc("ui\\Load.toc")
end

function converScreenPosition(x, y, screenWidth, screenHeight)
  screenWidth=japi.GetWindowWidth()/1000
  screenHeight=japi.GetWindowHeight()/1000
  x = x / 1920 * 0.8
  y = (1080 - y) / 1080 * 0.6
  return x, y
end

function converScreenSize(width, height, screenWidth, screenHeight)
  screenWidth=800/1000
  screenHeight=600/1000
  -- 计算原始宽高比
  local aspectRatio = width / height
  -- 根据当前屏幕宽度调整宽度
  width = width / 1920 * screenWidth
  -- 根据调整后的宽度和原始宽高比计算高度
  height = height / 1080 *0.6
  return width, height
end


local cur_uuid = {
  [japi.FrameGetParent(japi.FrameGetPortrait())] = 0,
  [game_ui] = 0
}
local default_uuid = {
  [japi.FrameGetParent(japi.FrameGetPortrait())] = 5,
  [game_ui] = 10
}
function UI.sort_controls_by_level(list)
  table.sort(list, function(btn1, btn2)
    local list1 = btn1.__parent_uuid_list
    local list2 = btn2.__parent_uuid_list
    if not list1 and list2 then
      return false
    end
    if not list2 and list1 then
      return true
    end
    if not list1 and list2 then
      return btn1._id < btn2._id
    end
    for i = 1, math.min(#list1, #list2) do
      if list1[i] ~= list2[i] then
        return list1[i] > list2[i]
      end
    end
    return #list1 > #list2
  end)
  return list
end

local avoid_groups = {}
class.ui_base = {
  parent_id = game_ui,
  handle_manager = class.handle_manager.create(),
  x = 0,
  y = 0,
  w = 0,
  h = 0,
  is_show = true,
  level = 0,
  alpha = 1,
  _index = nil,
  _name = nil,
  children = nil,
  bind_world = false,
  world_x = 0,
  world_y = 0,
  world_z = 0,
  world_unit = nil,
  world_anchor = "top",
  world_auto_remove = true,
  _controls = {},
  create = function(parent, types, x, y, width, height, param)
    local index = class.ui_base.handle_manager:allocate()
    local ui = {
      x = x,
      y = y,
      w = width,
      h = height,
      children = {},
      _index = index,
      _name = (parent and parent._name or "object_") .. tostring(index) .. "_",
      _src = UI and UI.debug_mode and debug.traceback(nil, 2) or ""
    }
    setmetatable(ui, ui)
    class.ui_base._controls[ui] = true
    if parent then
      local id = parent._children_uuid or 0
      id = id + 1
      parent._children_uuid = id
      ui.__parent_uuid_list = table.clone(parent.__parent_uuid_list or {})
      ui.__parent_uuid_list[#ui.__parent_uuid_list + 1] = id
    elseif param.parent_id then
      if cur_uuid[param.parent_id] then
        cur_uuid[param.parent_id] = cur_uuid[param.parent_id] + 1
        ui.__parent_uuid_list = {
          default_uuid[param.parent_id],
          cur_uuid[param.parent_id]
        }
      else
        cur_uuid[game_ui] = cur_uuid[game_ui] + 1
        ui.__parent_uuid_list = {
          default_uuid[game_ui],
          cur_uuid[game_ui]
        }
      end
    else
      cur_uuid[game_ui] = cur_uuid[game_ui] + 1
      ui.__parent_uuid_list = {
        default_uuid[game_ui],
        cur_uuid[game_ui]
      }
    end
    if param and param.avoid_group then
      if not avoid_groups[param.avoid_group] then
        avoid_groups[param.avoid_group] = {}
      end
      avoid_groups[param.avoid_group][#avoid_groups[param.avoid_group] + 1] = ui
    end
    return ui
  end,
  destroy = function(self)
    if self._id == nil or self._id == 0 then
      return
    end
    if self._SetupFrame and self._SetupFrame ~= 0 then
      japi.FrameSimpleUnBindFrame(self._SetupFrame)
      self._SetupFrame = nil
    end
    if self.bind_world then
      self:unbind_world()
    end
    if self.parent and self.parent.children then
      for i, child in ipairs(self.parent.children) do
        if child == self then
          table.remove(self.parent.children, i)
          break
        end
      end
      if self.parent.on_update_child then
        self.parent:on_update_child(self)
      end
    end
    class.ui_base._controls[self] = nil
    if not pcall(japi.DestroyFrame, self._id) then
      print("destroy error", self._src)
    end
    if self.avoid_group and avoid_groups[self.avoid_group] then
      table.removeValue(avoid_groups[self.avoid_group], self)
    end
    class.ui_base.handle_manager:free(self._index)
    self._id = nil
    local children = self.children
    self.children = nil
    for i = #children, 1, -1 do
      local object = children[i]
      if object then
        object:destroy()
      end
    end
  end,
  init = function(self)
    self._is_initing = true
    self:set_position(self.x, self.y)
    self:set_control_size(self.w, self.h)
    self:set_alpha(self.alpha)
    if self.is_show == false or self.scroll_hide then
      japi.FrameShow(self._id, false)
    end
    if self._view_port_flag ~= nil then
      self:set_view_port(self._view_port_flag)
    end
    self._is_initing = nil
    return self
  end,
  show = function(self)
    if self.is_show then
      return
    end
    if self.avoid_group and avoid_groups[self.avoid_group] then
      for i = #avoid_groups[self.avoid_group], 1, -1 do
        local v = avoid_groups[self.avoid_group][i]
        if v.is_show and v ~= self and v._id then
          v:hide()
        elseif not v._id then
          table.remove(avoid_groups[self.avoid_group], i)
        end
      end
    end
    self.is_show = true
    japi.FrameShow(self._id, true)
  end,
  hide = function(self)
    if self.is_show == false then
      return
    end
    self.is_show = false
    japi.FrameShow(self._id, false)
  end,
  set_alpha = function(self, value)
    if value <= 1 then
      value = value * 255
    end
    japi.FrameSetAlpha(self._id, value)
  end,
  set_time = function(self, time)
    ui.wait_path("script\\ui\\base\\controls\\class.lua:330")(time * 1000, function()
      self:destroy()
    end)
  end,
  get_alpha = function(self)
    return japi.FrameGetAlpha(self._id) / 255
  end,
  get_position = function(self)
    return self.x, self.y
  end,
  set_scale = function(self, scale)
    self._scale = scale
    japi.FrameSetScale(self._id, scale)
  end,
  get_scale = function(self, scale)
    return self._scale or 1
  end,
  set_position = function(self, x, y)
    if self._id == nil or self._id == 0 then
      return
    end
    self.x = x
    self.y = y
    self.parent_max_x = nil
    self.parent_max_y = nil
    if self.parent and self.parent.is_scroll and not self.is_scroll_button then
      y = y - (self.parent.scroll_y or 0)
      x = x - (self.parent.scroll_x or 0)
    end
    if self:is_in_scroll_panel() then
      return
    end
    if self._panel then
      local align = self.align or 0
      if type(self.align) == "string" then
        align = self.align_map[self.align] or 0
      end
      align = math.max(align, 0)
      japi.FrameSetPoint(self._id, align, self._panel._id, align, 0, 0)
      return
    end
    if self.parent == nil then
      x, y = converScreenPosition(x, y)
      japi.FrameSetAbsolutePoint(self._id, 0, x, y)
    else
      x = x / 1920 * 0.8
      y = -y / 1080 * 0.6
      japi.FrameSetPoint(self._id, 0, self.parent._id, 0, x, y)
    end
  end,
  get_width = function(self)
    return japi.FrameGetWidth(self._id) / 0.8 * 1920
  end,
  get_height = function(self)
    return japi.FrameGetHeight(self._id) / 0.6 * 1080
  end,
  set_width = function(self, width)
    if self.w == width then
      return
    end
    self.w = width
    japi.FrameSetWidth(self._id, width / 1920 * 0.8)
  end,
  set_height = function(self, height)
    if self.h == height then
      return
    end
    self.h = height
    japi.FrameSetHeight(self._id, height / 1080 * 0.6)
  end,
  set_control_size = function(self, width, height)
    if self._id == nil or self._id == 0 then
      return
    end
    self.w = width
    self.h = height
    width, height = converScreenSize(width, height)
    japi.FrameSetSize(self._id, width, height)
    self.parent_max_x = nil
    self.parent_max_y = nil
    self:is_in_scroll_panel()
  end,
  set_level = function(self, level)
    self.level = level
    if japi.DzFrameSetPriority then
      japi.DzFrameSetPriority(self._id, level)
    else
      japi.FrameSetLevel(self._id, level)
    end
  end,
  set_relative_size = function(self, size, not_scale_font)
    local scale = self._scale or 1
    local default = self.default_size or 1
    local old_size = (self.relative_size or 1) * default
    local real_size = 1 / old_size * size * scale
    self.relative_size = size
    self.default_size = scale
    if self.set_size and not_scale_font ~= true then
      self:set_size(self.size or 1)
    end
    if self._control == nil then
      self:set_control_size(self.w * real_size, self.h * real_size)
    end
    for index, child in ipairs(self.children or {}) do
      if child._control == nil then
        child._scale = scale
        child:set_relative_size(size, not_scale_font)
        child:set_position(child.x * real_size, child.y * real_size)
      end
    end
  end,
  set_normal_image = function(self, image_path, flag)
    if self._id == nil or self._id == 0 then
      return
    end
    if self._normal_image_inited and self.normal_image == image_path then
      return
    end
    self._normal_image_inited = true
    if false and image_path:find("^https?://") then
      self._url_image = image_path
      if not u2a then
        u2a = Plugins.unicode.u2a
      end
      local fix = image_path:match(".*%.(.-)$"):lower()
      local fname = hex(sha1(image_path)) .. "." .. fix
      local path = japi.GetWar3Path() .. "\\" .. mapPath("resource", fname)
      local callback = function(path)
        if japi.fileExist(u2a(path)) == 1 and #(storm.load(mapPath("resource", fname)) or "") > 0 then
          image_path = u2a(mapPath("resource", fname))
          if image_path:match("png$") then
            if not japi.png2tga_file(Plugins.unicode.u2a(image_path)) then
              log.warn("图片转换失败", image_path)
              image_path = "黑50.blp"
            else
              image_path = image_path:gsub("png$", "tga")
            end
          end
          print("设置网图" .. image_path)
        else
          image_path = "黑50.blp"
        end
        self:set_normal_image(image_path, flag)
      end
      if japi.fileExist(u2a(path)) == 1 then
        callback(path)
      else
        download(image_path, fname, callback)
      end
      return
    end
    self.normal_image = image_path
    if image_path == "" then
      image_path = "core\\Transparent.blp"
    end
    japi.FrameSetTexture(self._id, image_path, flag or 0)
  end,
  update_normal_image = function(self)
    if self._id == nil or self._id == 0 then
      return
    end
    local image = self.normal_image or ""
    self.normal_image = ""
    self:set_normal_image(image)
  end,
  set_tooltip = function(self, tip, x, y, width, height, font_size, offset)
  end,
  remove_tooltip = function()
  end,
  get_this_class = function(self)
    local metatable = getmetatable(self)
    return metatable.__index
  end,
  get_parent_class = function(self)
    local class = self:get_this_class()
    if class ~= nil then
      local metatable = getmetatable(class)
      return metatable.__index
    end
    return nil
  end,
  point_in_rect = function(self, x, y)
    local ox, oy = self:get_real_position()
    local flag = false
    if self.polygon_pos then
      local tbl = self.polygon_pos
      local n = #tbl
      local count = 0
      local p1, p2
      for i = 1, n do
        p1 = tbl[i]
        p2 = tbl[i % n + 1]
        if y < p1[2] + oy ~= (y < p2[2] + oy) and x < (p2[1] - p1[1]) * (y - p1[2] - oy) / (p2[2] - p1[2]) + p1[1] + ox then
          count = count + 1
        end
      end
      flag = count % 2 ~= 0
    else
      flag = x >= ox and y >= oy and x <= ox + self.w and y <= oy + self.h
    end
    if flag then
      local parent = self.parent
      while parent do
        if parent._view_port_flag then
          if not parent:point_in_rect(x, y) then
            flag = false
          end
          break
        end
        parent = parent.parent
      end
    end
    return flag
  end,
  get_root_control = function(self)
    local root = self
    for i = 1, 1000 do
      if root.parent then
        root = root.parent
      else
        break
      end
    end
    return root
  end,
  trun_show = function (self)
    if self.is_show then
      self:hide()
    else
      self:show()
    end
  end,
  get_stack_count = function(self)
    local stack = 0
    local root = self
    for i = 1, 1000 do
      if root.parent then
        stack = stack + 1
        root = root.parent
      else
        break
      end
    end
    return stack
  end,
  get_real_position = function(self)
    local ox, oy = 0, 0
    local object = self
    while object ~= nil do
      ox = ox + (object.x or 0)
      oy = oy + (object.y or 0)
      if object.parent and not object.is_scroll_static and not object.is_scroll_button then
        oy = oy - (object.parent.scroll_y or 0)
        ox = ox - (object.parent.scroll_x or 0)
      end
      object = object.parent
    end
    return ox, oy
  end,
  set_real_position = function(self, x, y, anchor)
    if anchor then
      local offect_x, offect_y = self:get_anchor_offset(anchor)
      x = x + offect_x
      y = y + offect_y
    end
    local rx, ry = self:get_real_position()
    x = x - (rx - self.x)
    y = y - (ry - self.y)
    self:set_position(x, y)
  end,
  get_is_show = function(self)
    local object = self
    while object ~= nil do
      if object.is_show == false or object.scroll_hide then
        return false
      end
      object = object.parent
    end
    return true
  end,
  get_child_max_y = function(self, is_depth)
    local function find(object)
      local y = 0
      
      if object.children then
        for name, control in ipairs(object.children) do
          if control._id and y < control.y + control.h and not control.is_scroll_button and control.is_show then
            y = control.y + control.h
            if is_depth then
              y = y + find(control)
            end
          end
        end
      end
      return y
    end
    
    return find(self) + (self.extra_scroll_y or 15)
  end,
  get_child_max_h = function(self, is_depth)
    local function find(object)
      local y = 0
      
      if object.children then
        for name, control in ipairs(object.children) do
          if control._id and y < control.y + control.h and not control.is_scroll_button and control.is_show then
            y = control.h
            if is_depth then
              y = y + find(control)
            end
          end
        end
      end
      return y
    end
    
    return find(self)
  end,
  get_child_max_x = function(self, is_depth)
    local function find(object)
      local x = 0
      
      if object.children then
        for name, control in ipairs(object.children) do
          if control._id and x < control.x + control.w and not control.is_scroll_button and control.is_show then
            x = control.x + control.w
            if is_depth then
              x = x + find(control)
            end
          end
        end
      end
      return x
    end
    
    return find(self)
  end,
  get_child_max_w = function(self, is_depth)
    local function find(object)
      local x = 0
      
      if object.children then
        for name, control in ipairs(object.children) do
          if control._id and x < control.x + control.w and not control.is_scroll_button and control.is_show then
            x = control.w
            if is_depth then
              x = x + find(control)
            end
          end
        end
      end
      return x
    end
    
    return find(self)
  end,
  is_in_scroll_panel = function(self)
    local parent = self.parent
    if parent == nil then
      return false
    end
    local scroll = parent.scroll_button
    if scroll == nil then
      return false
    end
    if self == scroll or self == scroll._panel or self.is_scroll_static or self._control and self._control.is_scroll_static or self.parent.is_scroll_static then
      return false
    end
    local max_y = self.parent_max_y or parent:get_child_max_y()
    local max_x = self.parent_max_x or parent:get_child_max_x()
    local y = self.y - (parent.scroll_y or 0)
    local x = self.x - (parent.scroll_x or 0)
    if (0 > y + self.h or y > parent.h) and self ~= scroll then
      self.scroll_hide = true
      japi.FrameShow(self._id, false)
      if scroll._id then
        scroll:show()
      else
        scroll.is_show = true
      end
      if parent.scroll_bg then
        if parent.scroll_bg._id then
          parent.scroll_bg:show()
        else
          parent.scroll_bg.is_show = true
        end
      end
      if scroll.auto_size then
        local size = math.min(1, parent.h / max_y)
        local max_height = size * parent.h
        if scroll._id then
          scroll:set_control_size(scroll.w, math.max(64, max_height))
        else
          scroll.h = math.max(64, max_height)
        end
      end
      return false
    elseif (0 > x + self.w or x > parent.w) and self ~= scroll then
      self.scroll_hide = true
      japi.FrameShow(self._id, false)
      if scroll._id then
        scroll:show()
      else
        scroll.is_show = true
      end
      if parent.scroll_bg then
        if parent.scroll_bg._id then
          parent.scroll_bg:show()
        else
          parent.scroll_bg.is_show = true
        end
      end
      if scroll.auto_size then
        local size = math.min(1, parent.w / max_x)
        local max_width = size * parent.w
        scroll:set_control_size(scroll.w, math.max(64, max_width))
      end
      return false
    end
    if max_y < parent.h then
      if scroll._id then
        scroll:hide()
      else
      end
      if parent.scroll_bg and parent.scroll_bg._id then
        parent.scroll_bg:hide()
      else
      end
    end
    if self.is_show then
      self.scroll_hide = nil
      japi.FrameShow(self._id, true)
    end
    return false
  end,
  bind_unit_overhead = function(self, unit, anchor, bind_z)
    self.world_unit = unit
    self.bind_world = true
    if anchor then
      self.world_anchor = anchor
    end
    self.bind_z = bind_z
    ui.bind_world(self, true)
  end,
  set_world_position = function(self, x, y, z, anchor)
    self.world_x = x or 0
    self.world_y = y or 0
    self.world_z = z or 0
    self.bind_world = true
    if anchor then
      self.world_anchor = anchor
    end
    ui.bind_world(self, true)
  end,
  unbind_world = function(self)
    self.bind_world = false
    self.world_unit = nil
    self.world_anchor = "top"
    ui.bind_world(self, false)
  end,
  update_world_position = function(self)
    local control = self
    local unit = control.world_unit
    local x, y, z
    if unit then
      if unit.removed then
        if control.world_auto_remove then
          control:destroy()
        else
          control:hide()
        end
        return
      elseif unit:has_restriction("隐藏") or not unit:is_visible(game.player.self) then
        control:hide()
        return
      else
        local p = unit:get_point()
        x, y = p:get()
        z = p:getZ()
        z = z + unit:get_high()
        if control.bind_z then
          z = z + control.bind_z * unit:get_real_size()
        else
          z = z + message.unit_overhead(unit.handle) * unit:get_real_size()
        end
      end
    else
      x, y, z = control.world_x, control.world_y, control.world_z
    end
    local screen_x, screen_y, scale = ui.world_to_screen(x, y, z)
    
    if screen_x == nil or screen_x < 0 or screen_y < 40 or 1920 < screen_x or 808 < screen_y then
      control:hide()
    else
      control:show()
      local x = screen_x - control.w + (control.offect_x or 0)
      local y = screen_y - control.h + (control.offect_y or 0)
      control:set_real_position(x, y, control.world_anchor)
    end
  end,
  event_notify = function(self, event_name, ...)
    local object = self
    if not object.hide_has_event then
      while object ~= nil do
        if object.is_show == false then
          return
        end
        object = object.parent
      end
    end
    local ret = self:event_callback(event_name, ...)
    if self.sync_key then
      ui.add_event_sync(self, event_name, ...)
    end
    return ret
  end,
  event_callback = function(self, event_name, ...)
    local retval
    local func = self[event_name]
    if func then
      retval = func(self, ...)
    end
    if self.message_stop == true then
      return
    end
    if retval ~= nil then
      return retval
    end
    local object = self.parent
    while object ~= nil and retval == nil do
      local method = object[event_name]
      if method ~= nil then
        retval = method(object, self, ...)
      end
      object = object.parent
    end
    return retval
  end,
  get_anchor_offset = function(self, anchor, is_negation)
    anchor = anchor or 0
    anchor = class.text.align_map[anchor] or anchor
    if is_negation then
      anchor = math.abs(8 - anchor)
    end
    if anchor == 0 then
      return 0, 0
    elseif anchor == 1 then
      return self.w / 2, 0
    elseif anchor == 2 then
      return self.w, 0
    elseif anchor == 3 then
      return 0, self.h / 2
    elseif anchor == 4 then
      return self.w / 2, self.h / 2
    elseif anchor == 5 then
      return self.w, self.h / 2
    elseif anchor == 6 then
      return 0, self.h
    elseif anchor == 7 then
      return self.w / 2, self.h
    elseif anchor == 8 then
      return self.w, self.h
    end
    return 0, 0
  end,
  get_anchor_offset_position = function(self, anchor, is_negation)
    local x, y = self:get_real_position()
    local ox, oy = self:get_anchor_offset(anchor, is_negation)
    return x + ox, y + oy
  end,
  set_anchor_position = function(self, self_anchor, target, target_anchor, x, y)
    local self_x, self_y = self:get_anchor_offset(self_anchor)
    local target_x, target_y = target:get_anchor_offset_position(target_anchor)
    self:set_real_position(target_x - self_x + x, target_y - self_y + y)
  end,
  set_tooltip_follow = function(self, tooltip, anchor, offset_x, offset_y)
    local self_x, self_y = self:get_anchor_offset_position(anchor)
    local w, h = tooltip:get_anchor_offset(anchor, true)
    local x, y = self_x + (offset_x or 0), self_y + (offset_y or 0)
    x = x - w
    y = y - h
    x = math.max(0, math.min(1920 - tooltip.w, x))
    y = math.max(0, math.min(1080 - tooltip.h, y))
    tooltip:set_real_position(x, y)
  end,
  set_tooltip_followA = function(self, tooltip, anchor,anchor2, offset_x, offset_y)
    local self_x, self_y = self:get_anchor_offset_position(anchor)
    local w, h = tooltip:get_anchor_offset(anchor2, true)
    local x, y = self_x + (offset_x or 0), self_y + (offset_y or 0)
    x = x - w
    y = y - h
    x = math.max(0, math.min(1920 - tooltip.w, x))
    y = math.max(0, math.min(1080 - tooltip.h, y))
    tooltip:set_real_position(x, y)
  end,
  fade_hide = function(self, time)
    if not self._id then
      return
    end
    time = time or 0.5
    time = time * 1000
    local old_alpha = self:get_alpha()
    if self.is_show == false then
      return
    end
    if self._doing_animation then
      if not self._animation_queue then
        self._animation_queue = {}
      end
      table.insert(self._animation_queue, function()
        self:fade_hide(time)
      end)
      return
    end
    self.is_show = false
    self._doing_animation = true
    local cur_frame = 0
    local fps = math.floor(33.833333333333336)
    local frame = math.floor(0.5 + (time or 660) / fps)
    ui.timer_path("script\\ui\\base\\controls\\class.lua:1078")(fps, frame, function(timer)
      if not self._id then
        timer:remove()
        return
      end
      self:set_alpha(old_alpha - old_alpha * cur_frame / frame)
      cur_frame = cur_frame + 1
    end).on_remove = function(timer)
      if not self._id then
        return
      end
      self._doing_animation = false
      japi.FrameShow(self._id, false)
      self:set_alpha(old_alpha)
      if self._animation_queue and #self._animation_queue > 0 then
        table.remove(self._animation_queue, 1)()
      end
    end
  end,
  fade_destroy = function(self, time)
    if not self._id then
      return
    end
    time = time or 0.5
    time = time * 1000
    local old_alpha = self:get_alpha()
    if self.is_show == false then
      return
    end
    if self._doing_animation then
      if not self._animation_queue then
        self._animation_queue = {}
      end
      table.insert(self._animation_queue, function()
        self:fade_destroy(time)
      end)
      return
    end
    self.is_show = false
    self._doing_animation = true
    local cur_frame = 0
    local fps = 33
    local frame = math.floor(0.5 + (time or 660) / fps)
    ui.timer_path("script\\ui\\base\\controls\\class.lua:1114")(fps, frame, function(timer)
      if not self._id then
        timer:remove()
        return
      end
      self:set_alpha(old_alpha - old_alpha * cur_frame / frame)
      cur_frame = cur_frame + 1
    end).on_remove = function(timer)
      if not self._id then
        return
      end
      self._doing_animation = false
      self:destroy()
    end
  end,
  hide_to = function(self, data)
    if not self._id then
      return
    end
    if self.is_show == false then
      return
    end
    if self._doing_animation then
      if not self._animation_queue then
        self._animation_queue = {}
      end
      table.insert(self._animation_queue, function()
        self:hide_to(data)
      end)
      return
    end
    self._doing_animation = true
    local old_alpha = self:get_alpha()
    local old_size = self.relative_size or 1
    local old_x = self.x
    local old_y = self.y
    local size_min = data.size_min or 0.1
    local cur_frame = 0
    local fps = math.floor(1000 / (data.fps or 33))
    local frame = math.floor(0.5 + (data.time or 660) / fps)
    local fade = data.fade
    local x = data.x or 960.0
    local y = data.y or 540.0
    self.is_show = false
    game.timer_path("script\\ui\\base\\controls\\class.lua:1154")(fps, frame, function(timer)
      if not self._id then
        timer:remove()
        return
      end
      self:set_position(old_x + (x - old_x) * cur_frame / frame, old_y + (y - old_y) * cur_frame / frame)
      if fade then
        self:set_alpha(old_alpha - old_alpha * cur_frame / frame)
      else
        self:set_alpha(old_alpha)
      end
      self:set_relative_size(old_size + (size_min - old_size) * cur_frame / frame)
      cur_frame = cur_frame + 1
    end).on_remove = function(timer)
      if not self._id then
        return
      end
      self._doing_animation = false
      if data.destroy then
        self:destroy()
      else
        japi.FrameShow(self._id, false)
        self:set_position(old_x, old_y)
        self:set_alpha(old_alpha)
        self:set_relative_size(old_size)
        if self._animation_queue and #self._animation_queue > 0 then
          table.remove(self._animation_queue, 1)()
        end
      end
    end
  end,
  show_from = function(self, data)
    if not self._id then
      return
    end
    if self.is_show then
      return
    end
    if self._doing_animation then
      if not self._animation_queue then
        self._animation_queue = {}
      end
      table.insert(self._animation_queue, function()
        self:show_from(data)
      end)
      return
    end
    self._doing_animation = true
    local old_alpha = self:get_alpha()
    local old_size = self.relative_size or 1
    local old_x = self.x
    local old_y = self.y
    local size_min = data.size_min or 0.1
    self:set_alpha(0)
    self:set_relative_size(size_min)
    local cur_frame = 0
    local fps = math.floor(1000 / (data.fps or 33))
    local frame = math.floor(0.5 + (data.time or 660) / fps)
    local fade = data.fade
    local x = data.x or 960.0
    local y = data.y or 540.0
    self.is_show = true
    japi.FrameShow(self._id, true)
    ui.timer_path("script\\ui\\base\\controls\\class.lua:1214")(fps, frame, function(timer)
      if not self._id then
        timer:remove()
        return
      end
      self:set_position(x + (old_x - x) * cur_frame / frame, y + (old_y - y) * cur_frame / frame)
      if fade then
        self:set_alpha(old_alpha * cur_frame / frame)
      else
        self:set_alpha(old_alpha)
      end
      self:set_relative_size(size_min + (old_size - size_min) * cur_frame / frame)
      cur_frame = cur_frame + 1
    end).on_remove = function(timer)
      if not self._id then
        return
      end
      self._doing_animation = false
      self:set_position(old_x, old_y)
      self:set_alpha(old_alpha)
      self:set_relative_size(old_size)
      if self._animation_queue and #self._animation_queue > 0 then
        table.remove(self._animation_queue, 1)()
      end
    end
  end,
  set_ignore_trackevents = function(self, bool)
    self.ignore = bool
    japi.FrameSetIgnoreTrackEvents(self._id, bool)
  end,
  set_view_port = function(self, bool)
    self._view_port_flag = bool
    japi.FrameSetViewPort(self._id, bool)
  end
}
