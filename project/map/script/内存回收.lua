local dbg = require 'jass.debug'

local modes = {
    [-1] = '接口失败',
    [0] = 'OpenGL',
    [8] = 'Direct3D8',
    [9] = 'Direct3D9',
}

--- 内存回收执行函数
--- * 可以通过重载该函数来进行重构
function ac.recycleLuaMemory()
    log.outprint('==============定期体检==============')
    log.outprint(('时间: %.f'):format(ac.timer:getClock()))
    log.outprint(('当前帧数刷新率[%.0f]'):format(api.GetFps()))
    log.outprint(('jass句柄数[%d],历史最大句柄[%d]'):format(dbg.handlecount(), dbg.handlemax()))
    log.outprint(('单位实时数量[%d],历史最大数量[%d]'):format(#ac.unit.linked, ac.unit.maxPeakSize))
    log.outprint(('物品实时数量[%d],历史最大数量[%d]'):format(#ac.item.linked, ac.item.maxPeakSize))
    log.outprint(('特效实时数量[%d],历史最大数量[%d]'):format(#ac.effect.linked, ac.effect.maxPeakSize))
    log.outprint(('运动器实时数量[%d],历史最大数量[%d]'):format(#ac.mover.linked, ac.mover.maxPeakSize))
    log.outprint(('计时器[%d]'):format(ac.timer:getSize()))
    local lua_memory1 = collectgarbage 'count'
    collectgarbage("collect")
    local lua_memory2 = collectgarbage 'count'
    log.outprint(('魔兽进程内存[%.0fM]'):format(api.GetUsedMemory()))
    log.outprint(('游戏渲染模式[%s]'):format(modes[api.GetDeviceVersion()] or modes[-1]))
    log.outprint(('定期清理内存Lua[%.0fM] => [%.0fM] (- %0.0f)'):format(lua_memory1 / 1024, lua_memory2 / 1024, (lua_memory1 - lua_memory2) / 1024))
    log.outprint('==============体检结束==============')
end

ac.now(function ()
    api.ReleaseAllModel()
    if ac.config.const.isOpenRegularCleaning then
        if ac.config.const.RegularCleaningIntervalLua then
            ac.loopDo(ac.config.const.RegularCleaningIntervalLua, function (timer, count)
                ac.recycleLuaMemory()
            end)
        end
    end
end)
