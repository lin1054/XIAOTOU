local jass = require("jass.common")
local dbg = require("jass.debug")
local player = {}
setmetatable(player, player)
game.player = player
local mt = {}
player.__index = mt
mt.type = "player"
mt.handle = jass.ConvertUnitState(0)
mt.id = 1
mt.uid = nil
mt.unreliable_uid = false
mt.userIdEx = nil
mt.userId_str = nil
player.color_list = {
  "|CffFF0000",
  "|Cff0099FF",
  "|Cff00FFFF",
  "|CffCC00FF",
}
mt.color = ""
function player:do_all(func)
  for c, v in pairs(get_player_list()) do
    if type(v) == "table" then
      if v:is_player() then
        func(v)
      end
    end
  end
end
function player:__tostring()
  return "P:" .. self:get_name() .. "[" .. self.id .. "]"
end

function mt:get(str)
  if str then
    local info = debug.getinfo(2, "Sl")
    if info then
      log.warn("调用错误接口(player.get):", info.short_src .. ":" .. info.currentline)
    end
    return self:get_data(str)
  end
  return self.id
end
function mt:get_name()
  local code = require("jass.code")
  if not self._base_name then
    self._base_name = code.get_player_name(self.id):sub(1, -2):gsub("#%d+$", "")
  end
  return self._base_name
end

function mt:get_show_name()
  if not self._show_name then
    self._show_name = self:get_name()
  end
  return self._show_name
end

function mt:get_title()
  local hero = self.hero or self.shadow_hero
  local data = hero and hero.XLS_data
  local title = data and data["称号"]
  if type(title) == "table" then
    return title[1] or ""
  end
  return title or ""
end

function mt:set_name(new_name)
  if new_name and new_name ~= "" then
    -- 设置玩家名字
    local jass = require("jass.common")
    jass.SetPlayerName(self.handle, new_name)
    -- 同时更新 base_name 和 _show_name
    self._base_name = new_name
    self.base_name = new_name
    self._show_name = new_name
  end
end
function mt:setCameraState(de)
  if self == player.self then
    for key, value in pairs(de) do
      if key~="point" then
        self:setCameraField(key,value)
      end
    end
    if de.point then
      self:setCamera(de.point)
    end

  end
end

function mt:is_local()
  return self.handle==jass.GetLocalPlayer()
