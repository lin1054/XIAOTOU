

function game.add2f8()
end
if not game.config.debug then
  return
end
local clean_ui = function()
  for control in pairs(class.ui_base._controls) do
    if control.destroy then
      control:destroy()
    end
  end
  local map = {
    ui_base = true,
    panel = true,
    button = true,
    text = true,
    texture = true,
    edit = true,
    model = true,
    model2 = true,
    handle_manager = true,
    progress = true,
    __newindex = true
  }
  for name, cls in pairs(class) do
    if map[name] == nil then
      rawset(class, name, nil)
    end
  end
  ui.game_event = {}
end
local reload = function(name)
  for requires in pairs(package.loaded) do
    if requires:find(name) then
      package.loaded[requires] = nil
      local path = name:gsub("%.", "\\")
      for trigger in pairs(game.all_triggers) do
        local src = trigger._src
        if src and src:find(path) and trigger.removed ~= true then
          trigger:remove()
        end
      end
      for timer in pairs(game.all_timers) do
        local src = timer._src
        if src and src:find(path) and timer.removed ~= true then
          timer.on_remove = nil
          timer:remove()
        end
      end
    end
  end
  xpcall(require, function(msg)
    print(msg, debug.traceback())
  end, name)
end
local ref, event
event = {
  on_key_up = function(code)
    if ref[code] then
      ref[code]()
      return true
    end
  end
}
local extra_file = {}
ref = {
  [KEY.F8] = function()
    game.player.self:sendMsg("|cffffacac开始UI重载...")
    log.debug("开始UI重载...")
    game.hotfix_loading = true
    clean_ui()
    local screenw, screenh = japi.GetWindowWidth(), japi.GetWindowHeight()
    screenw = math.range(screenw, screenh * 4 / 3, screenh * 4 / 3)
    local scalew = math.min(1920 / screenw, 731*1.40625 / screenh)
    local scaleh = math.max(1920 / screenw, 731*1.40625 / screenh)
    if 1.8758892128279883 < screenw / screenh then
      scalew, scaleh = scaleh, scalew
    end
    scalew = math.floor(scalew * 10000) / 10000
    scaleh = math.floor(scaleh * 10000) / 10000
    ui.scalew = scalew / scaleh
    ui.scaleh = 1
    ui.screenw = screenw
    ui.screenh = screenh
    reload("界面")
    --reload("系统.任务")
    for index, value in ipairs(extra_file) do
      reload(value)
    end
    ui.register_event(event)
    init_ui_timer()
    game.hotfix_loading = false
    game.player.self:sendMsg("|cff73ff00UI重载完成")
    log.debug("UI重载完成")
  end
}
return function()
  ui.register_event(event)
  function game.add2f8(path)
    if game.hotfix_loading then
      return
    end
    extra_file[#extra_file + 1] = path
  end
  
  return true
end
