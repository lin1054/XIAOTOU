local common = require 'jass.common'
local japi = require 'jass.japi'
local json = require 'MyServer.json'
local dbg = require 'jass.debug'
local ev = require 'MyServer.event'
local trg = common.CreateTrigger()
dbg.handle_ref(trg)

local list = {}

local function send(msg)
    if msg:len() > 1000 then
        return
    end

    japi.DzSyncData('syncsrv', msg)
end

--发起同步
local function sync(name, ...)
    send(json.encode { name, ... })
end

japi.DzTriggerRegisterSyncData(trg, 'syncsrv', false)
common.TriggerAddAction(trg, function()
    local player = japi.DzGetTriggerSyncPlayer()

    do
        local message = japi.DzGetTriggerSyncData()
        local data = json.decode(message)

        if data then
            local name = table.remove(data, 1)
            ev.emit(name, player, table.unpack(data))
        end
    end

    if player == common.GetLocalPlayer() then
        if #list == 0 then
            return
        end
        send(json.encode(table.remove(list)))
    end
end)

local ServerSync = {}

ev.on('syncsrv', function(self, sync_label, max_data_len, sync_index, sync_data)
    local hash = japi.md5(sync_label)
    local sync_table = ServerSync[hash]
    if not sync_table then
        sync_table = {}
        ServerSync[hash] = sync_table
    end
    sync_table[sync_index] = sync_data

    local num = 0
    for i = 1, max_data_len do
        if sync_table[i] then
            num = num + 1
        end
    end
    --同步完成
    if num == max_data_len then
        ServerSync[hash] = nil
        ev.emit(sync_label, table.concat(sync_table))
    end
end)

---同步长字符串数据
---@param sync_label string 同步接收的标签
---@param message string 长字符串
---@async
return function(sync_label, message)
    local len = message:len()
    local n = 600                 --每次同步字节长度
    local pl = math.ceil(len / n) --总共几段

    local sync_data = {}
    for i = 1, pl do
        sync_data[i] = message:sub(n * (i - 1) + 1, n * i)
    end
    local max_data_len = #sync_data

    for i, v in ipairs(sync_data) do
        sync('syncsrv', sync_label, max_data_len, i, v)
    end
end
