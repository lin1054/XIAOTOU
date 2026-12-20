local console = {}
local types = {
  ["小地图按钮"] = "FrameGetMinimapButton",
  ["小地图"] = "FrameGetMinimap",
  ["头像模型"] = "FrameGetPortrait",
  ["技能按钮"] = "FrameGetCommandBarButton",
  ["物品按钮"] = "FrameGetItemBarButton",
  ["头像图标"] = "FrameGetHeroBarButton",
  ["血条"] = "FrameGetHeroHPBar",
  ["蓝条"] = "FrameGetHeroManaBar",
  ["提示框"] = "FrameGetTooltip",
  ["控制台"] = "FrameGetSimpleConsole",
  ["物品栏背景"] = "FrameGetItemBackground",
  ["物品栏背景图片"] = "FrameGetItemBackgroundTexture",
  ["物品栏"] = "FrameGetItemBar",
  ["聊天消息"] = "FrameGetChatMessage",
  ["单位消息"] = "FrameGetUnitMessage",
  ["按钮冷却模型"] = "FrameGetButtonCooldownModel"
}
local controls = {}

function console.get(name, ...)
  local args = {
    ...
  }
  local row = args[1]
  local column = args[2]
  local func_name = types[name]
  if func_name == nil then
    print(name, "函数名是空的")
    return
  end
  local key = string.format("%s%s%s", name, tostring(row or ""), tostring(column or ""))
  local object = controls[key]
  if object == nil then
    local control_id = japi[func_name](row, column)
    if control_id == nil or control_id == 0 then
      print("获取id是0", name)
      return
    end
    object = extends(class.button)({
      _id = control_id,
      w = 0,
      normal_image = 'xx.blp',
      h = 0
    })
    if name == "血条" or name == "蓝条" then
      function object:set_position(x, y)
        self.x = x
        
        self.y = y
        x = (x + self.w / 2) / 1920 * 0.8
        y = (1080 - y) / 1080 * 0.6
        japi.FrameSetPoint(self.id, 1, game_ui, 6, x, y)
      end
    elseif name == "头像模型" then
      function object:set_position(x, y)
        self.x = x
        
        self.y = y
        x = x / 1920 * 0.8
        y = (1080 - y - self.h) / 1080 * 0.6
        japi.FrameSetPoint(self.id, 6, game_ui, 6, x, y)
      end
    elseif name == "小地图" then
      function object:set_position(x, y)
        self.x = x
        
        self.y = y
        local ax = x / 1920 * 0.8
        local ay = (1080 - y - self.h) / 1080 * 0.6
        local bx = (x + self.w) / 1920 * 0.8
        local by = (1080 - y) / 1080 * 0.6
        japi.FrameSetPoint(self.id, 6, game_ui, 6, ax, ay)
        japi.FrameSetPoint(self.id, 2, game_ui, 6, bx, by)
      end
    elseif name == "技能按钮" then
      object.w = 200
      object.h = 200
      object.row = row
      object.column = column
      object.x = 1485 + column * 106
      object.y = 839 + (2 - row) * 82
      
      function object:set_position(x, y)
        if not object._FrameClearAllPoints then
         
          japi.FrameClearAllPoints(self._id)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
          japi.FrameGetHeight(self._id)
          japi.FrameSetPoint(self._id, 0, game_ui, 0, object.x / 1920 * 0.8, -object.y / 1080 * 0.6)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
        end
        japi.FrameSetPoint(self._id, 0, game_ui, 0, x / 1920 * 0.8, -y / 1080 * 0.6)
        self.x = x
        self.y = y
      end
      
      function object:set_control_size(w, h)
        if not object._FrameClearAllPoints then
          japi.FrameClearAllPoints(self._id)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
          japi.FrameGetHeight(self._id)
          japi.FrameSetPoint(self._id, 0, game_ui, 0, object.x / 1920 * 0.8, -object.y / 1080 * 0.6)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
        end
        japi.FrameSetSize(self._id, w / 1920 * 0.8, h / 1080 * 0.6)
        self.w = w
        self.h = h
      end
      
      function object:get_cooldown_model()
        if self.cooldown_model then
          return self.cooldown_model
        end
        local id = japi.FrameGetButtonCooldownModel(self._id)
        if id == 0 then
          log.warn("没有正在冷却的技能")
        end
        self.cooldown_model = extends(class.model)({
          _id = id,
          w = 64,
          h = 64
        })
        return self.cooldown_model
      end
      
      function object:set_cooldown_size(w, h)
        local scale_x = 0.019569565217391304 * w
        local scale_y = 0.021705882352941176 * h
        self.cooldown_model:set_scale(scale_x, scale_y, 1)
      end
      
      function object:set_cooldown_offset(x, y)
        self.cooldown_model:set_model_offset(x, y)
      end
    elseif name == "物品按钮" then
      object.num = row
      object.w = 78
      object.h = 59
      object.x = 1235 + row % 2 * 96
      object.y = 874 + math.floor(row / 2) * 69
      
      function object:set_position(x, y)
        if not object._FrameClearAllPoints then
          japi.FrameClearAllPoints(self._id)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
          japi.FrameGetHeight(self._id)
          japi.FrameSetPoint(self._id, 0, game_ui, 0, object.x / 1920 * 0.8, -object.y / 1080 * 0.6)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
        end
        japi.FrameSetPoint(self._id, 0, game_ui, 0, x / 1920 * 0.8, -y / 1080 * 0.6)
        self.x = x
        self.y = y
      end
      
      function object:set_control_size(w, h)
        if not object._FrameClearAllPoints then
          japi.FrameClearAllPoints(self._id)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
          japi.FrameGetHeight(self._id)
          japi.FrameSetPoint(self._id, 0, game_ui, 0, object.x / 1920 * 0.8, -object.y / 1080 * 0.6)
          japi.FrameSetSize(self._id, object.w / 1920 * 0.8, object.h / 1080 * 0.6)
        end
        local frame_w, frame_h = converScreenSize(w, h)
        japi.FrameSetSize(self._id, frame_w, frame_h)
        -- 控件记录仍保留设计像素，避免后续定位/冷却文字再次缩放尺寸。
        self.w = w
        self.h = h
      end
      
      function object:get_cooldown_model()
        if self.cooldown_model then
          return self.cooldown_model
        end
        local id = japi.FrameGetButtonCooldownModel(self._id)
        if id == 0 then
          log.warn("没有正在冷却的技能")
        end
        self.cooldown_model = extends(class.model)({
          _id = id,
          w = 64,
          h = 64
        })
        return self.cooldown_model
      end
      
      function object:set_cooldown_size(w, h)
        local scale_x = 0.023869565217391304 * w
        local scale_y = 0.024705882352941176 * h
        self.cooldown_model:set_scale(scale_x, scale_y, 1)
      end
      
      function object:set_cooldown_offset(x, y)
        self.cooldown_model:set_model_offset(x, y)
      end
    elseif name == "聊天消息" then
      function object:set_position(x, y)
        self.x = x
        
        self.y = y
        x = x / 1920 * 0.8
        y = -y / 1080 * 0.6
        japi.FrameSetPoint(self.id, 0, game_ui, 0, x, y)
      end
    elseif name == "单位消息" then
      function object:set_position(x, y)
        self.x = x
        
        self.y = y
        x = x / 1920 * 0.8
        y = -y / 1080 * 0.6
        japi.FrameSetPoint(self.id, 0, game_ui, 0, x, y)
      end
    elseif name == "提示框" then
      function object:set_position(x, y)
        self.x = x
        
        self.y = y
        x = (x - self.w * 1.5) / 1920 * 0.8
        y = -y / 1080 * 0.6
        japi.FrameSetPoint(self.id, 8, game_ui, 1, x, y)
      end
    elseif name == "按钮冷却模型" then
      object = extends(class.model)(object)
    end
    controls[key] = object
  end
  return object
end

return console
