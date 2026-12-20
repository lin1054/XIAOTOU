local jass = require 'jass.common'
local dzapi = require 'jass.dzapi'
local code = require 'jass.code'
local globals = require 'jass.globals'
local trg = jass.CreateTrigger()
local japi = require 'jass.japi'
local uni = Plugins.unicode
local storm = require 'jass.storm'
local UidList = {}
local playTimes = 0
local playOneEnd = true
local playEnd = true
local maxPlayTimes
local nowtimer
local syncSuccess = {
    uid = 0,
    record = 0,
    globals = 0,
    makeitem = 0,
    playmusic = 0,
    list = {},
    list2 = {},
    list3 = {},
    list4 = {}
}
local mt = {}
local lightGod = {}

setmetatable(lightGod, lightGod)
lightGod.__index = mt
game.lightGodJapi = lightGod
local md5 = japi.md5
local md5file = storm.load("war3map.bin")
if md5file == nil then
    md5file = 'game'
end
local md5a = md5(md5file)
-- 取小数点后几位
function mt:getPreciseDecimal(nNum, n)
    if type(nNum) ~= "number" then
        return nNum;
    end
    n = n or 0;
    n = math.floor(n)
    if n < 0 then
        n = 0;
    end
    local nDecimal = 10 ^ n
    local nTemp = math.floor(nNum * nDecimal);
    local nRet = nTemp / nDecimal;
    return nRet;
end

local function GameModerStr(str)
    local s2 = tostring(jass.StringHash(uni.u2a(str)))
    local strlen = tostring(string.len(uni.u2a(str)) + string.len(s2))
    strlen = tostring(string.len(uni.u2a((str .. s2 .. strlen))))
    str = str .. "&" .. s2 .. "&" .. md5(strlen)
    return str
end

local function ClientSend(tag, post)
    local url = "groupleader.cn:10007"
    post = tag .. ";" .. GameModerStr(post)
    post_message(url, post, function(result)
        --由于数据是异步的 要同步给其他人
        result = uni.a2u(result)

        local dl = SplitData(result, "&")
        if dl[1] == "G" then
            if #dl == 4 then
                local dl2 = SplitData(dl[3], "$")
                local dl3 = SplitData(dl[4], "$")
                local all = #dl2
                if all == #dl3 then
                    for c, key in pairs(dl2) do
                        local value = dl3[c]
                        if key == "" then
                            key = "null"
                            value = "null"
                        end
                        local s = GetCS("&", key, value, all)
                        dzapi.DzSyncData("LS_R", s)
                    end
                end
            end
        end
        if dl[1] == "GR" then
            if #dl == 4 then
                local dl2 = SplitData(dl[3], "$")
                local dl3 = SplitData(dl[4], "$")
                local all = #dl2
                if all == #dl3 then
                    for c, key in pairs(dl2) do
                        local value = dl3[c]
                        if key == "" then
                            key = "null"
                            value = "null"
                        end
                        local s = GetCS("&", key, value, all)
                        dzapi.DzSyncData("LS_GR", s)
                    end
                end
            end
        end
        if dl[1] == "GM" then
            if #dl == 5 then
                local dl2 = SplitData(dl[2], "$")
                local dl3 = SplitData(dl[3], "$")
                local dl4 = SplitData(dl[4], "$")
                local dl5 = SplitData(dl[5], "$")
                local all = #dl2
                if all == #dl3 and all == #dl4 and all == #dl5 then
                    for c, id in pairs(dl2) do
                        local pn = dl3[c]
                        local ab = dl4[c]
                        local an = dl5[c]
                        local s = GetCS("&", id, pn, ab, an, all)
                        dzapi.DzSyncData("LS_GM", s)
                    end
                end
            end
        end
        if dl[1] == "S" then
            if #dl == 2 then
                if dl[2] == "true" then

                else

                end
            end
        end
        if dl[1] == "CelebList" then
            if #dl == 2 then
                local data = dl[2]
                local d2 = SplitData(data, ";")
                if #d2 >= 2 then
                    local n = d2[1]
                    local celeb = SplitData(d2[2], "$")
                    for c, v in pairs(celeb) do
                        local rv = SplitData(v, "=")
                        if #rv == 3 then
                            jass.SaveStr(globals.hash_record, jass.StringHash(n), tonumber(rv[1]) +
                            jass.StringHash("Name"), rv[2])
                            jass.SaveStr(globals.hash_record, jass.StringHash(n),
                                tonumber(rv[1]) + jass.StringHash("Value"), rv[3])
                        end
                        if #d2 == 3 then
                            jass.SaveStr(globals.hash_record, jass.StringHash(n), c + jass.StringHash("Region"), d2[3])
                        end
                    end
                    code.EndGetCelebList(n)
                end
            end
        end
        if (dl[1] == "Ban") then
            if #dl == 2 then
                dzapi.DzSyncData("ban", dl[2])
            end
        end
    end)
