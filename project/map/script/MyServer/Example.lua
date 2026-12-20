local player = game.player.self
game.instance:event_path("")("新存档-读取玩家存档完毕")(function ()
    -- 存档读取
    print("mytest",player,player:GetGameRecordData("mytest"))
    -- -- 存档上传
    -- player:SaveGameRecordData("mytest",95)
    -- -- 排行榜上传
    -- player:UpDatePlayerCeleb("test",'lv',877)

end)
game.instance:event_path("")("新存档-读取排行榜完毕")(function (_)
print("玩家排名",player,player:GetCelebData('test','rank'))
    for key, value in pairs(game.myserver:GetCelebData('test')) do -- test是排行榜名
        print("排行榜结果", key, value)
    end
end)
game.instance:event_path("")("新存档-读取全局存档完毕")(function ()
    -- 全局存档读取
    print("loaqdjsavetest",player,game.myserver:GetGlobalData("g_test"))

end)