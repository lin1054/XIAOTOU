local md5 = japi.md5
local mt = game.myserver
mt.uidc = 0
mt.players_uid = {}
local storm = require("jass.storm")
local md5file = storm.load("war3map.bin")
local ev = require 'MyServer.event'
local myjson = require 'MyServer.json'
local sync_data_long = require 'MyServer.sync_data'
if md5file == nil then
    md5file = 'game'
end
local md5a = md5(md5file)
local mt_player = game.player.__index
function mt_player:GetGameRecordData(k)
    local p = self
    local uid = p.id
    return game.myserver.record_data.player[uid][k] or "" --如果在该分类下没有保存任何数据则会报错 遂需赋予''检测
end

function mt_player:SaveGameRecordData(k, v)
    local p = self
    local uid = p.id
    if string.len(v) >= 500 then
        print("存档长度上限", k, string.len(v))
        log.warn("存档长度上限", k)
        return
    end
    if not game.server.isGameMode() then
        print("[保护]当前处于观战模式 不保存相关存档")
        return
    end
    game.myserver.record_data.player[uid][k] = v
    if p:is_self() then
        game.myserver.post:send({
            action = 'save',
            uid = p:GetPlayerUid(),
            key = k,
            value = v,
            md5 = md5a,
        }, game.post_ret)
    end
end

function mt_player:UpDatePlayerCeleb(s, k, v)
    local p = self
    if p:is_self() then
        game.myserver.post:send({
            action = 'ud',
            uid = p:GetPlayerUid(),
            celeb = s,
            key = k,
            value = tostring(v),
            md5 = md5a,
        }, game.post_ret)
    end
end

local sg = {
    globals = 0,
    record = 0,
    celeb = 0,
    readyLoadPlayers = {},
    readySyncRecord = {},
    readySyncCeleb = {},
    celebDataUid = {},
}
function mt_player:GetCelebData(name, key)
    if not sg.celebDataUid[name] then
        return
    end
    local uid = self:GetPlayerUid()
    if not sg.celebDataUid[name][uid] then
        return
    end
    return sg.celebDataUid[name][uid][key]
end

-- 返回table 后台表配置的字段
function mt:GetCelebData(name)
    return game.myserver.celeblist[name]
end

function mt:GetGlobalData(k)
    return game.myserver.record_data.globals[k]
end

function mt_player:GetPlayerUid()
    local id = self.id
    return game.myserver.uids[id] or 0
end

function mt_player:ClearGameRecordData(k)
    self:SaveGameRecordData(k, "")
end

function game.myserver.UserIdToPlayer(k)
    return mt.players_uid[k] or game.player[16]
end

function mt:get_local_uid()
    return math.max(japi.GetUserId(), 40907) --本地UID
end

function mt.init()
    ev.on('SyncUid', function(str)
        local json = myjson.decode(str)
        local id = json.id
        local uid = json.uid
        local player = game.player[id]
        game.myserver.uids[id] = uid
        game.myserver.players_uid[uid] = player
        game.myserver.uidc = game.myserver.uidc + 1
        if game.myserver.uidc == #get_player_list() then
            game.player.each_do(function(wj)
                table.insert(sg.readyLoadPlayers, wj)
            end)
            local p = table.remove(sg.readyLoadPlayers, 1)
            if game.host_player:is_self() then
                game.myserver.post:send({
                    action = 'load',
                    uid = p:GetPlayerUid(),
                    nickname = p:get_name(),
                    md5 = md5a,
                }, game.post_ret)
            end
        end
    end)
    sync_data_long("SyncUid", myjson.encode({
        id = game.player.self.id,
        uid = game.myserver:get_local_uid(),
    }))
end

