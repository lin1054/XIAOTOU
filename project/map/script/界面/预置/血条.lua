local unit_init = function(unit)
  game.wait_path("script\\界面\\预置\\血条.lua:4")(10, function()
    if not unit:is_type("显血") and (unit:is_type("不显血") or ((unit:get_owner():is_player() and unit:is_hero()))) then
      japi.SetUnitPressUIVisible(unit.handle, false)
    end
    if unit.removed then
      return
    end
    if unit:get_owner():is_player() and unit:is_hero() then
      unit:UI_add_hp_bar()
    end
  end)
end
game.instance:event_path("script\\界面\\预置\\血条.lua:21")("单位-创建")(function(trg, unit)
  unit_init(unit)
end)
if game.hotfix_loading then
  for index, unit in ipairs(game.unit.all_units_list) do
    unit_init(unit)
  end
end
game.instance:event_path("script\\界面\\预置\\血条.lua:32")("技能-施法开始")(function(trg, unit, skl)
  local u = skl.owner
  if not u then
    return
  end
  local t = skl.cast_start_time + skl.cast_channel_time + skl.cast_shot_time
  if t <= 0 then
    return
  end
  local bar = class.panel:builder({
    w = 1,
    h = 1,
    parent = game.ui_hp_bar_parent.l4,
    bar = {
      type = "model",
      model = "UI\\effect\\CastBar.mdx",
      x = 0,
      y = 45 * 1.125,
      scale_x = 0.15 * 1.5,
      scale_y = 0.3 * 1.125,
      animation_loop = true,
      animation_index = 0,
      speed = 23467 / (t * 1000)
    }
  })
  unit:event_path("script\\界面\\预置\\血条.lua:55")("技能-施法结束")(function(trg, _, skl)
    if skl:is(skl) then
      trg:remove()
      bar:destroy()
    end
  end)
  bar:bind_unit_overhead(u)
end)
local bar_list = {
  hero = {},
  boss = {},
  elite = {},
  normal = {}
}

function set_idle_bar(bar)
  if not bar._id then
    return
  end
  bar:unbind_world()
  bar:hide()
  table.insert(bar_list[bar.bar_type], bar)
end

local fade_speed = 0.8
local fps_boss_or_hero = 33
local fps_normal = 55
-- Keep each bar's own due time while sharing the UI timer/diagnostic wrapper.
-- Only presentation is scheduled here; no local visibility changes game state.
local hp_updates, hp_clock = {}, nil
local ready_updates = {}
local in_hp_update = false
local function hp_now()
  return math.ceil(os.clock() * 1000)
end
local function hp_frame()
  return ui.timer_frame and ui.timer_frame() or hp_now()
end
local function hp_error(message)
  error_handle('血条更新:' .. tostring(message), true)
