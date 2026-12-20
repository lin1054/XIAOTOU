
local jass = require("jass.common")
local player = game.player
local dbg = require("jass.debug")
local texttag = {}
setmetatable(texttag, texttag)
local group = {}
local mt = {}
texttag.__index = mt
mt.SHOW_NONE = 0
mt.SHOW_ALL = 1
mt.SHOW_SELF = 2
mt.SHOW_ALLY = 4
mt.SHOW_FOG = 8
mt.type = "texttag"
mt.handle = jass.ConvertUnitState(0)
mt.player = player[16]
mt.string = "无文本"
mt.size = 10
mt.position = game.point(0, 0)
mt.zoffset = 0
mt.speed = 0
mt.angle = 90
mt.red = 100
mt.green = 100
mt.blue = 100
mt.alpha = 100
mt.life = 3
mt.fade = 2
mt.permanent = false
mt.show = texttag.SHOW_ALL
mt.target = nil
mt.jump_size = 10
mt.jump_speed = 0
mt.jump_a = 0

function mt:setText(string, size)
  if string then
    self.string = string
  end
  jass.SetTextTagText(self.handle, string or self.string, (size or self.size) * 0.0023)
end

function mt:set_position(position)
  jass.SetTextTagPos(self.handle, (position or self.position):get_point():get())
end

function mt:setColor(red, green, blue, alpha)
  jass.SetTextTagColor(self.handle, (red or self.red) * 2.55, (green or self.green) * 2.55, (blue or self.blue) * 2.55, (alpha or self.alpha) * 2.55)
end

function mt:setSpeed(angle, speed)
  local angle = angle or self.angle
  local speed = speed or self.speed
  jass.SetTextTagVelocity(self.handle, speed * 0.071 * math.cos(angle) / 128, speed * 0.071 * math.sin(angle) / 128)
end

function mt:set_life_time(fade, life)
  jass.SetTextTagFadepoint(self.handle, fade or self.fade)
  jass.SetTextTagLifespan(self.handle, life or self.life)
end

function mt:setPermanent(permanent)
  jass.SetTextTagPermanent(self.handle, permanent or self.permanent)
end

function mt:setPlayer(player)
  if player then
    self.player = player
  end
end

local has_flag = function(flag, bit)
  return flag % (bit * 2) - flag % bit == bit
end

function mt:setShow(show)
  local show = show or self.show
  local flag = false
  local is_visible = function()
    if self.target then
      return self.target:is_visible(player.self)
    else
      return player.self:is_visible(self.position)
    end
  end
  if has_flag(show, texttag.SHOW_FOG) or is_visible() then
    if has_flag(show, texttag.SHOW_ALL) then
      flag = true
    elseif has_flag(show, texttag.SHOW_SELF) and player.self == self.player then
      flag = true
    elseif has_flag(show, texttag.SHOW_ALLY) and not self.player:is_enemy(player.self) then
      flag = true
    end
  end
  if show == texttag.SHOW_NONE then
    flag = false
  end
  jass.SetTextTagVisibility(self.handle, flag)
  return flag
end

function texttag:__call(texttag)
  setmetatable(texttag, self)
  texttag.handle = jass.CreateTextTag()
  texttag:setText()
  texttag:set_position()
  texttag:setColor()
  texttag:setSpeed()
  if not texttag.permanent then
    texttag:set_life_time()
  end
  texttag:setPermanent()
  if texttag.target then
    group[#group + 1] = texttag
  end
  texttag:setShow()
  return texttag
end

function mt:remove()
  if self.removed then
    return
  end
  self.removed = true
  jass.DestroyTextTag(self.handle)
  self.handle = nil
  table.removeValue(group, self)
end

function mt:jump(speed, a)
  self.jump_size = self.size
  self.jump_speed = speed
  self.jump_a = a
end

function mt:move()
  local target = self.target
  if target then
    if self.jump_speed ~= 0 then
      self.jump_speed = self.jump_speed + self.jump_a
      self.jump_size = self.jump_size + self.jump_speed
      self:setText(self.string, self.jump_size)
      self.zoffset = self.zoffset + self.jump_speed
      if self.jump_size < self.size then
        self:setText(self.string, self.size)
        self.jump_speed = 0
      end
    end
    local p = target:get_point()
    p.z = self.zoffset
    self:set_position(p)
    self:setShow()
  end
end

function texttag.init()
  texttag.group = group
end

function texttag.update()
  for _, tt in ipairs(group) do
    tt:move()
  end
end

game.texttag = texttag
return texttag
