local jass = require('jass.common')
local japi = require('jass.japi')

-- 使用镜头到观察目标的距离调节视角高度，保持当前俯仰角。
local MIN_DISTANCE = 600
local MAX_DISTANCE = 4000
local WHEEL_STEP = 150
local TRANSITION_TIME = 0.10
local target_distance

ui.register_event({
    on_mouse_wheeldelta = function(scroll_up, on_panel)
        -- 面板滚动已由 UI 框架处理；同时阻止原生滚轮改变镜头。
        if on_panel or japi.GetChatState() or not japi.IsWindowActive() then
            return true
        end

        if not target_distance then
            target_distance = jass.GetCameraField(jass.CAMERA_FIELD_TARGET_DISTANCE)
        end
        -- 累积目标值，快速连续滚动时不会因镜头仍在过渡而丢失步长。
        local step = scroll_up and -WHEEL_STEP or WHEEL_STEP
        target_distance = math.max(MIN_DISTANCE, math.min(MAX_DISTANCE, target_distance + step))
        -- 此回调为本地窗口事件，只改变本机镜头，不发送同步游戏指令。
        jass.SetCameraField(jass.CAMERA_FIELD_TARGET_DISTANCE, target_distance, TRANSITION_TIME)
        return true
    end,
})
