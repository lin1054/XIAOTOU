
local jass = require("jass.common")
local dbg = require("jass.debug")
local runtime = require("jass.runtime")
local math = math
local runtime = require("jass.runtime")
--lua相关基础函数
local xpcall = xpcall
local select = select
local setmetatable = setmetatable
local message = require("jass.message")
--消息处理列表和移动器表
local handle_list = message.create_list()
local mover_map = {}
setmetatable(mover_map, {__mode = "kv"})

--初始化相关移动器
game.mover = {}
game.mover.handle_list = handle_list
game.mover.mover_map = mover_map

--定义一个全局UUid变量 用于标识每个移动器
local cur_uuid = 0
--生成的唯一移动器UUID
function get_uuid()
  cur_uuid = cur_uuid + 1
  return cur_uuid + 1
end

local mover = {}
setmetatable(mover, mover)
--命中类型常量
mover.HIT_TYPE_NONE = ""
mover.HIT_TYPE_ENEMY = "敌人"
mover.HIT_TYPE_ALLY = "友方"
mover.HIT_TYPE_ALL = "别人"
--将这些常量赋值给游戏中的移动器对象
game.mover.HIT_TYPE_NONE = ""
game.mover.HIT_TYPE_ENEMY = "敌人"
game.mover.HIT_TYPE_ALLY = "友方"
game.mover.HIT_TYPE_ALL = "别人"


mover.FRAME = game.config["物理帧速率"]
local gchash = 0
--路径设置与报错信息
game.instance:event_path("script\\game\\map\\mover\\base.lua:60")("调试-获取运动器数量")(function(trg)
  return {
    total = cur_uuid,
    cur = #mover.mover_group
  }
end)

