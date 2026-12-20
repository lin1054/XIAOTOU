package.preload['game.core.move'] = function() return {} end
-- Exercise the real attribute definitions and player hero initialization.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local noop = function() end
local native = {SetWidgetLife = noop, ConvertUnitState = function(n) return n end}
package.preload['jass.common'] = function() return native end
package.preload['jass.japi'] = function() return {SetUnitState = noop, GetUnitState = noop} end
package.preload['jass.slk'] = function() return {} end
local hauling_starts,tower_starts=0,0
package.preload['game.map.player.lumber_hauling'] = function() return {start = function()hauling_starts=hauling_starts+1 end} end
package.preload['game.map.player.defense_towers'] = function() return {start = function()tower_starts=tower_starts+1 end} end
jass = native
log = {warn = error, error = error}
error_handle = function(msg) error(msg) end
util = {SafeVar = {create = function() return {} end}}
math.range = function(v, a, b) return math.max(a, math.min(b, v)) end
game = {unit = {__index = {}}, player = {__index = {}}, point = function(x, y) return {x, y} end}
dofile('map/script/game/map/unit/attribute/base.lua')
dofile('map/script/game/map/unit/attribute/data.lua')
local methods = game.unit.__index
function methods:is_hero() return true end
function methods:is_type() return false end
function methods:get_level() return self.level or 1 end
function methods:get_owner() return self.owner end
function methods:is_alive() return not self.dead and not self.removed end
function methods:add_type() end
function methods:add_skill() end
function methods:event_notify(name) if name=='玩家-注册英雄' then self.registrations=(self.registrations or 0)+1 end end
function methods:loop(interval, callback)
    assert(interval == 1000)
    self.regen = callback
    self.loop_count = (self.loop_count or 0) + 1
end
local players = {}
for i = 1, 2 do
    local p = {id = i}
    function p:is_player() return true end
    function p:is_self() return false end
    function p:createHero()
        self.create_count=(self.create_count or 0)+1
        self.created = setmetatable({owner = self, handle = {}}, {__index = methods})
        return self.created
    end
    players[i] = p
end
game.player = {each = function()
    local i = 0
    return function() i = i + 1; return players[i] end
end}
XLS = {['单位模板'] = {{}}}
WorkAfterRequire = {}
local factory=dofile('map/script/game/map/player/hero_init.lua')
assert(#WorkAfterRequire == 1)
WorkAfterRequire[1]()
for _,p in ipairs(players)do assert(not p.hero and not p.created,'Enabled startup must defer hero creation until after difficulty/talent') end
assert(hauling_starts==0 and tower_starts==0,'World setup must not create hero-dependent scenes during selection')
for _,p in ipairs(players)do assert(factory.create(p)==p.hero)end
for _, p in ipairs(players) do
    local hero = p.hero
    assert(hero == p.created)
    assert(hero:get('魔法上限') == 100 and hero:get('魔法') == 100, 'Hero must start with 100/100 mana')
    assert(hero.loop_count == 1)
    assert(hero.registrations==1 and p.create_count==1,'Factory registers exactly one primary hero')
    hero:set('魔法', 90); hero.regen()
    assert(hero:get('魔法') == 93, 'One-second tick must restore exactly 3 mana')
    hero:set('魔法', 99); hero.regen()
    assert(hero:get('魔法') == 100, 'Regeneration exceeded mana cap')
    hero:set('魔法', 10); hero.dead = true; hero.regen()
    assert(hero:get('魔法') == 10, 'Dead hero regenerated')
    hero.dead = false; hero.regen()
    assert(hero:get('魔法') == 13, 'Living hero did not resume regeneration')
    hero.level = 10
    assert(hero:get('魔法上限', true) == 100, 'Level growth changed configured base mana')
end
WorkAfterRequire[1]()
for _, p in ipairs(players) do
 assert(factory.create(p)==p.hero and p.create_count==1 and p.hero.loop_count==1 and p.hero.registrations==1,'Duplicate hero or regeneration loop')
end
assert(hauling_starts==#players and tower_starts==1,'Deferred world scenes initialize once')
-- Use the real alias resolver: gameplay fixtures previously masked this distinction.
for _, p in ipairs(players) do
    local hero=p.hero
    hero:set('单位护甲',1396);hero:set('额外护甲',0)
    assert(hero:get('护甲')==1396 and hero:get('总护甲')==1396 and hero:get('额外护甲')==0,'Armor reads must include white base armor even when green armor is zero')
    hero:add('护甲',15);assert(hero:get('护甲')==1411 and hero:get('额外护甲')==15,'Legacy armor rewards still add bonus armor')
    hero:add('护甲',-15);assert(hero:get('护甲')==1396,'Removing a legacy armor reward restores the original total')
    hero:set('护甲%',25);assert(hero:get('护甲')==1745,'Total armor includes percentage modifiers')
    hero:set('护甲%',0);hero:set('护甲',4);assert(hero:get('护甲')==1400 and hero:get('额外护甲')==4,'Legacy setters keep their bonus-armor meaning')
    hero:set('护甲',0);assert(hero:get('护甲',true)==1396,'Fresh reads resolve the total armor alias')
    local reduction=hero:get('护甲')/(100+hero:get('护甲'))
    assert(math.abs(reduction-1396/1496)<1e-9,'Displayed mitigation reads the same 1396 armor as combat')
end
local E=require 'game.map.thief.effects'
local C=require 'game.map.thief.config'
local state={hero=players[1].hero,vars={},stats={},skill_levels={},auxiliary={},wave=1,main_completed=0,main_stage=0}
assert(E.eval(state,'护甲')==1396,'Gameplay formulas see the true total armor')
local hero=state.hero
hero:set('单位攻击',1000)
local armor_independent=E.eval(state,C.skills.spikes.raw.TriggerSystemData.jn1.Hurt[1])
assert(math.abs(armor_independent-hero:get('攻击')*.1)<1e-9,'Thorns scales with actual attack at level one')
print('PASS: real attribute engine, all player heroes 100/100 mana, 3/sec, cap, death/resume, level growth and no duplicate timers')
print('PASS: real armor alias reads total base/bonus/percentage armor; legacy rewards, removals and setters retain their behavior')