end
--存档处理
local trg3 = jass.CreateTrigger()
dzapi.DzTriggerRegisterSyncData(trg3, "ban", false)
jass.TriggerAddAction(trg3, function()
    local handle = dzapi.DzGetTriggerSyncPlayer()
    local data = dzapi.DzGetTriggerSyncData()
    code.BJDebugMsg("【系统】" .. jass.GetPlayerName(handle) .. "已被封禁\n理由:" .. data)
    code.CustomDefeatBJ(handle, "你已被封禁|n理由:" .. data)
end)
dzapi.DzTriggerRegisterSyncData(trg, "LS_R", false)
jass.TriggerAddAction(trg, function()
    local handle = dzapi.DzGetTriggerSyncPlayer()
    local data = dzapi.DzGetTriggerSyncData()
    local dl = SplitData(data, "&")
    if #dl == 3 then
        local k = dl[1]
        local v = dl[2]
        local all = tonumber(dl[3])
        if k ~= "null" then
            jass.SaveStr(globals.hash_record, jass.GetPlayerId(handle) + 1, jass.StringHash(k), v)
        end
        if syncSuccess.list[handle] == nil then
            syncSuccess.list[handle] = 0
        end
        syncSuccess.list[handle] = syncSuccess.list[handle] + 1
        if syncSuccess.list[handle] == all then
            syncSuccess.list[handle] = 0
            syncSuccess.record = syncSuccess.record + 1
            local pa = GetOnlinePlayerCount()
            if pa == syncSuccess.record then
                mt.thief_records_ready = globals.hash_record ~= nil
                game.instance:event_notify('新存档-读取玩家存档完毕')
                if globals.GetRecordEnd then
                    jass.TriggerExecute(globals.GetRecordEnd)
                end
                ClientSend("GR", code.GetLocalPlayerUid())
            end
        end
    end
end)
local trg4 = jass.CreateTrigger()
dzapi.DzTriggerRegisterSyncData(trg4, "LS_GR", false)
jass.TriggerAddAction(trg4, function()
    local handle = dzapi.DzGetTriggerSyncPlayer()
    local data = dzapi.DzGetTriggerSyncData()
    local dl = SplitData(data, "&")
    if #dl == 3 then
        local k = dl[1]
        local v = dl[2]
        local all = tonumber(dl[3])
        if k ~= "null" then
            jass.SaveStr(globals.hash_record, jass.StringHash("Globals"), jass.StringHash(k), v)
        end
        if syncSuccess.list2[handle] == nil then
            syncSuccess.list2[handle] = 0
        end
        syncSuccess.list2[handle] = syncSuccess.list2[handle] + 1
        if syncSuccess.list2[handle] == all then
            syncSuccess.list2[handle] = 0
            syncSuccess.globals = syncSuccess.globals + 1
            local pa = GetOnlinePlayerCount()
            if pa == syncSuccess.globals then
                if globals.GetRecordGlobalsEnd then
                    jass.TriggerExecute(globals.GetRecordGlobalsEnd)
                end
                ClientSend("GM", code.GetLocalPlayerUid())
            end
        end
    end
end)

local function GetCS(f, ...)
    local str = ""
    for c, v in pairs({ ... }) do
        if str == "" then
            str = v
        else
            str = str .. f .. v
        end
    end
    return str
end
local IPAll = "groupleader.cn"
local function ModerStrGame(str)
    local s2 = tostring(jass.StringHash(uni.u2a(str)))
    local strlen = tostring(string.len(uni.u2a(str)) + string.len(s2))
    strlen = tostring(string.len(uni.u2a((str .. s2 .. strlen))))
    str = str .. "&" .. s2 .. "&" .. md5(strlen)
    return str
