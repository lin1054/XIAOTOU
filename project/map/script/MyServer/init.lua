local ServerConfig = {}
local mt = {
    cfg = ServerConfig,
    uids = {},
    celeblist = {},
    record_data = {
        player = {},
        globals = {},
    },
}
for i = 1, 12, 1 do
    mt.record_data.player[i] = {}
end
game.myserver = mt
require 'MyServer.base'
require 'MyServer.post'
require 'MyServer.Example'
return function(config, load_player, load_rank)
    for k, v in pairs(config) do
        ServerConfig[k] = v
    end
    game.myserver.post.Init()
    game.host_player = get_player_list()[1]
    game.myserver.init()
end
