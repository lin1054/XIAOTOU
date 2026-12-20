local lumber = require('game.map.player.lumber_resource')
local DURATION = 1500
local RISE = 72

game.instance:event_path('script\\界面\\预置\\木材交付.lua')('科技商店-木材交付UI')(function(_, data)
    local shop = data.shop
    if data.player ~= game.player.self or not shop or shop.removed or not shop:is_alive() then
        return
    end
    local label = class.text:builder({
        parent = game.float_font_parent,
        w = 180, h = 36, font_size = 18,
        text = '|cff00ff00+' .. lumber.format(data.amount) .. ' 木材|r',
        align = 'center', shadow = true, is_show = true,
    })
    -- 绑定建筑头顶，镜头平移/缩放时仍跟随世界坐标，偏移量让UI在屏幕上垂直上移。
    label.offect_y = -8
    label:bind_unit_overhead(shop, 'top')
    label:update_world_position()
    local elapsed, closed = 0, false
    local animation, expiry
    local function cleanup()
        if closed then return end
        closed = true
        if animation then animation:remove() end
        if expiry then expiry:remove() end
        if label._id then
            label:unbind_world()
            label:destroy()
        end
    end
    animation = ui.loop(16, function(timer)
        if not label._id or shop.removed or not shop:is_alive() then
            cleanup()
            return
        end
        elapsed = math.min(DURATION, elapsed + timer.interval)
        local progress = elapsed / DURATION
        label.offect_y = -8 - RISE * progress
        label:set_alpha(1 - math.max(0, (progress - 0.65) / 0.35))
        label:update_world_position()
        if elapsed >= DURATION then cleanup() end
    end)
    -- 单独按毫秒计时，保证总时长为1.5秒，不依赖帧数。
    expiry = ui.wait(DURATION, cleanup)
end)