end
local function add_hp_update(unit, callback, started_at, due_base)
  local interval = (unit:is_hero() or unit:is_type('首领')) and fps_boss_or_hero or fps_normal
  local record = {interval = interval, timeout = interval, callback = callback, last_wakeup = started_at}
  record.next_due = due_base + interval
  hp_updates[record] = true
  function record:remove()
    if self.removed then return end
    self.removed = true
    hp_updates[self] = nil
    if self.on_remove then self:on_remove() end
    if not next(hp_updates) and hp_clock then
      local clock = hp_clock
      hp_clock = nil
      clock:remove()
    end
  end
  if not hp_clock then
    hp_clock = ui.loop_path('script\\界面\\预置\\血条.lua:共享更新')(math.max(1, record.next_due - hp_frame()), function(clock)
      in_hp_update = true
      local now = clock.last_wakeup or hp_now()
      local low_fps = game.GetFps() <= game.config['低帧率阈值']
      local count = 0
      for entry in pairs(hp_updates) do
        if not entry.removed and entry.next_due <= now then
          count = count + 1
          ready_updates[count] = entry
        end
      end
      for index = 1, count do
        local entry = ready_updates[index]
        ready_updates[index] = nil
        if not entry.removed then
          entry.interval = now - entry.last_wakeup
          entry.last_wakeup = now
          -- A failing bar must not prevent unrelated bars from refreshing.
          xpcall(entry.callback, hp_error, entry, low_fps)
          if not entry.removed then entry.next_due = now + entry.timeout end
        end
      end
      in_hp_update = false
      if hp_clock ~= clock then return end
      local due
      for entry in pairs(hp_updates) do
        if not due or entry.next_due < due then due = entry.next_due end
      end
      clock.next_due = due
      clock.timeout = math.max(1, (due or now + 300) - now)
    end)
    hp_clock.next_due = record.next_due
    hp_clock.on_remove = function(clock)
      if hp_clock ~= clock then return end
      hp_clock = nil
      local pending = {}
      for entry in pairs(hp_updates) do pending[#pending + 1] = entry end
      for _, entry in ipairs(pending) do entry:remove() end
    end
  elseif not in_hp_update and record.next_due < hp_clock.next_due then
    hp_clock.next_due = record.next_due
    hp_clock.timeout = math.max(1, record.next_due - hp_frame())
    hp_clock:set_remaining(hp_clock.timeout)
  end
  return record
end
local set_bar_hp = function(self, unit, gt)
  local shield = unit:get("护盾")
  local life = math.max(1, unit:get("生命"))
  local max_life = math.max(unit:get("生命上限"), life)
  local speed1 = self.speed1
  local speed2 = self.speed2
  local thp = life + shield
  local cw, ow
  local aw = self.bar_width
  cw = math.max(self.life_texture.w, 1)
  ow = self.fade_texture.w
  if gt and 1 <= ow - cw then
    cw = math.floor(ow + (cw - ow) * (1 - (1 - speed2) ^ (gt / 16)))
    if 1 > math.abs(cw - ow) then
      cw = ow
    end
  end
  self.fade_texture:set_width(math.max(1, cw))
  if max_life < thp then
    cw = math.max(aw * life / thp, 1)
  else
    cw = math.max(aw * life / max_life, 1)
  end
  ow = self.life_texture.w
  if gt then
    if 1 <= cw - ow then
      cw = math.ceil(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
      if 1 > math.abs(cw - ow) then
        cw = ow
      end
    elseif 1 <= ow - cw then
      cw = math.floor(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
      if 1 > math.abs(cw - ow) then
        cw = ow
      end
    end
  end
  self.life_texture:set_width(math.max(1, cw))
  if 0 < shield then
    cw = math.max(aw * math.min(1, thp / max_life), 1)
    ow = self.shield_texture.w
    if not self.shield_texture.is_show then
      ow = self.life_texture.w
    end
    if gt then
      if 1 <= cw - ow then
        cw = math.ceil(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
        if 1 > math.abs(cw - ow) then
          cw = ow
        end
      elseif 1 <= ow - cw then
        cw = math.floor(ow + (cw - ow) * (1 - (1 - speed1) ^ (gt / 16)))
        if 1 > math.abs(cw - ow) then
          cw = ow
        end
      end
    end
    self.shield_texture:set_width(math.max(1, cw))
    self.shield_texture:show()
  else
    self.shield_texture:hide()
  end
  if unit.remain_progress then
    self.remain_texture:set_width(math.range(self.bar_width * unit.remain_progress / 100, 1, self.bar_width))
    self.remain_texture:show()
  elseif unit.remain_timer and not unit.remain_timer.removed then
    local t = game.clock() - unit.remain_timer.create_frame
    local r = unit.remain_timer.interval
    local rate = 1 - t / r
    if rate <= 0 then
      self.remain_texture:hide()
    else
      self.remain_texture:set_width(math.range(self.bar_width * rate, 1, self.bar_width))
      self.remain_texture:show()
    end
  else
    self.remain_texture:hide()
  end
end

-- 说明跟随已有血条的世界投影和可见性，回收血条时一同隐藏。
local function update_monster_label(bar, unit)
  local label = bar.monster_label
  local value = unit.thief_overhead
  if not label then
    if not value or bar.bar_type == 'hero' then return end
    label = class.text:builder({
      parent = bar, x = (bar.w - 240) / 2, y = -64,
      w = 240, h = 60, text = '', font_size = 11,
      align = 'center', shadow = true, level = 7, is_show = false,
    })
    bar.monster_label = label
  end
  if value and unit.thief_resource_expires then
    value = value .. '|n|cffffd878剩余 ' .. math.max(0,math.ceil((unit.thief_resource_expires-game.clock())/1000)) .. ' 秒|r'
  end
  if value and unit:is_alive() and not unit.removed then
    if label.monster_text ~= value then label:set_text(value); label.monster_text = value end
    label:show()
  else
    if label.monster_text ~= nil then label:set_text(''); label.monster_text = nil end
    if label.is_show then label:hide() end
  end
end

function get_idle_bar(unit)
  local _ui_hp_bar, tp
  if unit:is_hero() then
    tp = "hero"
  elseif unit:is_type("首领") then
    tp = "boss"
  elseif unit:is_type("精英") then
    tp = "elite"
  else
    tp = "normal"
  end
  if bar_list[tp][1] then
    _ui_hp_bar = table.remove(bar_list[tp], 1)
  end
  if not _ui_hp_bar then
    if tp == "hero" then
      _ui_hp_bar = class.texture:builder({
        bar_type = "hero",
        x = 0,
        y = 0,
        w = 136 * 1.5,
        h = 34 * 1.125,
        normal_image = "UI\\panel\\新血条\\英雄血条1.tga",
        parent = game.ui_hp_bar_parent.l1,
        bar_width = 107 * 1.5,
        speed1 = 0.1,
        speed2 = 0.03,
        set_unit_data = function(self, unit, gt)
          if unit:has_restriction("无敌") or unit:has_restriction("免死") or unit:has_restriction("免伤") then
            self:set_normal_image("UI\\panel\\新血条\\英雄血条1.tga")
          else
            self:set_normal_image("UI\\panel\\新血条\\英雄血条1.tga")
          end
          self.level_text:set_text(tostring(unit:get_level()))
          local player = unit:get_owner()
          self.name_text:set_text(player:get_show_name())
          local title, color = player:get_title()
          if unit.shadow_hero then
            title = title .. "(分身)"
          end
          if color then
            self.title_text:set_color(color)
          else
            self.title_text:set_color(4294967295)
          end
          if title then
            self.title_text:set_text(title)
          end
          if #self.level_text.text <= 1 then
            self.level_text:set_font_size(10)
          else
            self.level_text:set_font_size(math.max(4, 9 - #self.level_text.text))
          end
          local mana_rate
          if unit:get("魔法上限") == 0 then
            mana_rate = 0
          else
            mana_rate = unit:get("魔法") / unit:get("魔法上限")
          end
          if mana_rate ~= 0 then
            self.mana_texture:set_width(math.max(1, self.bar_width * mana_rate))
            if not self.mana_texture.is_show then
              self.mana_texture:show()
            end
          elseif self.mana_texture.is_show then
            self.mana_texture:hide()
          end
          set_bar_hp(self, unit, gt)
        end,
        remain_texture = {
          type = "texture",
          x = 26 * 1.5,
          y = 30 * 1.125,
          w = 107 * 1.5,
          h = 4 * 1.125,
          alpha = 0.7,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 1,
          is_show = false
        },
        line_mask = {
          type = "texture",
          x = 38 * 1.5,
          y = 8 * 1.125,
          w = 82 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\英雄血条1_2.tga",
          level = 4
        },
        fade_texture = {
          type = "texture",
          x = 26 * 1.5,
          y = 6 * 1.125,
          w = 107 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条红填充.tga",
          level = 1
        },
        shield_texture = {
          type = "texture",
          x = 26 * 1.5,
          y = 6 * 1.125,
          w = 107 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 2,
          is_show = false
        },
        life_texture = {
          type = "texture",
          x = 26 * 1.5,
          y = 6 * 1.125,
          w = 107 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条绿填充.tga",
          level = 3
        },
        mana_texture = {
          type = "texture",
          x = 26 * 1.5,
          y = 20 * 1.125,
          w = 107 * 1.5,
          h = 4 * 1.125,
          normal_image = "UI\\panel\\新血条\\小血条蓝填充.tga",
          level = 1
        },
        title_text = {
          type = "text",
          text = "",
          font_size_auto = 8.5,
          color = 4294967295,
          y = -30 * 1.5,
          h = 7 * 1.125,
          align = "center",
          shadow = true,
          level = 5
        },
        name_text = {
          type = "text",
          text = "",
          font_size_auto = 8.5,
          color = 4294967295,
          y = -8 * 1.125,
          h = 7 * 1.125,
          align = "center",
          shadow = true,
          level = 5
        },
        level_text = {
          type = "text",
          text = "",
          font_size_auto = 10,
          color = 4294967295,
          x = 3 * 1.5,
          y = 4 * 1.125,
          w = 21 * 1.5,
          h = 23 * 1.125,
          align = "center",
          shadow = true,
          level = 5
        }
      })
    elseif tp == "boss" then
      _ui_hp_bar = class.texture:builder({
        bar_type = "boss",
        x = 0,
        y = 0,
        w = 160 * 1.5,
        h = 49 * 1.125,
        normal_image = "UI\\panel\\新血条\\BOSS血条1.tga",
        parent = game.ui_hp_bar_parent.l3,
        bar_width = 143 * 1.5,
        speed1 = 0.1,
        speed2 = 0.03,
        set_unit_data = function(self, unit, gt)
          self.top_text:set_text(unit:get_show_name())
          set_bar_hp(self, unit, gt)
        end,
        line_mask = {
          type = "texture",
          x = 26 * 1.5,
          y = 24 * 1.125,
          w = 109 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\BOSS血条2.tga",
          level = 5
        },
        remain_texture = {
          type = "texture",
          x = 8 * 1.5,
          y = 51 * 1.125,
          w = 143 * 1.5,
          h = 4 * 1.125,
          alpha = 0.7,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 1,
          is_show = false
        },
        fade_texture = {
          type = "texture",
          x = 8 * 1.5,
          y = 24 * 1.125,
          w = 143 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条橙填充.tga",
          level = 1
        },
        shield_texture = {
          type = "texture",
          x = 8 * 1.5,
          y = 24 * 1.125,
          w = 143 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 2,
          is_show = false
        },
        life_texture = {
          type = "texture",
          x = 8 * 1.5,
          y = 24 * 1.125,
          w = 143 * 1.5,
          h = 12 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条红填充.tga",
          level = 3
        },
        top_text = {
          type = "text",
          text = "",
          font_size_auto = 8.5,
          color = 4294967295,
          x = 55 * 1.5,
          y = 3 * 1.125,
          w = 50 * 1.5,
          h = 16 * 1.125,
          align = "center",
          shadow = true,
          level = 6
        }
      })
    elseif tp == "elite" then
      _ui_hp_bar = class.texture:builder({
        bar_type = "elite",
        x = 0,
        y = 0,
        w = 152 * 1.5,
        h = 23 * 1.125,
        normal_image = "UI\\panel\\新血条\\精英血条1.tga",
        parent = game.ui_hp_bar_parent.l2,
        bar_width = 143 * 1.5,
        speed1 = 0.1,
        speed2 = 0.03,
        set_unit_data = function(self, unit, gt)
          set_bar_hp(self, unit, gt)
        end,
        remain_texture = {
          type = "texture",
          x = 4 * 1.5,
          y = 25 * 1.125,
          w = 143 * 1.5,
          h = 4 * 1.125,
          alpha = 0.7,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 1,
          is_show = false
        },
        line_mask = {
          type = "texture",
          x = 22 * 1.5,
          y = 4 * 1.125,
          w = 109 * 1.5,
          h = 10 * 1.125,
          normal_image = "UI\\panel\\新血条\\精英血条2.tga",
          level = 5
        },
        fade_texture = {
          type = "texture",
          x = 4 * 1.5,
          y = 4 * 1.125,
          w = 143 * 1.5,
          h = 10 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条橙填充.tga",
          level = 1
        },
        shield_texture = {
          type = "texture",
          x = 4 * 1.5,
          y = 4 * 1.125,
          w = 143 * 1.5,
          h = 10 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 2,
          is_show = false
        },
        life_texture = {
          type = "texture",
          x = 4 * 1.5,
          y = 4 * 1.125,
          w = 143 * 1.5,
          h = 10 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条红填充.tga",
          level = 3
        }
      })
    else
      _ui_hp_bar = class.texture:builder({
        bar_type = "normal",
        x = 0,
        y = 0 * 1.125,
        w = 66 * 1.5,
        h = 7 * 1.125,
        normal_image = "UI\\panel\\新血条\\单位血条1.tga",
        parent = game.ui_hp_bar_parent.l4,
        bar_width = 64 * 1.5,
        speed1 = 0.1,
        speed2 = 0.03,
        set_unit_data = function(self, unit, gt)
          set_bar_hp(self, unit, gt)
        end,
        remain_texture = {
          type = "texture",
          x = 1 * 1.5,
          y = 9 * 1.125,
          w = 64 * 1.5,
          h = 3 * 1.125,
          alpha = 0.7,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 1,
          is_show = false
        },
        fade_texture = {
          type = "texture",
          x = 1 * 1.5,
          y = 1 * 1.125,
          w = 64 * 1.5,
          h = 5 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条红填充.tga",
          level = 1
        },
        shield_texture = {
          type = "texture",
          x = 1 * 1.5,
          y = 1 * 1.125,
          w = 64 * 1.5,
          h = 5 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条白填充.tga",
          level = 2,
          is_show = false
        },
        life_texture = {
          type = "texture",
          x = 1 * 1.5,
          y = 1 * 1.125,
          w = 64 * 1.5,
          h = 5 * 1.125,
          normal_image = "UI\\panel\\新血条\\血条绿填充.tga",
          level = 3
        }
      })
    end
    _ui_hp_bar.world_auto_remove = false

    function _ui_hp_bar:destroy()
      if self.world_unit then
        self.world_unit:UI_remove_hp_bar()
      end
      if game.hotfix_loading then
        return
      end
      log.error("尝试销毁血条")
    end
  end
  if unit:get_controller():is_self() then
    _ui_hp_bar.life_texture:set_normal_image("UI\\panel\\新血条\\血条黄填充.tga")
    _ui_hp_bar.fade_texture:set_normal_image("UI\\panel\\新血条\\血条红填充.tga")
  elseif unit:get_controller():is_ally(game.player.self) then
    _ui_hp_bar.life_texture:set_normal_image("UI\\panel\\新血条\\血条蓝填充.tga")
    _ui_hp_bar.fade_texture:set_normal_image("UI\\panel\\新血条\\血条红填充.tga")
  else
    _ui_hp_bar.life_texture:set_normal_image("UI\\panel\\新血条\\血条红填充.tga")
    _ui_hp_bar.fade_texture:set_normal_image("UI\\panel\\新血条\\血条橙填充.tga")
  end

  return _ui_hp_bar
end

function game.unit.__index:UI_add_hp_bar()
  local unit = self
  if unit.hide_hp_bar then
    return
  end
  if not unit._ui_hp_bar then
    local started_at, due_base = hp_now(), hp_frame()
    local bar = get_idle_bar(unit)
    unit._ui_hp_bar = bar
    bar:set_unit_data(unit, nil)
    update_monster_label(bar, unit)
    bar:bind_unit_overhead(unit)
    unit._ui_hp_bar_timer = add_hp_update(unit, function(timer, low_fps)
      local gt = timer.interval + (timer.exc or 0)
      timer.exc = gt % 16

      if low_fps == nil then low_fps = game.GetFps() <= game.config["低帧率阈值"] end
      if not low_fps then
        timer.timeout = (unit:is_hero() or unit:is_type("首领")) and fps_boss_or_hero or fps_normal
      else
        timer.timeout = 300
      end
      if unit.removed then
        unit._ui_hp_bar_timer:remove()
        return
      end
      if unit._ui_hp_bar and unit._ui_hp_bar.is_show then
        if not unit._ui_hp_bar._id then
          unit._ui_hp_bar = nil
          timer.on_remove = nil
          timer:remove()
          return
        end
        unit._ui_hp_bar:set_unit_data(unit, gt)
        update_monster_label(unit._ui_hp_bar, unit)
      end
    end, started_at, due_base)

    function unit._ui_hp_bar_timer.on_remove()
      unit._ui_hp_bar_timer = nil
      if unit._ui_hp_bar then
        set_idle_bar(unit._ui_hp_bar)
        unit._ui_hp_bar = nil
      end
    end
  end
end

function game.unit.__index:UI_remove_hp_bar()
  local unit = self
  if unit._ui_hp_bar_timer then
    unit._ui_hp_bar_timer:remove()
  end
end

game.instance:event_path("script\\界面\\预置\\血条.lua:661")("单位-死亡")(function(trg, unit)
  if unit._ui_hp_bar and unit._ui_hp_bar.bar_type ~= "hero" then
    unit:UI_remove_hp_bar()
  end
end)