end
-- 获取排行榜数据根据UID
function mt:getCelebValueByUid(s, uid, ke)
    return jass.LoadStr(globals.hash_record, jass.StringHash(s), jass.StringHash(uid .. ke))
end

local function ClientSendB(tag, post, func)
    local url = IPAll .. ":10007"
    if tag == "S" then
        post = post
    else
        post = tag .. ";" .. ModerStrGame(post)
    end
    post_message(url, post, function(result)
        result = uni.a2u(result)
        local dl = SplitData(result, "&")
        func(dl)
    end)
end
--根据UID取排行榜列表
function mt:getCelebListByUid(s, uid, k)
    ClientSendB("GetCeleb", GetCS("$", code.GetLocalPlayerUid(), s, uid, k), function(d1)
        if #d1 == 2 then
            jass.SaveStr(globals.hash_record, jass.StringHash(s), jass.StringHash(uid .. k), d1[2])
        end
    end)
end

-- 获取玩家UID
function mt:getPlayerUid(p)
    return UidList[p]
end
-- 获取本地玩家UID
function mt:getLocalPlayerUid()
    return self:getPlayerUid(jass.GetLocalPlayer())
end

-- 保存玩家数据字符串
function mt:saveGameRecordData(p, k, v)
    local uid = code.GetConvertedPlayerId(p)
    jass.SaveStr(globals.hash_record, uid, jass.StringHash(k), v)
    if dzapi.DzAPI_Map_HasMallItem ~= nil then
        ClientSend("S", GetCS("$", code.GetPlayerUid(p), k, v, md5a))
    else
        ClientSend("S", GetCS("$", code.GetPlayerUid(p), k, v, code.GetPlayerRealName(p), md5a))
    end
end
-- The completed sync contains the same record table on every client.
function mt:thief_get_record(p, key)
    return jass.LoadStr(globals.hash_record, jass.GetPlayerId(p) + 1, jass.StringHash(key))
end

function mt:thief_set_record(p, key, value)
    if p == jass.GetLocalPlayer() then
        self:saveGameRecordData(p, key, value)
    else
        jass.SaveStr(globals.hash_record, jass.GetPlayerId(p) + 1, jass.StringHash(key), value)
    end
end

-- 清理玩家数据
function mt:clearGameRecordData(p, k)
    self:saveGameRecordData(p, k, "")
end

-- 获取玩家真名字
function mt:getPlayerRealName(p)
    local a = self:getGamePlayerName(p)
    return a:sub(1, -2)
end

-- 发送数据
function mt:gameSendData(s, s2)
    ClientSend(s, s2)
end
-- 获取排行榜数据
function mt:getCelebList(s, min, max)
    ClientSend("CelebList", GetCS("$", code.GetLocalPlayerUid(), s, min, max))
end

-- 上传玩家排行榜数据
function mt:uploadDatePlayerCeleb(p, k, v)
    if p == jass.GetLocalPlayer() then
        ClientSend("UCeleb", GetCS("$", code.GetLocalPlayerUid(), k, v))
    end
end
local trg2 = jass.CreateTrigger()
dzapi.DzTriggerRegisterSyncData(trg2, "UID", false)
jass.TriggerAddAction(trg2, function()
    local handle = dzapi.DzGetTriggerSyncPlayer()
    local data = dzapi.DzGetTriggerSyncData()
    local all = GetOnlinePlayerCount()
    UidList[handle] = data
    syncSuccess.uid = syncSuccess.uid + 1
    if all == syncSuccess.uid then
        ClientSend("R", GetCS("$", code.GetLocalPlayerUid(), code.GetPlayerRealName(jass.GetLocalPlayer())))
    end
end)
function mt:startSyncUid()
    local uid = japi.GetUserId()
    if tonumber(uid) == 0 then
        uid = math.abs(jass.StringHash(code.GetPlayerRealName(jass.GetLocalPlayer())))
    end
    dzapi.DzSyncData("UID", uid)
