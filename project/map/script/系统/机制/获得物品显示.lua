local item_view
local showing = {}
local waiting = {}
local base_x, base_y = 797*0.72, 190*0.72
item_view = extends(class.panel)({
  icon_cur_y = -1,
  icon_target_y = -1,
  icon_moving = false,
  create = function(art, text, min, must_show)
    min = tonumber(min)
    local num = #showing
    local interval = math.range(22 - #showing - #waiting, 4, 16)
    if num == 0 then
      local x, y
      y = base_y - 45
      x = base_x
      local b = class.texture:builder({
        x = x,
        y = y + 20,
        w = 330,
        h = 1,
        normal_image = "UI\\image\\提示框背景.blp",
        alpha = 0.1
      })
      local t = class.texture:builder({
        x = x + 140.0,
        y = y + 7.5 + 5,
        w = 50,
        h = 25,
        normal_image = "UI\\image\\提示框字体-获得.blp",
        alpha = 0
      })
      local timer = game.timer_path("script\\界面\\预置\\获得物品显示.lua:38")(16, 10, function(timer)
        t:set_alpha((timer.looped + 1) * 0.07)
        b:set_height((timer.looped + 1) * 4)
        b:set_position(b.x, y + 20 - (timer.looped + 1) * 2)
      end)
      
      function timer.on_remove()
        timer = game.wait_path("script\\界面\\预置\\获得物品显示.lua:44")(1600, function()
          timer = game.timer_path("script\\界面\\预置\\获得物品显示.lua:45")(16, 10, function(timer)
            t:set_alpha(0.7 - (timer.looped + 1) * 0.07)
            b:set_height(40 - (timer.looped + 1) * 4)
            b:set_position(b.x, y + (timer.looped + 1) * 2)
          end)
          
          function timer.on_remove()
            t:destroy()
            b:destroy()
          end
        end)
      end
    end
    local self
    if num < 5 then
      local x, y
      if 0 < num then
        y = showing[#showing].y + 45
      else
        y = base_y + 45 * num
      end
      x = base_x
      self = class.panel:builder({
        x = x,
        y = y,
        w = 330,
        h = 40,
        __index = item_view,
        icon_cur_y = y,
        icon_cur_height = 40,
        min_show_time = min or 0,
        ani_interval = interval
      })
      self.showing_ani = true
      self.back_texture = self:add_texture("UI\\image\\提示框背景.blp", 0, 0, 330, 40)
      self.icon = self:add_texture(art, 75, -9, 58, 58)
      self.text = self:add_text(text, 88, 0, 100, 40, 13, "left", true)
      self.high_light = self:add_texture("UI\\image\\提示框背景-白.blp", 0, 19, 330, 2)
      self.text:set_alpha(0)
      self.high_light:set_alpha(0)
      self.back_texture:set_alpha(0)
      self.icon:set_alpha(0)
      game.timer_path("script\\界面\\预置\\获得物品显示.lua:86")(self.ani_interval, 20, function(timer)
        if timer.looped < 10 then
          self.text:set_position(88 + 4 * (timer.looped + 1), self.text.y)
          self.text:set_alpha(0.1 * (timer.looped + 1))
          self.icon:set_position(88 - 1.3 * (9 - timer.looped), 4 - 1.3 * (9 - timer.looped))
          self.icon:set_alpha(0.1 * (timer.looped + 1))
          self.icon:set_control_size(32 + 2.6 * (9 - timer.looped), 32 + 2.6 * (9 - timer.looped))
          self.high_light:set_position(self.high_light.x, 20 - 2 * (timer.looped + 1))
          self.high_light:set_control_size(330, 4 * (timer.looped + 1))
        elseif timer.looped < 14 then
          self.icon:set_position(88 + 1.3 * (timer.looped - 9), 4 + 1.3 * (timer.looped - 9))
          self.icon:set_control_size(32 - 2.6 * (timer.looped - 9), 32 - 2.6 * (timer.looped - 9))
        elseif timer.looped < 18 then
          self.icon:set_position(88 + 1.3 * (17 - timer.looped), 4 + 1.3 * (17 - timer.looped))
          self.icon:set_control_size(32 - 2.6 * (17 - timer.looped), 32 - 2.6 * (17 - timer.looped))
        end
        if timer.looped < 8 then
          self.high_light:set_alpha(0.03 * (timer.looped + 1))
        elseif timer.looped < 16 then
          self.high_light:set_alpha(0.24 - 0.03 * (timer.looped - 8))
        elseif timer.looped == 16 then
          self.high_light:hide()
        end
        if timer.looped > 14 then
          self.back_texture:set_alpha(0.06 * (timer.looped - 14))
        end
      end)
      self.ui_type = "item_view"
      self.show_time = os.clock()
      table.insert(showing, self)
      if #showing == 1 then
        self:start_timer()
      end
    else
      if 50 < #waiting and not must_show then
        return
      end
      table.insert(waiting, {
        art,
        text,
        min
      })
    end
  end,
  start_timer = function(self)
    local removing, removed
    self.showing_timer = game.loop_path("script\\界面\\预置\\获得物品显示.lua:134")(self.ani_interval, function(timer)
      local t = os.clock()
      if self.is_hiding then
        if not removed and not removing then
          removing = game.timer_path("script\\界面\\预置\\获得物品显示.lua:140")(self.ani_interval, 6, function(timer)
            if timer.looped < 6 then
              self.back_texture:set_alpha(0.25 - 0.04 * (timer.looped + 1))
              self.back_texture:set_position(self.high_light.x, 3 * (timer.looped + 1))
              self.back_texture:set_control_size(330, 40 - 6 * (timer.looped + 1))
              self.icon:set_alpha(0.95 - 0.16 * (timer.looped + 1))
              self.text:set_alpha(0.95 - 0.16 * (timer.looped + 1))
              self.text:set_position(128 - 1.6 * (6 - timer.looped), self.text.y)
              self.icon:set_position(88 + 1.6 * (timer.looped + 1), 4 + 1.6 * (timer.looped + 1))
              self.icon:set_control_size(32 - 3.2 * (timer.looped + 1), 32 - 3.2 * (timer.looped + 1))
            end
          end)
          
          function removing.on_remove()
            removed = true
            removing = nil
            self:hide()
          end
        elseif removed == true and not removing then
          removed = game.timer_path("script\\界面\\预置\\获得物品显示.lua:159")(self.ani_interval, 6, function(timer)
            for index, view in ipairs(showing) do
              if 1 < index then
                view:set_position(view.x, view.y - 7.5)
              end
            end
          end)
          
          function removed.on_remove()
            self:remove()
          end
        end
      else
        local life_time = 2.2
        life_time = life_time - #waiting * 0.5
        if math.max(life_time, self.min_show_time) < t - self.show_time then
          self.is_hiding = true
          self.showing_timer:on_timer()
          return
        end
      end
    end)
  end,
  remove = function(self, flag)
    if self.removed then
      return
    end
    self.removed = true
    if self.showing_timer then
      self.showing_timer:remove()
      self.showing_timer = nil
    end
    table.removeValue(showing, self)
    self:destroy()
    if showing[1] then
      showing[1]:start_timer()
    end
    local new = table.remove(waiting, 1)
    if new then
      item_view.create(table.unpack(new))
    end
  end
})

function game.show_item_getting(art, text, min)
  item_view.create(art, text, min)
end

function game.player.__index:show_item_getting(art, text, min)
  if not self:is_self() then
    return
  end
  item_view.create(art, text, min)
end

do return end
local t
local event = {
  on_key_down = function(code)
    local str = KEY_STR[code]
    if str == "L" and not t then
      t = game.loop_path("script\\界面\\预置\\获得物品显示.lua:245")(20, function()
        for i = 1, game.rnd.async(1, 3) do
          if game.rnd.async:rand_bool() then
            game.show_item_getting(game.get_resource_art("金币"), S("物品数量显示文本", "金币", game.rnd.async(1, 10000000)))
          elseif game.rnd.async:rand_bool() then
            game.show_item_getting(game.get_resource_art("经验丹"), S("物品数量显示文本", "经验丹", game.rnd.async(1, 10000000)))
          else
            game.show_item_getting(game.get_resource_art("木材"), S("物品数量显示文本", "木材", game.rnd.async(1, 10000000)))
          end
        end
      end)
    end
  end,
  on_key_up = function(code)
    local str = KEY_STR[code]
    if str == "L" and t then
      t:remove()
      t = nil
    end
  end
}
ui.register_event(event)
