local root = assert(arg[1])
local tool = assert(arg[2])
package.path = tool .. '/script/?.lua;' .. tool .. '/script/?/init.lua;' .. package.path
package.cpath = tool .. '/bin/?.dll;' .. package.cpath
local ok, fs = pcall(require, 'bee.filesystem')
if not ok then require('filesystem'); fs = _G.fs end
local storm = require 'ffi.stormlib'
local archive = assert(storm.open(fs.path(arg[3] or root .. '/.vscode/build/new_SLK.w3x'), true), 'Cannot open built map')
local count = 0
local selection_path='script/game/map/player/select.lua'
local selection_file=assert(io.open(root..'/map/'..selection_path,'rb'))
local selection_source=selection_file:read('a');selection_file:close()
assert(archive:load_file(selection_path:gsub('/','\\'))==selection_source,'Packaged selection queue differs')
assert(load(selection_source,'@'..selection_path));count=count+1
local input_path='script/game/map/skill/smart_cast.lua'
local input_file=assert(io.open(root..'/map/'..input_path,'rb'))
local input_source=input_file:read('a');input_file:close()
assert(archive:load_file(input_path:gsub('/','\\'))==input_source,'Packaged shop input guard differs')
assert(load(input_source,'@'..input_path));count=count+1
for _,name in ipairs({'body','card','header','row','rule'}) do
    local entry='UI/thief/attributes-'..name..'.tga'
    local file=assert(io.open(root..'/resource/'..entry,'rb'))
    local source=file:read('a');file:close()
    assert(archive:load_file(entry:gsub('/','\\'))==source,'Missing/different attribute panel texture: '..entry)
end
for _, name in ipairs({'script/界面/英雄属性.lua','script/界面/控制台/底板.lua','script/系统/伤害/base.lua',
 'script/game/map/thief/interaction.lua','script/game/map/thief/rules_v1.lua','script/game/map/item/unit.lua',
 'script/game/map/damage/registry.lua','script/game/map/damage/unit.lua','script/game/util/fps.lua','script/game/util/log.lua',
 'script/game/map/unit/base.lua','script/plugins/定期清理内存.lua','script/界面/UI/资源栏.lua','script/game/map/effect/effect_ex.lua',
 'script/game/map/unit/attribute/data.lua','script/game/map/thief/fixed_damage.lua',
 'script/game/map/thief/content.lua','script/game/map/thief/learning.lua','script/game/map/thief/description.lua',
 'script/界面/控制台/英雄按钮.lua','script/界面/控制台/商店按钮.lua','script/ui/base/detail/game.lua',
 'script/界面/技能测试.lua','script/界面/小偷局内.lua',
 'script/界面/控制台/底板.lua','script/game/map/thief/auxiliary.lua','script/game/map/thief/evolution.lua',
 'script/game/map/thief/combat.lua','script/game/map/thief/engine.lua','script/game/map/thief/effects.lua'}) do
    local file=assert(io.open(root .. '/map/' .. name,'rb'))
    local source=file:read('a');file:close()
    assert(archive:load_file(name:gsub('/','\\'))==source,'Packed attribute source differs: '..name)
    assert(load(source,'@'..name));count=count+1
end
for _, name in ipairs({'plugin_main.lua', 'path.lua', 'script/init.lua', 'script/initxlsx.lua', 'script/xlsx.lua', 'script/data/region_config.lua', 'script/data/region_rows.lua', 'script/game/map/player/hero_init.lua', 'script/界面/init.lua', 'script/界面/按键闪烁.lua'}) do
    local packed = assert(archive:load_file(name:gsub('/', '\\')), 'Missing packed entry: ' .. name)
    local file = assert(io.open(root .. '/map/' .. name, 'rb'))
    local source = file:read('a')
    file:close()
    assert(packed == source, 'Packed content differs: ' .. name)
    assert(load(packed, '@' .. name), 'Invalid packed Lua: ' .. name)
    if name == 'path.lua' then
        local env = {package={path='', local_map_path='stale'}}
        assert(load(packed, '@path.lua', 't', env))()
        assert(env.package.local_map_path == nil and not env.package.path:find(':'), 'Non-portable Lua paths detected')
    end
    count = count + 1
end
assert(archive:load_file('war3map.j'), 'JASS entry missing')
local font = assert(io.open(root .. '/resource/fonts.ttf', 'rb'))
local font_source = font:read('a');font:close()
assert(archive:load_file('resource\\fonts.ttf') == font_source, 'Packaged resource/fonts.ttf is missing or differs from source')
local skin_file = assert(io.open(root .. '/map/war3mapskin.txt', 'rb'))
local skin_source = skin_file:read('a');skin_file:close()
local skin = assert(archive:load_file('war3mapskin.txt'), 'Native font skin missing')
for _, key in ipairs({'MasterFont','MessageFont','ChatFont','EscMenuTextFont','InfoPanelTextFont','TextTagFont'}) do
    assert(skin:find(key .. '=resource\\fonts.ttf', 1, true), 'Wrong native font setting: ' .. key)
    assert(skin_source:find(key .. '=resource\\fonts.ttf', 1, true), 'Wrong source font setting: ' .. key)
end
assert(skin:find('CommandButtonCooldown=interface\\cooldown ui.mdx', 1, true), 'Existing cooldown model changed')
for _,name in ipairs({'script/ui/base/controls/text.lua','script/ui/base/controls/edit.lua','script/ui/base/detail/template.lua','script/界面/UI/聊天信息框.lua'}) do
    local packed = assert(archive:load_file(name:gsub('/', '\\')), 'Missing font UI source: ' .. name)
    local file = assert(io.open(root .. '/map/' .. name, 'rb'))
    local source = file:read('a');file:close()
    assert(packed == source, 'Packaged UI font code differs: ' .. name)
    assert(load(packed, '@' .. name), 'Invalid packaged font code: ' .. name)
    count = count + 1
end
local units_file=assert(io.open(root .. '/map/script/table/UnitData.ini','rb'))
local units_source=units_file:read('a');units_file:close()
assert(archive:load_file('script\\table\\UnitData.ini')==units_source,'Packaged unit definitions differ from source')
assert(loadfile(root..'/.vscode/tests/native-shop-template.lua'))(archive)
archive:close()
print('PASS: ' .. count .. ' packed Lua inputs match source and compile; JASS entry present')
print('PASS: original fonts.ttf is byte-identical; all six native font keys and the existing cooldown model match source settings')

