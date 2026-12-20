
game.loop(30*1000, function()
	collectgarbage("collect")
    local lua_memory = collectgarbage 'count'
    local war3_memory = japi.GetUsedMemory()
    local msg =  "\n内存:"
    msg = msg .. ("内存[%.3fk] (%s)"):format(lua_memory, tostring(lua_memory ))..("war3内存[%dMB] (%s)"):format(war3_memory, tostring(war3_memory ))
       
    print(('定期清理内存[%.3fk]'):format(lua_memory))
    code.ShowXL()
    print(msg)
end)