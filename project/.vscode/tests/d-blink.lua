local input, synced, sent = nil, nil, {}
local chat, active, mouse_x, mouse_y = false, true, 320.25, -480.5
local projected_x, projected_y, projections = 0, 0, 0
local moved, last_point = 0, nil
local owner = {}
local hero = {alive = true, owner = owner, mana = 100, x = 0, y = 0, blocked = false}
owner.hero = hero
function hero:is_alive() return self.alive end
function hero:get_owner() return self.owner end
function hero:get(name) assert(name == '魔法'); return self.mana end
function hero:add(name, value) assert(name == '魔法'); self.mana = self.mana + value end
function hero:get_point() return {get = function() return self.x, self.y end} end
function hero:blink(point)
    if self.blocked then return false end
    moved = moved + 1; last_point = point
    return true
end
local server = {player = owner, register_event = function(name, callbacks)
    assert(name == '按键闪烁'); synced = callbacks
end}
package.preload['jass.japi'] = function() return {
    GetChatState = function() return chat end,
    IsWindowActive = function() return active end,
    GetMouseX = function() return mouse_x end,
    GetMouseY = function() return mouse_y end,
} end
package.preload['ui.client.util'] = function() return {send_message = function(info, queued)
    assert(queued == false)
    sent[#sent + 1] = info
end} end
package.preload['ui.server.util'] = function() return server end
KEY = {D = 68, A = 65}
ui = {
    register_event = function(events) input = events end,
    get_mouse_pos = function() return 960, 540 end,
    screen_to_world = function(x, y)
        assert(x == 960 and y == 540)
        projections = projections + 1
        return projected_x, projected_y
    end,
}
game = {point = function(x, y) return {x, y} end}
-- Load the real rectangle module: it exports game.rect, never a global rect.
package.preload['jass.common'] = function() return {} end
local rect_module = dofile('map/script/game/core/rect.lua')
rect_module.map = rect_module.create(-8000, -8000, 8000, 8000)
assert(game.rect == rect_module and rawget(_G, 'rect') == nil)
dofile('map/script/界面/按键闪烁.lua')
assert(input and synced)
local function press()
    input.on_key_up(KEY.D)
    input.on_key_down(KEY.D)
end
input.on_key_down(KEY.A)
assert(#sent == 0)
press()
assert(#sent == 1 and moved == 0, 'Local input moved a synchronized unit')
local info = sent[1]
assert(info.type == '按键闪烁' and info.func_name == 'start')
assert(#info.params == 2 and info.params[1] == mouse_x and info.params[2] == mouse_y)
synced.start(table.unpack(info.params))
assert(moved == 1 and last_point[1] == mouse_x and last_point[2] == mouse_y)
input.on_key_down(KEY.D)
assert(#sent == 1, 'Holding D repeated the action')
press()
assert(#sent == 2, 'Releasing D did not rearm input')
chat = true; press(); assert(#sent == 2)
chat = false; active = false; press(); assert(#sent == 2)
active = true; mouse_x = 0; mouse_y = 0; press()
assert(#sent == 3 and projections == 1)
synced.start(table.unpack(sent[3].params))
assert(moved == 2 and last_point[1] == 0 and last_point[2] == 0, 'Map origin rejected')
mouse_x = 0/0; press(); assert(#sent == 3)
mouse_x = math.huge; press(); assert(#sent == 3)
local before = moved
for _, pair in ipairs({{9000, 0}, {0, -9000}, {math.huge, 1}, {0/0, 1}, {'10', 20}, {false, 20}}) do
    synced.start(pair[1], pair[2])
end
synced.start(nil, nil)
assert(moved == before, 'Invalid synchronized target accepted')
hero.alive = false; synced.start(100, 200); assert(moved == before)
hero.alive = true; hero.owner = {}; synced.start(100, 200); assert(moved == before)
hero.owner = owner; owner.hero = nil; synced.start(100, 200); assert(moved == before)
owner.hero = hero; server.player = nil; synced.start(100, 200); assert(moved == before)
local second = {}
local second_hero = {is_alive = function() return true end, get_owner = function() return second end,
    get = function() return 100 end, add = function(_, name, value) assert(name == '魔法' and value == -5) end,
    get_point = function() return {get = function() return 0, 0 end} end,
    blink = function(_, p) assert(p[1] == 50 and p[2] == 60); moved = moved + 1; return true end}
second.hero = second_hero; server.player = second
synced.start(50, 60)
assert(moved == before + 1, 'Blink did not use the message player hero')
server.player = owner
hero.mana = 100
local prior = moved
synced.start(480, 640)
assert(moved == prior + 1 and last_point[1] == 480 and last_point[2] == 640)
assert(hero.mana == 95, '800-range blink must cost exactly 5 mana')
synced.start(1200, 1600)
assert(math.abs(last_point[1] - 480) < 0.00001 and math.abs(last_point[2] - 640) < 0.00001)
assert(hero.mana == 90, 'Over-range blink must clamp to 800 and cost 5')
hero.x, hero.y = 1000, -2000
synced.start(2600, -2000)
assert(last_point[1] == 1800 and last_point[2] == -2000, 'Range must start at hero position')
hero.mana = 4.99; prior = moved
synced.start(1100, -2000)
assert(moved == prior and hero.mana == 4.99, 'Insufficient mana must not blink or charge')
hero.mana = 5
synced.start(1100, -2000)
assert(moved == prior + 1 and hero.mana == 0, 'Exactly 5 mana must permit one blink')
synced.start(1100, -2000)
assert(moved == prior + 1 and hero.mana == 0, 'Empty mana must reject repeat')
hero.mana = 100; hero.blocked = true; prior = moved
synced.start(1100, -2000)
assert(moved == prior and hero.mana == 100, 'Failed blink must not charge')
hero.blocked = false
synced.start(9000, 0)
assert(moved == prior and hero.mana == 100, 'Invalid target must not charge')
owner.thief = {status='victory'}
synced.start(1100, -2000)
assert(moved == prior and hero.mana == 100, 'Finished thief session must reject blink and mana charge')
owner.thief = nil
print('PASS: synchronized D input, 800 range from hero, 5 mana on success, insufficient/exact mana, blocked/invalid/dead/foreign target guards, no post-result blink')


