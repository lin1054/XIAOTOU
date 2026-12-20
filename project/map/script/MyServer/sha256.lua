local function eint32(x)
    x = x & 0xFFFFFFFF
    if x > 0x7FFFFFFF then x = x - 0x100000000 end
    return x
end
-- 位运算
local function band(a,b) return eint32(a & b) end
local function bor(a,b) return eint32(a | b) end
local function bxor(a,b,c)
    local r = a
    r = eint32(r ~ b)
    if c then r = eint32(r ~ c) end
    return r
end
local function bnot(a) return eint32(~a) end
local function lshift(a,n) return eint32((a << n) & 0xFFFFFFFF) end
local function rshift(a,n) return eint32((a & 0xFFFFFFFF) >> n) end
local function rol(x,n) return bxor(lshift(x,n), rshift(x,32-n)) end
local function ror(x,n) return bxor(rshift(x,n), lshift(x,32-n)) end

-- safe_add 模拟易语言溢出
local function safe_add(x,y)
    local lsw = band(x,65535) + band(y,65535)
    local msw = rshift(x,16) + rshift(y,16) + rshift(lsw,16)
    return eint32(bor(lshift(msw,16), band(lsw,65535)))
end

-- 字符串转字节表
local function to_bytes(str)
    local bytes = {}
    for i=1,#str do bytes[i] = string.byte(str,i) end
    return bytes
end

-- 字节表转整数数组（大端）
local function rstr2binb(input)
    local len = #input
    local output = {}
    local size = math.ceil(len/4)
    for i=1,size do output[i]=0 end
    for i=0,len*8-1,8 do
        local idx = math.floor(i/32)+1
        local shift = 24 - (i%32)
        output[idx] = bor(output[idx], lshift(input[math.floor(i/8)+1], shift))
    end
    
    return output
end

