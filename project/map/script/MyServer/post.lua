local mt = {}
game.myserver.post = mt
local url
local GameModerStr
local secret_key = nil -- Private backend not included in this offline distribution.
local last_time = 0
local sequence = 0
local hmac_sha256 = require 'MyServer.sha256'
local function generate_nonce()
    local current = os.time()
    
    if current == last_time then
        sequence = sequence + 1
    else
        sequence = 0
        last_time = current
    end
    
    -- 限制 sequence 范围，防止无限增长
    sequence = sequence % 1000
    
    return string.format("%d_%03d", current, sequence)
end
local function send_secure_post(body,ret)
    assert(secret_key, 'Private backend is not configured')
    local nonce = generate_nonce()
    local timestamp = os.time()
    --print(999,util.json.encode(body))
    body = string.encodeBase64( util.json.encode(body))
    local data_to_sign = string.format("%s:%d:%s", nonce, timestamp,body)
    --print("被签名",secret_key, data_to_sign,hmac_sha256(secret_key, data_to_sign))
    local signature = hmac_sha256(secret_key, data_to_sign)
    
    local headers = {
        ["Nonce"] = nonce,
        ["Timestamp"] = tostring(timestamp),
        ["Signature"] = signature,
        Edata = body,
        ["Content-Type"] = "text/plain",
        ["Content-Length"] = #body,
    }
    local dy = string.encodeBase64(util.json.encode(headers))
    post_message(url, dy, function (result)
        if ret then
            pcall(ret,result)
        end
    end)
end
function mt:send(data,ret)
    send_secure_post(data,ret)
end
function mt.Init()
    url = game.myserver.cfg.IP
end