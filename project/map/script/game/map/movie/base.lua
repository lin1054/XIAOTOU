local mt = {}
game.movie = mt
function mt:enter(p)
    if not p then
        game.player.each_do(function (wj)
            wj.movie_mode = true
        end)
        return
    end
    p.movie_mode = true
end
function mt:leave(p)
    if not p then
        game.player.each_do(function (wj)
            wj.movie_mode = false
        end)
        return
    end
    p.movie_mode = false
end
local player = game.player.__index
function player:enter_movie()
    game.movie:enter(self)
end
function player:leave_movie()
    game.movie:leave(self)
end