local action_list = {
    ['load'] = function(json)
        local data = json['Records']
        local all = json['Count']
        local uid = json['UserId']
        local cleanData = {}
        if type(data) == "table" then
            for k, v in pairs(data) do
                cleanData[tostring(k)] = v
            end
        end
        table.insert(sg.readySyncRecord, {
            data = cleanData,
            all = all,
            uid = uid,
        })
        if #sg.readyLoadPlayers > 0 then
            local p = table.remove(sg.readyLoadPlayers, 1)
            if game.host_player:is_self() then
                game.myserver.post:send({
                    action = 'load',
                    uid = p:GetPlayerUid(),
                    nickname = p:get_name(),
                    md5 = md5a,
                }, game.post_ret)
            end
        else
            --print("发送同步存档", myjson.encode(sg.readySyncRecord))
            sync_data_long("LS_R", myjson.encode(sg.readySyncRecord))
        end
    end,
    ['load_globals'] = function(json)
        local data = json['Records']
        local all = json['Count']
        --print("发送同步存档", myjson.encode(data))
        sync_data_long("LS_GR", myjson.encode(data))
    end,
    ['ban'] = function(json)
        local des = json['Des']
        print(44777,des)
        game.instance:event_notify("玩家-本地玩家被封禁", des)
    end,
    ['load_celeb'] = function(json)
        local data = json['Records']
        local all = #data
        local celebName = json['CelebName']
        local cleanData = {}
        if type(data) == "table" then
            for k, v in pairs(data) do
                -- 将所有键转为字符串，包括这个顽固的 2004
                cleanData[tostring(k)] = v
            end
        end
        table.insert(sg.readySyncCeleb, {
            data = cleanData,
            all = all,
            celebName = celebName,
        })

        if #sg.readySyncCelebName > 0 then
            local ce = table.remove(sg.readySyncCelebName, 1)
            if game.host_player:is_self() then
                game.myserver.post:send({
                    action = 'load_celeb',
                    uid = game.host_player:GetPlayerUid(),
                    celeb = ce.name,
                    min = ce.min,
                    max = ce.max,
                    md5 = md5a,
                }, game.post_ret)
            end
        else
            --print("发送同步排行榜", myjson.encode(sg.readySyncCeleb))
            sync_data_long("LS_CR", myjson.encode(sg.readySyncCeleb))
        end
    end,
    ['error'] = function(json)
        local des = json['Des']
        print("错误", des)
    end
}
local post_ret = function(result)
    result = string.decodeBase64(result)
    if result == '' then
        return
    end
    local json = myjson.decode(result)
    
    local action = json['Action']
    if action then
        local func = action_list[action]
        if func then
            pcall(func, json)
        end
    end
end
game.post_ret = post_ret
ev.on('LS_R', function(str)
    local json = myjson.decode(str)
    for index, value in ipairs(json) do
        local all = value['all']
        local uid = value['uid']
        local player = mt.UserIdToPlayer(uid)
        local records = value['data']
        local id = player.id
        --print("获取到了玩家存档列表",player,all)
        for k, v in pairs(records) do
            game.myserver.record_data.player[id][k] = v
            --print("获取到了玩家存档",player,id,k,v)
        end
    end
    game.myserver.thief_records_ready=true
    game.instance:event_notify("新存档-读取玩家存档完毕")
    if game.host_player:is_self() then
        game.myserver.post:send({
            action = 'load_globals',
            uid = game.myserver:get_local_uid(),
            md5 = md5a,
        }, post_ret)
    end
end)
ev.on('LS_GR', function(str)
    local records = myjson.decode(str)
    for k, v in pairs(records) do
        game.myserver.record_data.globals[k] = v
    end
    game.instance:event_notify("新存档-读取全局存档完毕")
end)
ev.on('LS_CR', function(str)
    local json = myjson.decode(str)
    for i, value in ipairs(json) do
        local n = value['celebName']
        local all = value['all']
        local records = value['data']
        --print("接收同步排行榜列表", n, all, records)
        for rank, data in ipairs(records) do
            data.rank = rank
            --print("接收同步排行榜数据", n, rank, data)
            for ky, v in pairs(data) do
                --print("接收同步排行榜", n, all, rank, ky, v)
                if not game.myserver.celeblist[n] then
                    game.myserver.celeblist[n] = {}
                end
                if not sg.celebDataUid[n] then
                    sg.celebDataUid[n] = {}
                end
                if not game.myserver.celeblist[n][rank] then
                    game.myserver.celeblist[n][rank] = {}
                end
                game.myserver.celeblist[n][rank][ky] = v
                if ky == "userId" then
                    if not sg.celebDataUid[n][tonumber(v)] then
                        sg.celebDataUid[n][tonumber(v)] = {}
                    end
                    sg.celebDataUid[n][tonumber(v)] = data
                end
            end
        end
    end
    game.instance:event_notify("新存档-读取排行榜完毕")
end)
sg.readySyncCelebName = {}
game.instance:event("玩家-离开")(function(trg, player)
    if player == game.host_player then
        game.host_player = get_player_list()[1]
    end
end)
game.instance:event_path("")("新存档-读取玩家存档完毕")(function()
    sg.readySyncCelebName = table.clone(game.myserver.cfg.CelebList or {})
    if #sg.readySyncCelebName > 0 then
        local ce = table.remove(sg.readySyncCelebName, 1)
        if game.host_player:is_self() then
            local list = {}
            for index, value in ipairs(get_player_list()) do
                table.insert(list, value:GetPlayerUid())
            end
            game.myserver.post:send({
                action = 'load_celeb',
                uidList = myjson.encode(list),
                celeb = ce.name,
                min = ce.min,
                max = ce.max,
                md5 = md5a,
            }, post_ret)
        end
    end
end)