--定义相关对象属性和方法
mover.__index = {
  type = "mover",
  model = nil,
  click_ball = nil,
  effect = nil,
  missile = false,
  skill = nil,
  damage = 0,
  off_angle = 0,
  mover = nil,
  target = nil,
  rebound = nil,
  block = nil,
  super = nil,
  keep = false,
  speed = 0,
  accel = 0,
  max_speed = nil,
  min_speed = nil,
  time_scale = 1,
  moved = 0,
  max_distance = nil,
  angle = nil,
  face = nil,
  elevation = 0,
  move_count = 0,
  on_move_skip = 1,
  high = nil,
  target_high = nil,
  on_move = nil,
  on_hit = nil,
  on_remove = nil,
  on_block = nil,
  height = nil,
  height_c = 0,
  height_l = 0,
  moved_progress = 0,
  hit_type = "敌人",
  hit_area = nil,
  hit_same = false,
  hit_target = false,
  hit_unit = nil,
  do_reset_high = false,
  effect_mover = true,
  life_time = false,
  birth_time = nil,
  FRAME = game.config["物理帧速率"],
  paused = 0,

  --定义方法来移除路径阻塞
  remove_path_block = function(self)
  end,

  -- 定义方法来移除移动器
  remove = function(self, skip_remove)
    if self.removed then
      return
    end
    self.removed = true
    message.list_remove(handle_list, self.mover.handle)
    mover_map[self.mover.handle] = nil
    self:remove_path_block()
    if self.mover.movers then
      self.mover.movers[self] = nil
    end
    if not self.missile and self.do_reset_high then
      self.mover:add_high(-self.height_c - self.height_l)
    end
    if self.missile and self.model then
      self.mover:set_animation("death")
    end
    if self.on_remove then
      self:on_remove(self.mover)
    end
    if table.removeValue(mover.mover_group, self) > 0 then
    end
    if self.missile and not skip_remove then
      self.mover:kill()
      self.mover:removeAllEffects()
    end
    if not self.missile and self.effect then
      self.effect:remove()
    end
    mover.removed_mover[self] = self
  end,

  -- 定义方法来更新移动器的位置
  next = function(self)
    --检查生命周期是否超过
    if self.life_time and self.life_time * 1000 + self.birth_time < game.clock() then
      self:remove()
      return
    end
    --不是永久存在 或已死亡移除
    if not self.keep and not self.mover:is_alive() then
      self:remove()
      return
    end
    self:next()
    --处于暂停状态 结束
    if self.paused > 0 then
      return
    end
    --被移除  结束
    if self.removed then
      return
    end
    local point = self.mover:get_point(not not self.arc)
    --计算移动速度 更新速度 加速度 帧时间  时间缩放因子
    self.speed = math.max(0, self.speed + self.accel * self.FRAME * self.time_scale)
    --小于最低  高于最大进行相关限制
    if self.min_speed and self.speed < self.min_speed then
      self.speed = self.min_speed
    elseif self.max_speed and self.speed > self.max_speed then
      self.speed = self.max_speed
    end
    local speed = self.speed * self.FRAME * self.time_scale
    local height = 0
    --存在点击球？刷新位置和高度
    if self.click_ball then
      self.click_ball:set_position_mover(self.next_point, not self.block, self.super)
      self.click_ball:set_high(self.next_point[3], true)
    end
    --预计算下一移动点
    local next_point = game.point(self.next_point:get())
    if self.min_z then
      next_point[3] = math.max(next_point[3], self.min_z)
    end
    self.current_angle = point / next_point
    --预移动失败 则处理反弹逻辑
    if not self._set_pos(self.mover, next_point, not self.block, self.super) then
      --更新移动距离 若超过最大距离则移除
      if self.rebound then
        self.add_x = speed * math.cos(self.angle)
        self.add_y = speed * math.sin(self.angle)
        local point = self.mover:get_point()
        point = game.point(point[1] + self.add_x, point[2])
        if point:is_block() then
          self.angle = 180 - self.angle
          self.mover:set_facing(self.angle, true)
        else
          point = game.point(point[1], point[2] + self.add_y)
          if point:is_block() then
            self.angle = -self.angle
            self.mover:set_facing(self.angle, true)
          end
        end
        if self.on_block and self:on_block() then
          self:remove()
          return
        end

      elseif self.on_block then
        if self:on_block() then
          self:remove()
          return
        end
      elseif self.missile then
        self:remove()
        return
      end
      local x0, y0 = point:get()
      local x1, y1 = self.next_point:get()
      local p1 = game.point(x1, y0, next_point[3])
      local p2 = game.point(x0, y1, next_point[3])
      if not p1:is_block() then
        self._set_pos(self.mover, p1)
      elseif not p2:is_block() then
        self._set_pos(self.mover, p2)
      end
    end
    self.moved = self.moved + speed


    if self.max_distance and self.moved > self.max_distance then
      self:remove()
      return
    end

    --若存在高度控制器  则更新高度和进度
    if not self.high_controller then
      local progress
      if speed >= self.distance then
        progress = 1
      else
        progress = speed / self.distance
      end
      local target_high = self.target_high
      local height_n = (target_high - self.high) * progress
      if self.target then
        target_high = target_high + self.target:get_high()
        progress = speed / (self.target:get_point() * self.mover:get_point())
        height_n = (target_high - self.high) * progress
      end
      self.high = self.high + height_n
      height = height + height_n
      self.height_l = self.height_l + height_n
      if self.height then
        local progress = (1 - self.moved_progress) * progress
        self.moved_progress = self.moved_progress + progress
        local height_n = 4 * self.height * self.moved_progress * (1 - self.moved_progress)
        height = height + height_n - self.height_c
        self.height_c = height_n
      end
      self.mover:add_high(height)
      --若存在弧形运动  则计算当前弧度角度
      if self.arc then
        local a = -math.atan(height, speed)
        self.arc_current_angle = a
      end
    end
    --如果有碰撞检测 则检测与其他单位的碰撞
    if not self.check_hit then
      function self.check_hit(u)
        if not self.hit_target and u == self.target then
          return
        end
        if not self.hit_same then
          if not self.hited_units then
            self.hited_units = {}
          end
          if self.hited_units[u] then
            return
          end
          self.hited_units[u] = true
        end
        if self:isMissile() and u:event_dispatch("单位-即将被投射物击中", u, self) then
          self:remove()
        elseif self.on_hit and self:on_hit(u) then
          self:remove()
        end
      end
    end

    --如果存在碰撞区域 且定义碰撞事件 则进行碰撞检测
    if self.hit_area and self.on_hit then
      self.selector = game.selector():is_not(self.source)
      if self.hit_type == "敌人" then
        self.selector:is_enemy(self.source)
      elseif self.hit_type == "友方" then
        self.selector:is_ally(self.source)
      end
      if speed < self.hit_area or self.mover_type == "circle" then
        for _, u in self.selector:in_range(self.mover, self.hit_area):ipairs() do
          self.check_hit(u)
          if self.removed then
            return
          end
        end
      else
        for _, u in self.selector:in_line(point, self.angle, speed + self.hit_area, self.hit_area):ipairs() do
          self.check_hit(u)
          if self.removed then
            return
          end
        end
      end
    end
    --递增移动计数
    self.move_count = self.move_count + 1
    --达到指定间隔调用self:on_move方法处理移动事件
    if self.on_move and self.move_count % self.on_move_skip == 0 and self:on_move(self.mover, self.move_count) then
      self:remove()
      return
    end
    --如存在一次性回调  则执行这些回调并清空列表
    if self.callback_once then
      for i = 1, #self.callback_once do
        table.remove(self.callback_once, 1)(self, self.mover)
      end
      self.callback_once = nil
    end
  end,

--start可表明是起始点亦或是单位本体冲锋
  init = function(self)
    gchash = gchash + 1
    dbg.gchash(self, gchash)
    self.gchash = gchash
    if not self.source then
      self.source = self.mover
    end
    if not self.start then
      if self.mover then
        self.start = self.mover
      elseif self.source.type == "unit" then
        self.start = self.source:get_launch_point()
      else
        self.start = self.source
      end
    end
    if not self.high then
      self.high = self.start[3] or 0
    end
    if self.mover then
      self.high = self.high + self.mover:get_high()
    elseif self.start.type ~= "point" then
      self.high = self.high + self.start:get_high()
    end
    if self.arc and self.start and self.target then
      self.height = self.start:get_point() * self.target:get_point() * self.arc
    end
    self.birth_time = game.clock()
    return self:create()
  end,



  launch = function(self)
    assert(self.mover or self.start or self.source, "弹道没有来源")
    if self.mover and self.mover.type == "unit" and ((self.mover:has_restriction("禁锢")) or self.mover._follow_data) then
      if self.on_remove then
        self:on_remove(self.mover)
      end
      return
    end
    self:init()
    if not self.mover then
      if self.effect_mover then
        local point = (self.start or self.source):get_point()
        if self.effect_name then
          self.mover = game.effect_ex({
            red = self.red,
            green = self.green,
            blue = self.blue,
            alpha = self.alpha,
            name = self.effect_name,
            rotate = {
              0,
              0,
              self.face or self.angle or 0
            },
            point = point,
            high = self.high,
            _dummy_point = point:copy(),
            time = false
          })
        else
          self.mover = game.effect_ex({
            model = self.model,
            red = self.red,
            green = self.green,
            blue = self.blue,
            alpha = self.alpha,
            rotate = {
              self.rotateX or 0,
              self.rotateY or 0,
              self.face or self.angle or 0
            },
            point = point,
            size = self.size,
            pariticle_size = self.pariticle_size,
            high = self.high,
            speed = self.ani_speed,
            _dummy_point = point:copy(),
            static = self.static
          })
        end
        self._set_pos = self.mover.set_position
      else
        local p = game.player[16]
        if self.id then
          self.mover = game.player[16]:create_dummy(self.id, self.start, self.face or self.angle or 0)
        else
          self.mover = game.player[16]:create_dummy(mover.UNIT_ID, self.start, self.face or self.angle or 0)
        end
        if self.model then
          if game.config["隐藏所有特效"] == 1 then
            self.effect = self.mover:add_effect("origin", "")
          else
            self.effect = self.mover:add_effect("origin", self.model)
          end
        end
        if self.size then
          self.mover:set_size(self.size)
        end
        if self.pariticle_size then
          self.mover:set_pariticle_size(self.pariticle_size)
        end
        self.mover:set_high(self.high)
      end
      if self.skill == nil then
        print("============================")
        print(debug.traceback("运动没有关联技能!"))
      end
      self.missile = true
      if self.super == nil then
        self.super = true
      end
      if self.skill == nil then
        print("============================")
        print(debug.traceback("运动没有关联技能!"))
      end
      message.list_add(handle_list, self.mover.handle)
      mover_map[self.mover.handle] = self
    else
      self._set_pos = self.missile and self.mover.set_position_mover or self.mover.set_position
    end
    mover.add(self)
    if not self.mover.movers then
      self.mover.movers = {}
    end
    self.mover.movers[self] = true
    if self.mover:is_pause_mover() then
      self:pause()
    end
    return self
  end,


  update = function()
  end,


  isMissile = function(self)
    return self.missile
  end,


  get_moved = function(self)
    return self.moved
  end,


  is_skill = function(self)
    return self.skill
  end,


  pause = function(self, flag)
    if flag then
      self.paused = self.paused + 1
    else
      self.paused = self.paused - 1
    end
  end,


  get_point = function(self)
    if self.mover then
      return self.mover:get_point()
    end
    if self.next_point then
      return self.next_point
    end
    return (self.target or self.start or self.source):get_point()
  end,


  get_high = function(self)
    if self.mover then
      return self.mover:get_high()
    end
    if self.next_point then
      return self.next_point
    end
    return (self.target or self.start or self.source):get_high()
  end
}

