local player = game.player.self

local modes = {
  [-1] = '接口失败',
  [0] = 'OpenGL',
  [8] = 'Direct3D8',
  [9] = 'Direct3D9',
}
game.wait_path("script\\界面\\UI\\资源栏.lua:145")(0, function()
  local text = class.text:builder({
    parent = game.ui_base_parent.l10,
    font_size_auto = 7,
    text = "",
    color = 4294954046,
    x = 800 * 1.875,
    y = 0 * 1.40625,
    align = "bottomleft",
    h = 180,
    w = 400,
    alpha = 1,
    shadow = true
  })
  local lt = game.clock()
  local le = game._total_event_count
  local lmsg = 0
  ui.loop_path("script\\界面\\UI\\资源栏.lua:190")(1000, function(timer)
    if not text._id then
      timer:remove()
      return
    end
    local fps = japi.GetFps()
    game.record_fps(fps)
    local tps = (game.clock() - lt) / (timer.interval / 1000) // 10
    local eps = (game._total_event_count - le) // (timer.interval / 1000) / 1000
    local st = player.save_time or -1000000.0
    st = (st - game.clock()) / 1000
    local mem = japi.GetUsedMemory()
    if game.player.self.disable_save_mode then
      timer.timeout = 1000
      text:set_text(string.format("|cff8cc9ec存档已静默开启|r|nF:%.1f(%s)T:%d%% E=%.1fk/s %dMB/%.1fMB", fps,
        game.player.self.draw_mode or "unknow", tps, eps, mem, collectgarbage("count") / 1920))
    elseif game.player.self.new_saving then
      text:set_text(string.format("|cff505050存档中,请勿退出游戏...|nF:%.1f(%s)T:%d%% E=%.1fk/s %dMB/%.1fMB", fps,
        game.player.self.draw_mode or "unknow", tps, eps, mem, collectgarbage("count") / 1920))
    elseif math.abs(st) < 2 then
      timer.timeout = 300
      text:set_text(string.format("|cffff7d7d正在存档,请勿退出游戏...|nF:%.1f(%s)T:%d%% E=%.1fk/s %dMB/%.1fMB", fps,
        game.player.self.draw_mode or "unknow", tps, eps, mem, collectgarbage("count") / 1920))
    else
      timer.timeout = 1000
      text:set_text(string.format("F:%.1f(%s)T:%d%% E=%.1fk/s %dMB/%.1fMB", fps,
        game.player.self.draw_mode or "unknow", tps, eps, mem, collectgarbage("count") / 1920))
    end
    le = game._total_event_count
    lt = game.clock()
    if 950+200 < mem and not game.enable_simple_mdl and game.clock() > lmsg then
      lmsg = game.clock() + 60000
      game.player.self:sendMsg("当前游戏使用内存过高,有崩溃风险,建议重新开始游戏")
    end
  end)
end)
