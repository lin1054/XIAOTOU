
local mt = game.buff["拖影"]
local japi = require("jass.japi")
local jass = require("jass.common")
mt.trigger_distance = 125         --每移动125个单位距离时，将生成一个影子
mt.pulse = 0.1                    --时间间隔
mt.cur_distance = 0               --当前英雄移动的距离，用于计算何时生成下一个影子
mt.shadow_on_start = false        --是否在Buff开始时立即生成影子
mt.shadow_life_time = 1           --影子的存在时间
mt.shadow_fade = true             --影子是否在消失时渐隐
mt.shadow_alpha = 25              --影子的透明度
mt.shadow_r = 0                   --影子RGB值
mt.shadow_g = 0
mt.shadow_b = 0
mt.clear_shadow_on_ending = false --Buff结束时是否清除所有影子
mt.hook_set_position = true       --是否挂钩英雄的set_position方法，以便在英雄移动时生成影子
mt.shadow_animation = nil         --影子的动画及其播放速度
mt.shadow_animation_speed = 1
local create_shadow = function(t, hero, point, face, life_time, fade, alpha, r, g, b, animation, animation_speed)
  local d = hero:get_owner():create_dummy("e00R", point, face)
  if d then
    table.insert(t, d)
    japi.SetUnitModel(d.handle, hero:get_model_file())
    local s = hero:get_real_size()
    jass.SetUnitScale(d.handle, s, s, s)
    d:set_high(hero:get_high())
    d:setColor(r, g, b, alpha)
    if animation then
      d:set_animation(animation)
      d:set_animation_speed(animation_speed)
    end
    d:wait_path("script\\data\\buff\\base\\拖影.lua:47")(life_time * 1000, function()
      table.removeValue(t, d)
      if not fade then
        d:remove()
      else
        d:timer_path("script\\data\\buff\\base\\拖影.lua:52")(100, 9, function()
          d:setAlpha(d:getAlpha() - alpha * 0.1)
        end).on_remove = function()
          d:remove()
        end
      end
    end)
  end
end

function mt:on_add()
  self.shadow = {}
  local hero = self.target
  self.last_point = hero:get_point()
  if self.shadow_on_start then
    create_shadow(self.shadow, hero, self.last_point, hero:get_facing(), self.shadow_life_time, self.shadow_fade, self.shadow_alpha, self.shadow_r, self.shadow_g, self.shadow_b, self.shadow_animation, self.shadow_animation_speed)
  end
  if self.hook_set_position then
    self.origin_set_position = rawget(hero, "set_position")
    if not self.origin_set_position then
      self.origin_set_position_mt = true
      self.origin_set_position = hero.set_position
    end
    rawset(hero, "set_position", function(...)
      self.origin_set_position(...)
      self:on_pulse()
    end)
  end
end

function mt:on_pulse()
  local hero = self.target
  local now_point = hero:get_point()
  local facing = self.last_point / now_point
  local distance = self.last_point * now_point
  while self.cur_distance + distance >= self.trigger_distance do
    self.last_point = self.last_point - {
      facing,
      self.trigger_distance - self.cur_distance
    }
    create_shadow(self.shadow, hero, self.last_point, facing, self.shadow_life_time, self.shadow_fade, self.shadow_alpha, self.shadow_r, self.shadow_g, self.shadow_b, self.shadow_animation, self.shadow_animation_speed)
    distance = distance - (self.trigger_distance - self.cur_distance)
    self.cur_distance = 0
  end
  if 0 < distance then
    self.cur_distance = distance
  end
end

function mt:on_remove()
  local hero = self.target
  if self.clear_shadow_on_ending then
    for _, dummy in ipairs(self.shadow) do
      dummy:remove()
    end
  end
  if self.hook_set_position then
    if self.origin_set_position_mt then
      rawset(hero, "set_position", nil)
    end
  else
    rawset(hero, "set_position", self.origin_set_position)
  end
end