end
function mt:add_name_str(str, level)
  if not self.name_str then
    self.name_str = {}
  end
  for index, data in ipairs(self.name_str) do
    if data[2] == level then
      table.remove(self.name_str, index)
      break
    end
  end
  if str ~= "" then
    table.insert(self.name_str, {str, level})
  end
  table.sort(self.name_str, function(a, b)
    if a[2] == b[2] then
      return a[1] < b[1]
    end
    return a[2] < b[2]
  end)
  local str = {}
  local has_name = false
  for _, data in ipairs(self.name_str) do
    if data[2] >= 0 and not has_name then
      str[#str + 1] = self:get_name()
      has_name = true
    end
    str[#str + 1] = data[1]
  end
  if not has_name then
    str[#str + 1] = self:get_name()
  end
  self._show_name = table.concat(str)
end

function mt:is_player()
  if self._not_player_flag then
    return false
  end
  if jass.GetPlayerController(self.handle) ~= jass.MAP_CONTROL_USER or jass.GetPlayerSlotState(self.handle) ~= jass.PLAYER_SLOT_STATE_PLAYING or not not self.leaved then
    self._not_player_flag = true
    return false
  end
  return true
end

function mt:is_self()
  return self == player.self
end

function mt:sendMsg(text, time)
  jass.DisplayTimedTextToPlayer(self.handle, 0, 0, time or 30, text)
end

function mt:set_upgrade_level(id, level)
  if type(id) == "string" then
    id = ID(id)
  end
  return jass.SetPlayerTechResearched(self.handle, id, level)
end

function mt:get_upgrade_level(id)
  if type(id) == "string" then
    id = ID(id)
  end
  return jass.GetPlayerTechCount(self.handle, id, true)
end

function mt:setAlliance(dest, al, flag)
  return jass.SetPlayerAlliance(self.handle, dest.handle, al, flag)
end

function mt:setAllianceSimple(dest, flag)
  if self.handle==  dest.handle then
    return
  end
  jass.SetPlayerAlliance(self.handle, dest.handle, jass.ConvertUnitState(0), flag)
  jass.SetPlayerAlliance(self.handle, dest.handle, jass.ConvertUnitState(1), false)
  jass.SetPlayerAlliance(self.handle, dest.handle, jass.ConvertUnitState(2), false)
  jass.SetPlayerAlliance(self.handle, dest.handle, jass.ConvertUnitState(3), flag)
  jass.SetPlayerAlliance(self.handle, dest.handle, jass.ConvertUnitState(4), flag)
  jass.SetPlayerAlliance(self.handle, dest.handle, jass.ConvertUnitState(5), false)
end

function mt:enableControl(dest, flag)
  jass.SetPlayerAlliance(dest.handle, self.handle, jass.ConvertUnitState(6), true)
  if flag then
    jass.SetPlayerAlliance(dest.handle, self.handle, jass.ConvertUnitState(7), true)
  end
end

function mt:showSysWarning(msg)
  local sys_sound = jass.CreateSoundFromLabel("InterfaceError", false, false, false, 10, 10)
  if jass.GetLocalPlayer() == self.handle then
    if msg ~= "" and msg ~= nil then
      jass.ClearTextMessages()
      jass.DisplayTimedTextToPlayer(self.handle, 0.5, -1, 2, "|cffffcc00" .. msg .. "|r")
    end
    jass.StartSound(sys_sound)
  end
  jass.KillSoundWhenDone(sys_sound)
end

function mt:setCamera(where, time)
  if player.self == self then
    local x, y
    if where then
      x, y = where:get_point():get()
    else
      x, y = jass.GetCameraTargetPositionX(), jass.GetCameraTargetPositionY()
    end
    if time then
      jass.PanCameraToTimed(x, y, time)
    else
      jass.SetCameraPosition(x, y)
    end
  end
end

local camera_state = {
  ["镜头距离"] = jass.CAMERA_FIELD_TARGET_DISTANCE,
  ["远景截断距离"] = jass.CAMERA_FIELD_FARZ,
  ["镜头区域"] = jass.CAMERA_FIELD_FIELD_OF_VIEW,
  ["x轴旋转角度"] = jass.CAMERA_FIELD_ANGLE_OF_ATTACK,
  ["y轴旋转角度"] = jass.CAMERA_FIELD_ROLL,
  ["z轴旋转角度"] = jass.CAMERA_FIELD_ROTATION,
  ["z轴偏移"] = jass.CAMERA_FIELD_ZOFFSET
}

function mt:setCameraField(key, value, time)
  if self == player.self then
    jass.SetCameraField(jass[key] or camera_state[key], value, time or 0)
  end
end

function mt:getCameraField(key)
  return math.deg(jass.GetCameraField(jass[key] or camera_state[key]))
end

function mt:getCameraField_no_deg(key)
  return jass.GetCameraField(jass[key] or camera_state[key])
end

function mt:setCameraTarget(target, x, y)
  if self == player.self then
    jass.SetCameraTargetController(target and target.handle or 0, x or 0, y or 0, false)
  end
end

function mt:rotateCamera(p, a, time)
  if self == player.self then
    local x, y = p:get_point():get()
    local a = math.rad(a)
    jass.SetCameraRotateMode(x, y, a, time)
  end
end

function mt:pingMinimap(where, time, red, green, blue, flag)
  if self == player.self then
    local x, y = where:get_point():get()
    jass.PingMinimapEx(x, y, time, red or 0, green or 255, blue or 0, not not flag)
  end
end

function mt:enable_ability(ability_id)
  if ability_id then
    jass.SetPlayerAbilityAvailable(self.handle, war3.string2id(ability_id), true)
  end
end

function mt:disable_ability(ability_id)
  if ability_id then
    jass.SetPlayerAbilityAvailable(self.handle, war3.string2id(ability_id), false)
  end
end
--玩家事件注册函数闭包  并绑定路径信息
function mt:event_path(path)
  return function(name)
    local func = game.event_register(self, name)
    return function(...)
      local trg = func(...)
      trg._extra_info = path
      return trg
    end
  end
end

function mt:event(name)
  return game.event_register(self, name)
end

local ac_game = game.instance

function mt:event_dispatch(name, ...)
  local res = game.event_dispatch(self, name, ...)
  if res ~= nil then
    return res
  end
  local res = game.event_dispatch(ac_game, name, ...)
  if res ~= nil then
    return res
  end
  return nil
end

function mt:event_notify(name, ...)
  game.event_notify(self, name, ...)
  game.event_notify(ac_game, name, ...)
end

function player:__call(i)
  return player[i]
end
function KKApiPlayerGUID (whichPlayer)
  return japi.RequestExtraStringData(93, whichPlayer, nil, nil, false, 0, 0, 0)
end

function player.create(id, jPlayer)
  local p = {}
  setmetatable(p, player)
  p.handle = jPlayer
  dbg.handle_ref(jPlayer)
  player[jPlayer] = p
  p.id = id
  p.color = player.color_list[id]
  p.base_name = p:get_name()
  
  p["玩家属性"] = util.SafeVar.create()
  p["玩家属性来源"] = {}
  player[id] = p
  local sha1 = require("jass.bignum").sha1
  local hex = require("jass.bignum").hex
  local md5 = function(str)
    return hex(sha1(str or ""))
  end
  p.sha_name = md5(p.base_name)
  return p
end

function player.regist_jass_triggers()
  local trg = war3.CreateTrigger(function()

    local player = game.player(jass.GetTriggerPlayer())
    player:event_notify("玩家-聊天发送", player, jass.GetEventPlayerChatString())

    if player:event_dispatch("玩家-发送聊天消息", player, jass.GetEventPlayerChatString()) then
      return
    end
    player:event_notify("玩家-聊天", player, jass.GetEventPlayerChatString())
  end)

  for i = 1, 16 do
    jass.TriggerRegisterPlayerChatEvent(trg, player[i].handle, "", false)
  end
  local trg = war3.CreateTrigger(function()
    local p = game.player(jass.GetTriggerPlayer())
    if p:is_player() then
      player.count = player.count - 1
    end
    p.leaved = true
    log.debug("玩家离开", p)
    p:event_notify("玩家-离开", p)
  end)

  for i = 1, 16 do
    jass.TriggerRegisterPlayerEvent(trg, player[i].handle, jass.EVENT_PLAYER_LEAVE)
  end
  local control_cache = {}
  for _, player in ipairs(get_player_list()) do
    control_cache[player] = {}

    for _, p in ipairs(get_player_list()) do
      if p ~= player and player:can_control(p) then
        control_cache[player][p] = true
      end
    end

    local j_trg = war3.CreateTrigger(function()
      local p = player
      for _, player in ipairs(get_player_list()) do
        if player ~= p then
          if player:can_control(p) and not control_cache[player][p] then
            control_cache[player][p] = true
            player:event_notify("玩家-控制权改变", player, p, true)
          elseif not player:can_control(p) and control_cache[player][p] then
            control_cache[player][p] = nil
            player:event_notify("玩家-控制权改变", player, p, false)
          end
        end
      end
    end)

    jass.TriggerRegisterPlayerAllianceChange(j_trg, player.handle, jass.ALLIANCE_SHARED_CONTROL)
  end

end

function player.sendAllMsg(...)
  for i = 1, 12 do
    player[i]:sendMsg(...)
  end
end

mt.user_data = nil

function mt:set_data(key, value)
  if not self.user_data then
    self.user_data = {}
  end
  self.user_data[key] = value
end

function mt:add_data(key, value)
  if not self.user_data then
    self.user_data = {}
  end
  self.user_data[key] = (self.user_data[key] or 0) + value
end

function mt:get_data(key, def)
  if not self.user_data then
    self.user_data = {}
  end
  if self.user_data[key] == nil then
    return def
  end
  return self.user_data[key]
end
function mt:get_color()
  return self.color
end
function mt:get_color_name()
  return string.format("%s%s|r",self:get_color(),self:get_name())
end
function player.each()
  local g = get_player_list()
  local i = 0
  local iter = function()
    i = i + 1
    if g[i] == nil then
      return nil
    else
      return g[i]
    end
  end
  return iter
end

function player.each_do(func)
  for index, p in ipairs(get_player_list()) do
    if func(p) then
      break
    end
  end
end

function player.init()
  
  player.count = 0

  for i = 1, 16 do
    player.create(i, jass.Player(i - 1))

    game.player[i] = player[i]
    if player[i]:is_player() then
      player.count = player.count + 1
    end
  end
  
  for i = 1, 4 do
    player[i]:setTeam(1)
  end
  player[7]:setTeam(1)
  
  for i = 1, 4 do
    for j = 1, 4 do
      player[i]:setAllianceSimple(player[j], true)
      
    end
    player[i]:setAllianceSimple(player[7], true)
    player[7]:setAllianceSimple(player[i], true)
  end
  
  for i = 8, 13 do
    player[i]:setTeam(2)
    for j = 8, 13 do
      player[i]:setAllianceSimple(player[j], true)
    end
    for j = 1, 4 do
      player[i]:setAllianceSimple(player[j], false)
    end
    player[i]:setAllianceSimple(player[16], true)
    player[i]:setAllianceSimple(player[7], false)
    SetPlayerColor(player[i].handle, 8)
  end
  
  -- 防御塔由玩家6控制，与玩家方双向敌对，并加入敌方队伍。
  player[6]:setTeam(2)
  for i = 1, 4 do
    player[6]:setAllianceSimple(player[i], false)
    player[i]:setAllianceSimple(player[6], false)
  end
  player[6]:setAllianceSimple(player[7], false)
  player[7]:setAllianceSimple(player[6], false)
  for i = 8, 13 do
    player[6]:setAllianceSimple(player[i], true)
    player[i]:setAllianceSimple(player[6], true)
  end

  player.self = game.player(jass.GetLocalPlayer())
  
  log.debug(("本地玩家[%s][%s]"):format(player.self:get(), player.self:get_name()))

  player.regist_jass_triggers()
end

return player