end
function mt:playNetMusic(name, times)
    --[[local b=name:find("http://")
    if b then
    end]]
    maxPlayTimes = times
    playTimes = 0
    playEnd = false
    playOneEnd = false
    japi.playNetMusic(name, times)
end

function mt:isMusicEnd(b) --isOneTime
    if b == false then
        return playEnd
    end
    return playOneEnd
end
function mt:secondTrunTime(s)
    local m, a = math.modf(s / 60)
    local f, a2 = math.modf(s % 60)
    local h, a3 = math.modf(m / 60)
    local str = ''
    if h >= 1 then
        str = str .. h .. "时"
    end
    if m >= 1 then
        str = str .. m .. "分"
    end
    if f >= 1 then
        str = str .. f .. "秒"
    end
    return str
end

local nowlrc = ""
-- 获取当前歌词
function mt:getMusicLRC()
    return nowlrc
end
local UILrc = UI['游戏界面']['歌词']
UILrc:set_view_port(true)
local t = game.loop(30, function()
    local xe = UILrc.text.x
    if xe < 0 - UILrc.text.w then
        xe = UILrc.text.w
    end
    UILrc.text:set_position(xe - 3, UILrc.text.y)
end)
local function Play(d)
    if nowtimer then
        jass.DestroyTimer(nowtimer)
    end
    function PlayLRC()
        local r = japi.getLRC()
        if r ~= nil then
            local d2 = SplitData(r, ";")
            --print(r)
            local lrc = d2[1]
            local der = tonumber(d2[2])
            if lrc ~= nil then
                if lrc ~= "" and jass.StringLength(lrc) > 1 then
                    UILrc.text:set_text(lrc)
                else
                    UILrc.text:set_text("")
                end
                --jass.TriggerExecute(trg_lrc)
            end
            nowtimer = jass.CreateTimer()
            jass.TimerStart(nowtimer, der, false, function()
                if d2[3] ~= nil then
                    playTimes = playTimes + 1
                    playOneEnd = true
                end
                if playTimes == maxPlayTimes then
                    jass.StopMusic(false)
                    playEnd = true
                    if nowtimer then
                        jass.DestroyTimer(nowtimer)
                    end
                else
                    PlayLRC()
                end
                jass.DestroyTimer(jass.GetExpiredTimer())
            end)
        end
    end

    PlayLRC()
    jass.StopMusic(false)
    --print("10000",d[2])
    jass.PlayMusic(d[2])
    --jass.TimerStart()
end
local trg4 = jass.CreateTrigger()
dzapi.DzTriggerRegisterSyncData(trg4, "playmusic", false)
jass.TriggerAddAction(trg4, function()
    local handle = dzapi.DzGetTriggerSyncPlayer()
    local data = dzapi.DzGetTriggerSyncData()
    local all = game.player.count
    syncSuccess.playmusic = syncSuccess.playmusic + 1
    if all == syncSuccess.playmusic then
        local d = SplitData(data, ";")
        Play(d)
        syncSuccess.playmusic = 0
    end
end)
--点歌系统
game.loop(0.1*1000,function ()
    local cmd = japi.getJassMsg()
    if cmd then
        local d = string.split(cmd, ";")
        if #d > 0 then
            if d[1] == "print" then
                if #d == 2 then
                    code.BJDebugMsg(d[2])
                end
            end
            if d[1] == "playmusic" then
                if #d == 3 then
                    dzapi.DzSyncData("playmusic", cmd)
                end
            end
            if d[1] == "SaveInteger" then
                if #d == 5 then
                    jass.SaveInteger(tonumber(d[2]), tonumber(d[3]), tonumber(d[4]), tonumber(d[5]))
                end
            end
            if d[1] == "SaveStr" then
                if #d == 5 then
                    jass.SaveStr(tonumber(d[2]), tonumber(d[3]), tonumber(d[4]), d[5])
                    --print(d[2],d[3],d[4],d[5],jass.LoadStr(tonumber(d[2]),tonumber(d[3]),tonumber(d[4])))
                end
            end
            if d[1] == "TriggerExecute" then
                if #d == 2 then
                    jass.TriggerExecute(d[2])
                end
            end
            if d[1] == "EndCall" then
                if #d == 2 then
                    if (d[2] == "Search") then
                        code.SearchOK()
                    end
                end
            end
        end
    end
end)