
local mt = game.unit.__index

--设置单位的动画 ani含字符串或数字索引
function mt:set_animation(ani, force)
  if force ~= true and not self:is_alive() then
    return
  end
  if type(ani) == "string" then
    jass.SetUnitAnimation(self.handle, self.animation_properties .. ani)
  else
    jass.SetUnitAnimationByIndex(self.handle, ani)
  end
end

--同上  但会从缓存的模型动作信息中寻找
function mt:set_animation_2(ani, force)
  if force ~= true and not self:is_alive() then
    return
  end
  if type(ani) == "string" then
    if util.model_info then
      local info = util.model_info(self:get_model_file())
      for index, value in ipairs(info) do
        if value.name:lower() == ani:lower() then
          jass.SetUnitAnimationByIndex(self.handle, value.id)
          return
        end
      end
    end
    jass.SetUnitAnimation(self.handle, ani)
  else
    jass.SetUnitAnimationByIndex(self.handle, ani)
  end
end

--为单位排队添加一个动画，动画会在当前动画之后播放
function mt:add_animation(ani, force)
  if force ~= true and not self:is_alive() then
    return
  end
  jass.QueueUnitAnimation(self.handle, ani)
end
--设置单位动画的播放速度
function mt:set_animation_speed(speed)
  jass.SetUnitTimeScale(self.handle, speed)
end

mt.animation_properties = ""
--为单位添加动画附加名，并记录这些属性 即恶魔猎手变身
function mt:add_animation_properties(name)
  jass.AddUnitAnimationProperties(self.handle, name, true)
  self.animation_properties = self.animation_properties .. name .. " "
end
--移除单位的动画附加名
function mt:remove_animation_properties(name)
  jass.AddUnitAnimationProperties(self.handle, name, false)
  self.animation_properties = self.animation_properties:gsub(name .. " ", "")
end

mt.red = 100
mt.green = 100
mt.blue = 100
mt.alpha = 100
--直接设置单位的RGB颜色和透明度  采用百数制
function mt:setColor(red, green, blue, alpha)
  self.red, self.green, self.blue = red, green, blue
  self.alpha = alpha or self.alpha
  if self.removed then
    return
  end
  local r, g, b, a = self.red, self.green, self.blue, self.alpha
  if self.color_mul then
    for i, v in ipairs(self.color_mul.r) do
      r = r * v / 100
    end
    for i, v in ipairs(self.color_mul.g) do
      g = g * v / 100
    end
    for i, v in ipairs(self.color_mul.b) do
      b = b * v / 100
    end
    for i, v in ipairs(self.color_mul.a) do
      a = a * v / 100
    end
  end
  jass.SetUnitVertexColor(self.handle,(math.range(math.floor(r * 2.55 + 0.5), 0, 255)) , (math.range(math.floor(g * 2.55 + 0.5), 0, 255)), (math.range(math.floor(b * 2.55 + 0.5), 0, 255)),(math.range(math.floor(a * 2.55 + 0.5), 0, 255)))
end

--基于已有RGB设置单位的RGB颜色和透明度2  采用乘法制[缩放 即50%的50%为25%]
function mt:set_color_2(red, green, blue, alpha)
  self.red = self.red * (red or 1)
  self.green = self.green * (green or 1)
  self.blue = self.blue * (blue or 1)
  self.alpha = self.alpha * (alpha or 1)
  if self.removed then
    return
  end
  local r, g, b, a = self.red, self.green, self.blue, self.alpha
  if self.color_mul then
    for i, v in ipairs(self.color_mul.r) do
      r = r * v / 100
    end
    for i, v in ipairs(self.color_mul.g) do
      g = g * v / 100
    end
    for i, v in ipairs(self.color_mul.b) do
      b = b * v / 100
    end
    for i, v in ipairs(self.color_mul.a) do
      a = a * v / 100
    end
  end
  jass.SetUnitVertexColor(self.handle, math.range(r * 2.55, 0, 255), math.range(g * 2.55, 0, 255), math.range(b * 2.55, 0, 255), math.range(a * 2.55, 0, 255))
end


--设置单位自身的透明度
function mt:setAlpha(alpha)
  self.alpha = alpha
  if self.removed then
    return
  end
  local r, g, b, a = self.red, self.green, self.blue, self.alpha
  if self.color_mul then
    for i, v in ipairs(self.color_mul.r) do
      r = r * v / 100
    end
    for i, v in ipairs(self.color_mul.g) do
      g = g * v / 100
    end
    for i, v in ipairs(self.color_mul.b) do
      b = b * v / 100
    end
    for i, v in ipairs(self.color_mul.a) do
      a = a * v / 100
    end
  end
  jass.SetUnitVertexColor(self.handle, math.range(r * 2.55, 0, 255), math.range(g * 2.55, 0, 255), math.range(b * 2.55, 0, 255), math.range(a * 2.55, 0, 255))
end

--用于在游戏单位的颜色上应用颜色乘法因子。它的工作方式包括添加、应用和移除颜色乘法因子
function mt:mulColor(r, g, b, a)
  --为空  初始化相关
  if not self.color_mul then
    self.color_mul = {
      r = {r},
      g = {g},
      b = {b},
      a = {a}
    }
  else  --添加新的数据到表中
    table.insert(self.color_mul.r, r)
    table.insert(self.color_mul.g, g)
    table.insert(self.color_mul.b, b)
    table.insert(self.color_mul.a, a)
  end
  --f：移除之前的颜色数据  在删除后调用sf进行刷新
  --sf：立即更新当前的颜色数据 并且调整颜色
  local removed, f, sf
  f, sf = function()
    if removed then
      return
    end
    removed = true
    table.removeValue(self.color_mul.r, r)
    table.removeValue(self.color_mul.g, g)
    table.removeValue(self.color_mul.b, b)
    table.removeValue(self.color_mul.a, a)
    sf()
  end, function()
    if self.removed then
      return
    end
    local r, g, b, a = self.red, self.green, self.blue, self.alpha
    for i, v in ipairs(self.color_mul.r) do
      r = r * v / 100
    end
    for i, v in ipairs(self.color_mul.g) do
      g = g * v / 100
    end
    for i, v in ipairs(self.color_mul.b) do
      b = b * v / 100
    end
    for i, v in ipairs(self.color_mul.a) do
      a = a * v / 100
    end
    jass.SetUnitVertexColor(self.handle, math.range(r * 2.55, 0, 255), math.range(g * 2.55, 0, 255), math.range(b * 2.55, 0, 255), math.range(a * 2.55, 0, 255))
  end
  sf()
  return f
end

--获取透明度
function mt:getAlpha()
  return self.alpha
end
