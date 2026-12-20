-- Run from project root using Lua 5.3. Uses the actual damage formula and combat modules.
local root='map/script/'
local event, callbacks, cancelled = {}, {}, 0
local no_op=function() end
local owner={event_notify=no_op,is_player=function()return false end}
table.createReadOnlyTable=function(t)return t end
package.preload['jass.common']=function()return {
    GetEventDamage=function()return event.amount end,
    GetEventDamageSource=function()return event.source end,
    GetTriggerUnit=function()return event.target end,
}end
package.preload['jass.slk']=function()return {}end
jass=require('jass.common')
japi={EXGetEventDamageData=function(i)assert(i==2);return event.attack and 1 or 0 end,
    EXSetEventDamage=function(n)assert(n==0);cancelled=cancelled+1 end}
war3={CreateTrigger=function(_,action)callbacks[#callbacks+1]=action;return action end}
game={unit={__index={},j_unit=function(handle)return handle end},player={},clock=function()return 100 end,
    instance={event_dispatch=no_op,event_notify=no_op,event_path=function()return function()return no_op end end},
    rnd={damage=function()return 100 end}}
log={warn=function(...)error(table.concat({...},' '))end,error=error}
local damage=dofile(root..'game/map/damage/base.lua')
dofile(root..'系统/伤害/base.lua')
dofile(root..'game/map/damage/unit.lua')
local function make_unit(hp,attack,armor,ranged)
    local u={values={['生命']=hp,['生命上限']=hp,['攻击']=attack,['护甲']=armor or 0},alive=true,
        handle={},event_dispatch=no_op,event_notify=no_op,set_data=no_op}
    setmetatable(u,{__index=game.unit.__index})
    function u:get(k)return self.values[k] or 0 end
    function u:set(k,v)self.values[k]=v end
    function u:is_alive()return self.alive end
    function u:has_restriction()return false end
    function u:get_point()return setmetatable({},{__mul=function()return 100 end})end
    function u:get_owner()return owner end
    function u:get_controller()return owner end
    function u:get_attack_type()return '物理' end
    function u:get_weapon()return self.weapon or {on_hit=no_op} end
    function u:isMelee()return not ranged end
    function u:kill()self.alive=false;self.values['生命']=0;return true end
    -- Isolate projectile travel, retaining the real attack/damage/formula/death pipeline.
    function u:range_attack_start(data)self.projectile=data end
    return u
end
local function hit(source,target,amount,attack)
    event={source=source,target=target,amount=amount,attack=attack}
    callbacks[1]()
end
local hero=make_unit(500000,10000)
local first=make_unit(10000,50)
hit(hero,first,7.5,true)
assert(not first:is_alive() and cancelled==1,'10000 attack must kill a 10000 HP unarmored tower, despite native damage != 1')
local second=make_unit(20000,100,2)
hit(hero,second,6,true)
assert(second:get('生命')==10200,'Lua armor must apply exactly once (2% reduction)')
local tower=make_unit(40000,150,4,true)
hit(tower,hero,0.9434,true)
assert(tower.projectile and hero:get('生命')==500000,'Ranged damage must wait for projectile impact')
tower:attackDamage(tower.projectile)
assert(hero:get('生命')==499850 and cancelled==3,'Tower projectile must deal its Lua attack to the hero')
hit(hero,second,1,false)
assert(second:get('生命')==10200 and cancelled==3,'One-point spells must not be mistaken for normal attacks')
hit(hero,second,0,true)
assert(second:get('生命')==10200 and cancelled==3,'Zero damage must not trigger or recurse')
hit(nil,second,20,true)
assert(cancelled==3,'Do not intercept unmanaged native units')
local launched
game.mover={target=function(data)
 launched=data;data.mover={};return data
end}
tower.range_attack_start=game.unit.__index.range_attack_start
tower.get_real_size=function()return 1 end
tower.get_launch_point=function(self)return self:get_point()end
tower.weapon={on_hit=no_op,missile_model='Abilities\\Weapons\\FireBallMissile\\FireBallMissile.mdl',missile_speed=1700,missile_arc=0}
local hp=hero:get('生命')
hit(tower,hero,1,true)
assert(launched and launched.model==tower.weapon.missile_model and launched.speed==1700)
assert(hero:get('生命')==hp,'The actual ranged attack must wait for its projectile')
launched:on_finish()
assert(hero:get('生命')==hp-150 and launched.source==tower,'The projectile applies Lua attack damage exactly once on impact')
hit(tower,hero,1,true);hero.alive=false;hp=hero:get('生命');launched:on_finish()
assert(hero:get('生命')==hp,'Projectiles cannot damage a dead target')
print('PASS: native attack classification, native damage cancellation, 10000 one-hit kill, Lua armor, tower projectile damage, spell/zero/unmanaged exclusion')
print('PASS: actual ranged projectile model/speed, delayed impact damage and dead-target guard')