-- 整数数组转字节表
local function binb2rstr(input)
    local output = {}
    for i=1,#input do
        for j=0,3 do
            output[#output+1] = band(rshift(input[i],24-j*8),255)
        end
    end
    return output
end

-- SHA256 辅助函数
local function Sigma0(x) return bxor(ror(x,2), ror(x,13), ror(x,22)) end
local function Sigma1(x) return bxor(ror(x,6), ror(x,11), ror(x,25)) end
local function Gamma0(x) return bxor(ror(x,7), ror(x,18), rshift(x,3)) end
local function Gamma1(x) return bxor(ror(x,17), ror(x,19), rshift(x,10)) end
local function Ch(x,y,z) return bxor(band(x,y), band(bnot(x),z)) end
local function Maj(x,y,z) return bxor(band(x,y), band(x,z), band(y,z)) end
local function int32(x)
    x = x & 0xFFFFFFFF
    if x >= 0x80000000 then
        return x - 0x100000000
    end
    return x
end
local function shr(x, n)
    return int32((x & 0xFFFFFFFF) >> n)
end



local function sha256_Ch(x, y, z)
    return int32((x & y) ~ ((~x) & z))
end

local function sha256_Maj(x, y, z)
    return int32((x & y) ~ (x & z) ~ (y & z))
end

local function sha256_Sigma0256(x)
    return int32(ror(x,2) ~ ror(x,13) ~ ror(x,22))
end

local function sha256_Sigma1256(x)
    return int32(ror(x,6) ~ ror(x,11) ~ ror(x,25))
end

local function sha256_Gamma0256(x)
    return int32(ror(x,7) ~ ror(x,18) ~ shr(x,3))
end

local function sha256_Gamma1256(x)
    return int32(ror(x,17) ~ ror(x,19) ~ shr(x,10))
end

-- SHA256 核心函数
local function binb_sha256(m, l)
    local sha256_K = {
        1116352408, 1899447441, -1245643825, -373957723,
        961987163, 1508970993, -1841331548, -1424204075,
        -670586216, 310598401, 607225278, 1426881987,
        1925078388, -2132889090, -1680079193, -1046744716,
        -459576895, -272742522, 264347078, 604807628,
        770255983, 1249150122, 1555081692, 1996064986,
        -1740746414, -1473132947, -1341970488, -1084653625,
        -958395405, -710438585, 113926993, 338241895,
        666307205, 773529912, 1294757372, 1396182291,
        1695183700, 1986661051, -2117940946, -1838011259,
        -1564481375, -1474664885, -1035236496, -949202525,
        -778901479, -694614492, -200395387, 275423344,
        430227734, 506948616, 659060556, 883997877,
        958139571, 1322822218, 1537002063, 1747873779,
        1955562222, 2024104815, -2067236844, -1933114872,
        -1866530822, -1538233109, -1090935817, -965641998
    }

    local HASH = {
        1779033703, -1150833019, 1013904242, -1521486534,
        1359893119, -1694144372, 528734635, 1541459225
    }

    local W = {}

    -- tmp = ((l + 64) >> 9 << 4) + 16
    local tmp = ((l + 64) >> 9 << 4) + 16

    if #m < tmp then
        for i = #m + 1, tmp do
            m[i] = 0
        end
    end

    -- m[l >> 5 + 1] |= 128 << (24 - l % 32)
    local idx = (l >> 5) + 1
    m[idx] = int32((m[idx] or 0) | (128 << (24 - (l % 32))))

    m[tmp] = l

    for i = 1, #m, 16 do
        local a = HASH[1]
        local b = HASH[2]
        local c = HASH[3]
        local d = HASH[4]
        local e = HASH[5]
        local f = HASH[6]
        local g = HASH[7]
        local h = HASH[8]

        for j = 0, 63 do
            if j < 16 then
                W[j+1] = m[i + j] or 0
            else
                W[j+1] = safe_add(
                    safe_add(
                        safe_add(
                            sha256_Gamma1256(W[j-1]),
                            W[j-6]
                        ),
                        sha256_Gamma0256(W[j-14])
                    ),
                    W[j-15]
                )
            end

            local T1 = safe_add(
                safe_add(
                    safe_add(
                        safe_add(h, sha256_Sigma1256(e)),
                        sha256_Ch(e,f,g)
                    ),
                    sha256_K[j+1]
                ),
                W[j+1]
            )

            local T2 = safe_add(
                sha256_Sigma0256(a),
                sha256_Maj(a,b,c)
            )

            h = g
            g = f
            f = e
            e = safe_add(d, T1)
            d = c
            c = b
            b = a
            a = safe_add(T1, T2)
        end

        HASH[1] = safe_add(HASH[1], a)
        HASH[2] = safe_add(HASH[2], b)
        HASH[3] = safe_add(HASH[3], c)
        HASH[4] = safe_add(HASH[4], d)
        HASH[5] = safe_add(HASH[5], e)
        HASH[6] = safe_add(HASH[6], f)
        HASH[7] = safe_add(HASH[7], g)
        HASH[8] = safe_add(HASH[8], h)
    end

    return HASH
end


-- HMAC-SHA256
-- rstr_hmac_sha256 严格复刻易语言
local function rstr_hmac_sha256(key, data)
    -- key 转整数数组
    local bkey = rstr2binb(to_bytes(key))
    if #bkey > 16 then
        bkey = binb_sha256(bkey, #key*8)
    end
    while #bkey < 16 do bkey[#bkey+1] = 0 end

    -- ipad / opad
    local ipad, opad = {}, {}
    for i=1,16 do
        ipad[i] = bxor(bkey[i], 0x36363636)
        opad[i] = bxor(bkey[i], 0x5C5C5C5C)
    end

    -- data 转整数数组
    local data_bin = rstr2binb(to_bytes(data))
   
    -- ipad + data
    for index, value in ipairs(data_bin) do
        table.insert(ipad,value)
    end

    local inner_hash = binb_sha256(ipad, 512 + #data*8)
    -- opad + inner_hash
    local opad_msg = {}
    for i=1,#opad do opad_msg[i] = opad[i] end
    for i=1,#inner_hash do opad_msg[#opad_msg+1] = inner_hash[i] end
    local outer_hash = binb_sha256(opad_msg, 512 + 256)

    return binb2rstr(outer_hash)
end


-- 转 hex 输出
local function hex_hmac_sha256(k,d)
    local bytes = rstr_hmac_sha256(k,d)
    local hex_tab = {'0','1','2','3','4','5','6','7','8','9','a','b','c','d','e','f'}
    local out = {}
    for i=1,#bytes do
        local x = bytes[i]
        out[#out+1] = hex_tab[math.floor(x/16)+1]
        out[#out+1] = hex_tab[x%16+1]
    end
    return table.concat(out)
end

return hex_hmac_sha256