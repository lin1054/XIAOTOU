-- local ui_config = game.load_json_file("UIconfig")
-- if ui_config["飘字开关"] == nil then
--   ui_config["飘字开关"] = game.config.open_damage_jump
-- end
local p = game.float_font_parent
local idie_list = {}
local get_idle_text = function(text)
  if idie_list[1] then
    idie_list[1]:set_text(text)
    return table.remove(idie_list, 1)
  end
  local t = class.text:builder({
    w = 100,
    h = 40,
    parent = p,
    text = text,
    font_size = 10,
    shadow = true,
    is_show = false,
    align = "center"
  })
  return t
end
local set_idle_text = function(text)
  table.insert(idie_list, text)
  text:hide()
  text:unbind_world()
end
local reference = require '界面.预置.参考漂浮文字'
local lists = {}
local heal_size = 0.5
function ui.get_jumptext_count() return #lists + reference.count() end
local action = {
  ["伤害"] = reference.damage,
  ["文本"] = function(data)
    local t = get_idle_text(data.text)
    t:set_font_size(10 * (data.size or 0.5))
    local v = game.rnd.async(-50, 50)
    local h = game.rnd.async(-50, 50)
    t:set_world_position((data.point - {
      0,
      v - 80 + (0 / 2 + 1) * 5,
      h - (math.abs(0 / 2 - 12) + 1) * 5 + 105
    }):get())
    game.timer_path("script\\界面\\预置\\UI飘字.lua:209")(16, 66, function(timer)
      if game.GetFps() > game.config["低帧率阈值"] then
        timer.timeout = 16
      else
        local c = timer.looped
        timer.looped = math.min(64, c + 4)
        timer.timeout = math.max(1, 16 * (1 + timer.looped - c))
      end
      t:set_world_position((data.point - {
        0,
        v - 80 + (timer.looped / 2 + 1) * 5,
        h - (math.abs(timer.looped / 2 - 12) + 1) * 5 + 105
      }):get())
      if japi.DzFrameSetFont then
        japi.DzFrameSetFont(t._id, "resource\\fonts.ttf", (14 - (math.abs(timer.looped / 2 - 15) + 1) * 0.5) * heal_size * 2 / 1000, 0)
      else
        japi.FrameSetTextFont(t._id, "resource\\fonts.ttf", math.floor(0.5 + (14 - (math.abs(timer.looped / 2 - 15) + 1) * 0.5) * heal_size) * 2 / 1000)
      end
      t:set_alpha(math.range(1.32 - math.abs(timer.looped / 2 - 12) * 0.066, 0, 1))
    end).on_remove = function()
      set_idle_text(t)
    end
  end,
  ["上浮文本"] = reference.status,
  ["治疗"] = reference.heal,
  ["弹幕"] = function(data)
    local text = data.text
    local player = data.player
    local speed = (data.speed or 1) * 320
    if player and not player:is_self() then
      return
    end
    local t = get_idle_text(text)
    t:set_font_size(math.floor((data.size or 1) * 14 + 0.5))
    local y = data.y or game.rnd.async(200, 450)
    t:set_real_position(-t:get_width(), y)
    t:set_alpha(1)
    t:show()
    ;(japi.DzIsWindowActive() and ui or game).loop_path("script\\界面\\预置\\UI飘字.lua:339")(16, function(timer)
      if game.GetFps() > (game.config["低帧率阈值"] + 60) / 2 then
        timer.timeout = 16
      else
        timer.timeout = 48
      end
      local offest = speed * timer.interval / 1000
      local cx, cy = t:get_real_position()
      cx = cx + offest
      t:set_real_position(cx, cy)
      if 1920 <= cx then
        set_idle_text(t)
        timer:remove()
      end
    end)
  end,
  ["静态文本"] = function(data)
    local t = get_idle_text(data.text)
    t:set_font_size(10 * (data.size or 0.5))
    t:set_world_position((data.point - {
      0,
      data.x or 0,
      (data.y or 0)
    }):get())
    return t
  end,
  ["获取资源"] = reference.resource,
  ["获得神器"] = function(data)
    return reference.show{unit=data.target,player=data.player,point=data.point,
      mode='reward',text=data.text,color='fffed312',size=8,duration=1000,fade=.6}
  end,
  ["成长奖励"] = function(data)
    return reference.show{unit=data.target,player=data.player,point=data.point,
      mode='growth',text=data.text,color='cyan',size=8,duration=data.duration or 4000,height=100}
  end
}
game.CraeteText = function(data)
  return action['静态文本'](data)
end
game.instance:event_path("script\\界面\\预置\\UI飘字.lua:421")("UI飘字")(function(trg, data)
  if not japi.DzIsWindowActive() then
    return
  end
  local tp = data.type
  if not action[tp] then
    log.warn("飘字类型没有处理函数:" .. tp)
    return
  end
  action[tp](data)
end)
-- game.instance:event_path("script\\界面\\预置\\UI飘字.lua:430")("玩家-聊天")(function(trg, player, str, is_local)
--   if is_local then
--     return
--   end
--   if not japi.DzIsWindowActive() then
--     return
--   end
--   if str:find("^%-") then
--     return
--   end
--   action["弹幕"]({
--     text = player:get_show_name() .. " : " .. str
--   })
-- end)
