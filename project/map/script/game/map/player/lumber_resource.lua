local jass = require('jass.common')
local lumber = {}

function lumber.get(p)
    return jass.GetPlayerState(p.handle, jass.PLAYER_STATE_RESOURCE_LUMBER) + (p.lumber_fraction or 0)
end

function lumber.add(p, amount)
    assert(type(amount) == 'number' and amount > 0 and amount < math.huge, '木材数量必须是正实数')
    local total = lumber.get(p) + amount
    assert(total < math.huge, '木材余额超出范围')
    local whole = math.floor(total)
    local fraction = total - whole
    local tolerance = math.max(1, math.abs(total)) * 2^-50
    -- 消除连续小数相加在整数边界的浮点尾差。
    if 1 - fraction < tolerance then
        whole, fraction = whole + 1, 0
    elseif whole > 0 and fraction < tolerance then
        fraction = 0
    end
    p.lumber_fraction = fraction
    jass.SetPlayerState(p.handle, jass.PLAYER_STATE_RESOURCE_LUMBER, whole)
    return whole + fraction
end

function lumber.format(amount)
    return string.format('%.12g', amount)
end

return lumber