function mover:on_finish()
  local on_finish = self.on_finish
  self.on_finish = nil
  if self.source and self.mover == self.source then
    self.source:event_notify("英雄-冲锋结束", self.source, self, self.skill)
  end
  if not self.removed and self.skill and self.source and self.skill.owner == self.source then
    self.source:event_notify("单位-技能弹道结束", self.source, self, self.skill)
  end
  if on_finish and on_finish(self, self.mover) then
    return
  end
  self:remove()
  return true
end

function mover.add(mover_data)
  mover_data._mover_uuid = get_uuid()
  table.insert(mover.mover_group, mover_data)
end

function mover.init()
  mover.UNIT_ID = "e001"
  mover.mover_group = {}
  mover.removed_mover = setmetatable({}, {__mode = "kv"})
end

local mover_move = function(flag)
  if flag then
    local error_mover = {}
    for index, mover_data in ipairs(mover.mover_group) do
      if mover_data.paused <= 0 and mover_data.instant_cal and not xpcall(mover.next, error_handle, mover_data) then
        error_mover[#error_mover + 1] = mover_data
      end
    end
    for index, mover_data in ipairs(error_mover) do
      table.removeValue(mover.mover_group, mover_data)
      mover_data:remove()
    end
    return
  end
  local error_mover = {}
  for index, mover_data in ipairs(mover.mover_group) do
    if mover_data.paused <= 0 and not mover_data.instant_cal and not xpcall(mover.next, error_handle, mover_data) then
      error_mover[#error_mover + 1] = mover_data
    end
  end
  for index, mover_data in ipairs(error_mover) do
    table.removeValue(mover.mover_group, mover_data)
    xpcall(mover_data.remove, error_handle, mover_data)
  end
end

function mover.move(flag)
  xpcall(mover_move, error_handle, flag)
end

local mover_hit = function()
  local error_mover = {}
  for index, mover_data in ipairs(mover.mover_group) do
    if mover_data.paused <= 0 and not xpcall(mover_data.checkHit, error_handle, mover_data) then
      error_mover[#error_mover + 1] = mover_data
    end
  end
  for index, mover_data in ipairs(error_mover) do
    table.removeValue(mover.mover_group, mover_data)
    xpcall(mover_data.remove, error_handle, mover_data)
  end
end

function mover.hit()
  xpcall(mover_hit, error_handle)
end

game.mover_class = mover
return mover
