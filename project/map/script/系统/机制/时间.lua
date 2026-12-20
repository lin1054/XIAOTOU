game.day = {
    isMorning = function ()
        return GetFloatGameState(GAME_STATE_TIME_OF_DAY)>=6 and GetFloatGameState(GAME_STATE_TIME_OF_DAY)<18
    end,
    isNight = function ()
        return not game.day:isMorning()
    end,
    get = function ()
        return GetFloatGameState(GAME_STATE_TIME_OF_DAY)
    end,
    set = function (n)
        SetFloatGameState(GAME_STATE_TIME_OF_DAY,n)
    end
}
game.loop(1*1000,function ()
    local d = game.day:get()
    local hour,min = math.modf(d)
    min = min * 60
end)
SetFloatGameState(GAME_STATE_TIME_OF_DAY,9)