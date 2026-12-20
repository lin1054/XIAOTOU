local root, tool, game_root = assert(arg[1]), assert(arg[2]), arg[3]
package.path = tool .. '/script/?.lua;' .. tool .. '/script/?/init.lua;' .. package.path
package.cpath = tool .. '/bin/?.dll;' .. package.cpath
local ok, fs = pcall(require, 'bee.filesystem')
if not ok then
    require('filesystem'); fs = _G.fs
end
local storm = require 'ffi.stormlib'
local parser = require 'w3xparser'
local archive = assert(storm.open(fs.path(root .. '/.vscode/build/new_SLK.w3x'), true))
local files = { '947.mdx', '189.mdx', 'UI/thief/tower-range.mdx', 'UI_yujingquan01.blp', 'UI_yujingquan02.blp', 'UI_yujingquan03.blp',
    'UI_yujingquan04.blp',
    'textures/Gondar_T2.blp', 'aztextures/AZ_Shockwave1U.blp', 'aztextures/AZ_Crack7Z.blp', 'aztextures/AZ_Crack7E.blp',
    'textures/flare2.blp', 'textures/Dust3.blp', 'textures/Flame4.blp', 'textures/RockParticle.blp',
    'textures/LavaLump2.blp' }
for _, name in ipairs(files) do
    local packed = assert(archive:load_file(name:gsub('/', '\\')), 'Missing packed effect dependency: ' .. name)
    local f = assert(io.open(root .. '/resource/' .. name, 'rb')); local source = f:read('a'); f:close()
    -- 当前构建启用 mdx_squf，W2l在写包时调用同一优化器处理MDX。
    local expected = name:sub(-4) == '.mdx' and parser.mdxopt(source) or source
    assert(packed == expected, 'Packed effect dependency differs from the configured build output: ' .. name)
end
archive:close()
print(
    'PASS: skill models and the precise tower rim match W2l MDX optimization; project textures are byte-identical')
if game_root then
    local archives = {}
    for _, file in ipairs({ 'War3Patch.mpq', 'War3xLocal.mpq', 'War3x.mpq', 'war3.mpq' }) do
        local a = storm.open(fs.path(game_root .. '/' .. file), true); if a then archives[#archives + 1] = a end
    end
    for _, name in ipairs({ 'Textures\\Meatwagon.blp', 'ReplaceableTextures\\TeamColor\\TeamColor00.blp' }) do
        local found = false; for _, a in ipairs(archives) do
            if a:load_file(name) then
                found = true; break
            end
        end
        assert(found, 'Missing native game texture: ' .. name)
    end
    for _, a in ipairs(archives) do a:close() end
    print('PASS: native Meatwagon and solid tower-rim textures exist in the installed game archives')
end
