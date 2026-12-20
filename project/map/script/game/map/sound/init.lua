
local mt = {}
local sound = {}
setmetatable(sound, mt)
mt.__index = mt
sound.__index = mt
mt.type = "sound"
sound._list = {}
sound._path_map = {}
game.sound = sound
--保存音效时长
local soundlenth = {}

--名字
--路径
--时长
--添加音效路径
function sound.add_path(name, path, lenth)
  if not sound._path_map[name] then
    sound._path_map[name] = {}
  end
  table.insert(sound._path_map[name], path)
  soundlenth[name] = lenth or GetSoundFileDuration(path)
end

local srnd = game.rnd.create("音效")
--获取音效的路径 如果路径只有一个，直接返回；否则，使用随机数选择一个路径
function sound.get_path(name, rnd)
  local pool = sound._path_map[name]
  if not pool then
    return ""
  end
  if #pool == 1 then
    return pool[1]
  end
  rnd = rnd or srnd
  return pool[rnd(1, #pool)]
end
-- 设置3D音效位置(指定单位)  仅在使用了3D音效才有效
local AttachSoundToUnit = jass.AttachSoundToUnit
--  播放音效   同上3d
local StartSound = jass.StartSound
--  播放完成时关闭音效  仅在使用了3D音效才有效
local KillSoundWhenDone = jass.KillSoundWhenDone
--  创建音效
local CreateSound = jass.CreateSound
--  设置3D音效位置(指定坐标) [R] 仅在使用了3D音效才有效
local SetSoundPosition = jass.SetSoundPosition
--  设置3D音效衰减范围 仅在使用了3D音效才有效
local SetSoundDistances = jass.SetSoundDistances
--  设置音效截断距离
local SetSoundDistanceCutoff = jass.SetSoundDistanceCutoff
--  设置3D音效音锥角度 仅在使用了3D音效才有效
local SetSoundConeAngles = jass.SetSoundConeAngles
--  设置3D音效音锥朝向  仅在使用了3D音效才有效
local SetSoundConeOrientation = jass.SetSoundConeOrientation
--  设置音效播放音量 [R]
local SetSoundVolume = jass.SetSoundVolume
--  停止播放音效(指定是否淡出)  仅在使用了3D音效才有效
local StopSound = jass.StopSound
local pool = {}
local playing = {}
--最大同存
local maxcount = 4
--初始化音效缓存
function sound.init_all_cache(name)
  local path = sound.get_path(name)
  if path == "" then
    log.warn("音效路径未注册:" .. name)
    return
  end
  if pool[path] then
    for i = 1, maxcount - pool[path].count do
      pool[path].count = pool[path].count + 1
      table.insert(pool[path], CreateSound(path, false, true, true, 10, 10, ""))
    end
  else
    pool[path] = {count = maxcount}
    for i = 1, maxcount do
      table.insert(pool[path], CreateSound(path, false, true, true, 10, 10, ""))
    end
  end
end
--id 单位 玩家
function sound.unit(name, unit, player)
  if unit.removed then
    return
  end
  local path = sound.get_path(name)
  if path == "" or not path then
    log.warn("音效路径未注册:" .. name)
    return
  end
  local soundHandle
  if pool[path] then
    if 0 < #pool[path] then
      soundHandle = table.remove(pool[path], 1)
    elseif pool[path].count < maxcount then
      pool[path].count = pool[path].count + 1
    elseif playing[path] and 0 < #playing[path] then
      soundHandle = table.remove(playing[path], 1)
      if playing[path][soundHandle] then
        playing[path][soundHandle]:remove()
        playing[path][soundHandle] = nil
      end
      StopSound(soundHandle, false, false)
    else
      return
    end
  else
    pool[path] = {count = 1}
  end
  soundHandle = soundHandle or CreateSound(path, false, true, true, 10, 10, "")
  if playing[path] then
    table.insert(playing[path], soundHandle)
  else
    playing[path] = {soundHandle}
  end
  if player and not player:is_self() then
    jass.SetSoundVolume(soundHandle, 0)
  else
    jass.SetSoundVolume(soundHandle, 127)
  end
  SetSoundDistances(soundHandle, 9999, 10000)
  SetSoundDistanceCutoff(soundHandle, 9000)
  SetSoundConeAngles(soundHandle, 0, 0, 127)
  SetSoundConeOrientation(soundHandle, 0, 0, 0)
  SetSoundPosition(soundHandle, unit:get_point():get())
  StartSound(soundHandle)
  playing[path][soundHandle] = game.wait_path("script\\game\\map\\sound\\init.lua:130")((soundlenth[name] or jass.GetSoundDuration(soundHandle)) + 100, function()
    local id = table.indexOf(playing[path], soundHandle)
    if id == -1 then
      return
    end
    StopSound(soundHandle, false, false)
    table.insert(pool[path], soundHandle)
    table.remove(playing[path], id)
    playing[path][soundHandle] = nil
  end)
end

--名字 点 玩家
function sound.point(name, point, player)
  local path = sound.get_path(name)
  if path == "" then
    log.warn("音效路径未注册:" .. name)
    return
  end
  local soundHandle
  if pool[path] then
    if 0 < #pool[path] then
      soundHandle = table.remove(pool[path], 1)
    elseif pool[path].count < maxcount then
      pool[path].count = pool[path].count + 1
    elseif playing[path] and 0 < #playing[path] then
      soundHandle = table.remove(playing[path], 1)
      if playing[path][soundHandle] then
        playing[path][soundHandle]:remove()
        playing[path][soundHandle] = nil
      end
      StopSound(soundHandle, false, false)
    else
      return
    end
  else
    pool[path] = {count = 1}
  end
  soundHandle = soundHandle or CreateSound(path, false, true, true, 10, 10, "")
  if playing[path] then
    table.insert(playing[path], soundHandle)
  else
    playing[path] = {soundHandle}
  end
  if player and not player:is_self() then
    jass.SetSoundVolume(soundHandle, 0)
  else
    jass.SetSoundVolume(soundHandle, 127)
  end
  SetSoundDistances(soundHandle, 9999, 10000)
  SetSoundDistanceCutoff(soundHandle, 9000)
  SetSoundConeAngles(soundHandle, 0, 0, 127)
  SetSoundConeOrientation(soundHandle, 0, 0, 0)
  SetSoundPosition(soundHandle, point:get())
  StartSound(soundHandle)
  playing[path][soundHandle] = game.wait_path("script\\game\\map\\sound\\init.lua:189")((soundlenth[name] or jass.GetSoundDuration(soundHandle)) + 100, function()
    local id = table.indexOf(playing[path], soundHandle)
    if id == -1 then
      return
    end
    StopSound(soundHandle, false, false)
    table.insert(pool[path], soundHandle)
    table.remove(playing[path], id)
    playing[path][soundHandle] = nil
  end)
end

--名字 玩家
function sound.player(name, player,looped)
  local path = sound.get_path(name)
  if path == "" then
    log.warn("音效路径未注册:" .. name)
    return
  end
  local soundHandle
  if pool[path] then
    if 0 < #pool[path] then
      soundHandle = table.remove(pool[path], 1)
    elseif pool[path].count < maxcount then
      pool[path].count = pool[path].count + 1
    elseif playing[path] and 0 < #playing[path] then
      soundHandle = table.remove(playing[path], 1)
      if playing[path][soundHandle] then
        playing[path][soundHandle]:remove()
        playing[path][soundHandle] = nil
      end
      StopSound(soundHandle, false, false)
    else
      return
    end
  else
    pool[path] = {count = 1}
  end
  soundHandle = soundHandle or CreateSound(path,  false, false, false, 10, 10, "")
  if playing[path] then
    table.insert(playing[path], soundHandle)
  else
    playing[path] = {soundHandle}
  end
  if not player:is_self() then
    jass.SetSoundVolume(soundHandle, 0)
  else
    jass.SetSoundVolume(soundHandle, 127)
  end
  SetSoundDistances(soundHandle, 9999, 10000)
  SetSoundDistanceCutoff(soundHandle, 9000)
  SetSoundConeAngles(soundHandle, 0, 0, 127)
  SetSoundConeOrientation(soundHandle, 0, 0, 0)
  SetSoundPosition(soundHandle, jass.GetCameraTargetPositionX(), jass.GetCameraTargetPositionY(), 0)
  StartSound(soundHandle)
  if looped then
    playing[path][soundHandle] = game.wait_path("script\\game\\map\\sound\\init.lua:249")((soundlenth[name] or jass.GetSoundDuration(soundHandle)) + 100, function()
      local id = table.indexOf(playing[path], soundHandle)
      if id == -1 then
        return
      end
      StopSound(soundHandle, false, false)
      table.insert(pool[path], soundHandle)
      table.remove(playing[path], id)
      playing[path][soundHandle] = nil
    end)
  end
  return soundHandle
  
end
--注册音效  名字 路径  音量
function sound.register(name, path, volume)
  if sound._list[name] then
    log.warn("音效已经注册过了")
    return
  end
  local data = {
    volume = volume or 100,
    path = path,
    
    handle = CreateSound(path, false, false, true, 10, 10, "")
  }
  data.duration = jass.GetSoundDuration(data.handle)
  sound._list[name] = data
end

local current_sound = {}
local sound_queue = {}
--异步音效播放  名字 模式 频道
function sound.async(name, on_cover, channel)
  on_cover = on_cover or "覆盖"
  channel = channel or "通用"
  local snd = sound._list[name]
  if not snd then
    log.warn("音效未注册:" .. name)
    return
  end
  if not sound_queue[channel] then
    sound_queue[channel] = {}
  end
  if current_sound[channel] then
    if on_cover == "跳过" then
      return
    elseif on_cover == "等待" then
      table.insert(sound_queue[channel], name)
      return
    elseif on_cover == "覆盖" then
      sound_queue[channel] = {name}
      current_sound[channel]:remove()
      return
    end
  else
    SetSoundVolume(snd.handle, snd.volume / 100 * 127)
    StartSound(snd.handle)
    current_sound[channel] = game.wait_path("script\\game\\map\\sound\\init.lua:314")(snd.duration, function()
    end)
    current_sound[channel].on_remove = function()
      current_sound[channel] = nil
      SetSoundVolume(snd.handle, 0)
      StopSound(snd.handle, false, false)
      if sound_queue[channel][1] then
        sound.async(table.remove(sound_queue[channel], 1))
      end
    end
  end
end
--播放音乐
function game.play_music(name)
  local path = sound.get_path(name)
  StopMusic(0)
  game.wait_path("script\\game\\map\\sound\\init.lua:334")(300, function()
    pcall(function()
      jass.PlayMusic(path)
    end)
  end)
  return
end
--播放指定路径音乐
function game.play_music_path(path)
  StopMusic(0)
  game.wait_path("script\\game\\map\\sound\\init.lua:344")(300, function()
    pcall(function()
      jass.PlayMusic(path)
    end)
  end)
  return
end

require("game.map.sound.list")
-- for index, value in ipairs(XLS['音效数据']) do
--   sound.add_path(value['名字'],value['路径'])
--   if value['背景音乐'] then
      
--     else
--       --sound.register(value['名字'],value['路径'])
--   end
-- end
-- game.wait(0,function (ti)
--   game.back_music = game.sound.player("进入游戏",game.player.self)
-- end)
