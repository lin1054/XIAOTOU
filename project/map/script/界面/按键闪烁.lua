local japi = require('jass.japi')
local client = require('ui.client.util')
local server = require('ui.server.util')
local holding_d = false
local BLINK_RANGE = 800
local MANA_COST = 5

local function is_finite(value)
    return type(value) == 'number' and value == value and math.abs(value) < math.huge
end

ui.register_event({
    on_key_down = function(key)
        if key ~= KEY.D then
            return
        end
        if holding_d then
            return true
        end
        holding_d = true
        if japi.GetChatState() or not japi.IsWindowActive() then
            return
        end

        local x, y = japi.GetMouseX(), japi.GetMouseY()
        if x == 0 and y == 0 then
            -- 部分运行环境需要将屏幕鼠标坐标投影到地图；原点也是合法目标。
            x, y = ui.screen_to_world(ui.get_mouse_pos())
        end
        if not is_finite(x) or not is_finite(y) then
            return
        end
        -- 本地事件只采集坐标，单位移动必须在同步回调中执行。
        client.send_message({
            type = '按键闪烁',
            func_name = 'start',
            params = {x, y},
        }, false)
        return true
    end,
    on_key_up = function(key)
        if key == KEY.D then
            holding_d = false
        end
    end,
})

server.register_event('按键闪烁', {
    start = function(x, y)
        local player = server.player
        local hero = player and player.hero
        if player and player.thief and player.thief.status ~= 'playing' then
            return
        end
        if not hero or not hero:is_alive() or hero:get_owner() ~= player then
            return
        end
        if not is_finite(x) or not is_finite(y) then
            return
        end
        local min_x, min_y, max_x, max_y = game.rect.map:get()
        if x < min_x or x > max_x or y < min_y or y > max_y then
            return
        end
        if hero:get('魔法') < MANA_COST then
            return
        end
        local origin_x, origin_y = hero:get_point():get()
        local dx, dy = x - origin_x, y - origin_y
        local distance = math.sqrt(dx * dx + dy * dy)
        if distance > BLINK_RANGE then
            x = origin_x + dx / distance * BLINK_RANGE
            y = origin_y + dy / distance * BLINK_RANGE
        end
        -- 复用传送限制、可通行检查、特效和停止原移动指令的处理。
        if hero:blink(game.point(x, y)) then
            hero:add('魔法', -MANA_COST)
            if player.thief and game.thief then
                if game.thief.stand then game.thief.stand(player.thief, false) end
                game.thief.rules.progress(player.thief, 'blink')
            end
        end
    end,
})
