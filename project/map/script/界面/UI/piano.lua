
local client = require("ui.client.util")
local server = require("ui.server.util")
local panel = class.button:builder({
  x = 545,
  y = 50,
  w = 830,
  h = 730,
  normal_image = "core\\黑25.blp",
  is_drag = true,
  on_button_update_drag = function(self, icon_button, x, y)
    icon_button:set_control_size(1, 1)
    self:set_position(x, y)
    return false
  end,
  tip = {
    type = "text",
    text = "界面可拖动,再次输入指令关闭界面",
    font_size = 12,
    h = 70,
    align = "center",
    shadow = true,
    color = 4294967295
  }
})
local hotkey = game.load_json_file("piano_key")
local default_key = {
  c0 = "Z",
  d0 = "X",
  e0 = "C",
  f0 = "V",
  g0 = "B",
  a0 = "N",
  b0 = "M",
  c1 = "A",
  d1 = "S",
  e1 = "D",
  f1 = "F",
  g1 = "G",
  a1 = "H",
  b1 = "J",
  c2 = "Q",
  d2 = "W",
  e2 = "E",
  f2 = "R",
  g2 = "T",
  a2 = "Y",
  b2 = "U"
}
for key, value in pairs(default_key) do
  hotkey[key] = hotkey[key] or value
end
local all_key = {}
local se = {}
for i = 0, 2 do
  for ki, key in ipairs({
    "c",
    "d",
    "e",
    "f",
    "g",
    "a",
    "b"
  }) do
    all_key[key .. i] = true
    se[#se + 1] = key .. i
    class.button:builder({
      parent = panel,
      x = i * 50 + (ki - 1) * 100 + 30,
      y = (2 - i) * 215 + 70,
      w = 80,
      h = 200,
      normal_image = "UI\\key.tga",
      hover_image = "UI\\key_hover.tga",
      active_image = "UI\\key_active.tga",
      sound = key .. i,
      keys = {
        hotkey[key .. i]
      },
      on_button_mousedown = function(self)
        if game.player.self.hero then
          game.sound.unit(self.sound, game.player.self.hero)
        else
          game.sound.player(self.sound, game.player.self)
        end
        client.send_message({
          type = "piano",
          func_name = "play",
          params = {
            game.clock(),
            self.sound
          }
        })
      end,
      on_button_key_down = function(self)
        self:set_normal_image("UI\\key_active.tga")
        self:on_button_mousedown()
      end,
      on_button_key_up = function(self)
        self:set_normal_image("UI\\key.tga")
      end,
      key_text = {
        type = "text",
        text = "(" .. hotkey[key .. i] .. ")",
        font_size = 10,
        x = 0,
        y = 0,
        w = 80,
        h = 60,
        align = "center",
        shadow = true,
        color = 4278190080
      },
      text = {
        type = "text",
        text = key .. i,
        font_size = 12,
        x = 0,
        y = 140,
        w = 80,
        h = 60,
        align = "center",
        shadow = true,
        color = 4278190080
      }
    })
  end
end
panel:hide()

game.wait_path("script\\界面\\UI\\piano.lua:112")(0, function()
  game.register_chat_command("piano", function(player)
    for i = 0, 2 do
      for ki, key in ipairs({
        "c",
        "d",
        "e",
        "f",
        "g",
        "a",
        "b"
      }) do
        game.sound.init_all_cache(key .. i)
      end
    end
    if player:is_self() then
      if panel.is_show then
        panel:hide()
      else
        panel:show()
      end
    end
  end)
end, false, "呼出或隐藏钢琴~")
server.register_event("piano", {
  play = function(clock, sound)
    local player = server.player
    if player:is_self() then
      return
    end
    if not all_key[sound] then
      return
    end
    local t = clock + 1000 - game.clock()
    if t <= 0 then
      game.sound.unit(sound, player.hero or player.pet)
    else
      game.wait_path("script\\界面\\UI\\piano.lua:138")(t, function()
        game.sound.unit(sound, player.hero or player.pet)
      end)
    end
  end
})
game.instance:event_path("script\\界面\\UI\\piano.lua:145")("玩家-聊天")(function(trg, player, str, is_local)
  local delay = 0
  for id in str:gmatch("<se%.(%d+)>") do
    id = tonumber(id)
    if id == 0 then
      delay = delay + 250
    elseif se[id] then
      game.wait_path("script\\界面\\UI\\piano.lua:152")(delay, function()
        game.sound.player(se[id], game.player.self)
      end)
      delay = delay + 250
    end
  end
end)
