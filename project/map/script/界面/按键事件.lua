local client = require("ui.client.util")
local server = require("ui.server.util")
local get_xy = function()
    local x = japi.GetMouseX()
    local y = japi.GetMouseY()
    if x == 0 and y == 0 then
        x = japi.GetMouseVectorX() / 1920 * 1920
        y = -(japi.GetMouseVectorY() - 1080) / 1080 * 1080
        local x0, y0 = (x - 960) / 1920 * 0.8, (y - 540) / 1080 * 0.6
        local xt0, yt0 = message.screen_to_world(0.4, 0.3)
        local xt1, yt1 = message.screen_to_world(0.4 + x0 / 2, 0.3 + y0 / 2)
        x, y = (xt1 - xt0) * 2 + xt0, (yt1 - yt0) * 2 + yt0
    end
    return x, y
end
ui.register_event({
    on_key_down = function(code)
        if japi.GetChatState() then
            return
        end
        local x, y = get_xy()
        if x == 0 and y == 0 then
          return
        end
        if code == KEY.F2 or code == KEY.B or code==KEY.V then
            client.send_message({
                type = "按键",
                func_name = "start",
                params = {
                    japi.GetRealSelectUnit(),
                    code,
                    math.floor(0.5 + x),
                    math.floor(0.5 + y),
                }
            }, false)
        end
        
    end
})
server.register_event("按键", {
    start = function(u,key,x, y)
        
        local player = server.player
        pcall(code.Press_Key,u,key,player.handle,x,y)
    end
})
