local root='map/script/'
local config=dofile(root..'data/defense_towers.lua')
local regions=dofile(root..'data/region_config.lua')
local rows=dofile(root..'data/region_rows.lua')
local created,weapons,effects={},{},{}
local point_mt={__mul=function(a,b)return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)end}
local candidate
local owner={id=6}
function owner:create_unit(template,point,facing)
    assert(template=='不死族防御塔')
    local tower={point=point,owner=self,facing=facing,values={},handle={},removed_abilities={}}
    function tower:remove_ability(id) self.removed_abilities[id]=true end
    function tower:set(key,value)
        assert(key~='生命上限' and key~='攻击' and key~='护甲','Read-only attributes must not be assigned')
        self.values[key]=value
    end
    function tower:get(key) return key=='生命上限' and self.values['单位生命'] or self.values[key] end
    function tower:add_weapon(name) assert(weapons[name] and weapons[name].melee==false);self.weapon=weapons[name] end
    function tower:UI_add_hp_bar() self.hp_bar=true end
    function tower:loop(ms, callback) assert(ms==250); self.targeting=callback end
    function tower:event_path()
        return function(name)return function(callback)assert(name=='单位-攻击抬手');self.attack_windup=callback end end
    end
    function tower:is_alive()return not self.dead end
    function tower:has_restriction()return self.disarmed end
    function tower:is_hard_restriction()return self.stunned end
    function tower:get_point()return self.point end
    function tower:get_current_attack_target()return self.target end
    function tower:issue_order(order,target)
        assert(order=='attack' or order=='stop');self.target=target
        if order=='attack' then self.orders=(self.orders or 0)+1 else self.stops=(self.stops or 0)+1 end
    end
    created[#created+1]=tower
    return tower
end
local native={ConvertUnitState=function(id) return id end,SetUnitInvulnerable=function(handle,value) handle.invulnerable=value end}
local japi={SetUnitState=function(handle,id,value) handle[id]=value end,
    SetUnitPressUIVisible=function(handle,value) handle.native_bar=value end}
package.preload['jass.common']=function() return native end
package.preload['jass.japi']=function() return japi end
package.preload['data.defense_towers']=function() return config end
package.preload['data.region_config']=function() return regions end
package.preload['data.region_rows']=function() return rows end
game={player={[6]=owner},point=function(x,y)return setmetatable({x,y},point_mt)end,weapon={
    get=function(name)return weapons[name]end,
    new=function(data)weapons[data.name]=data;return data end,
}}
game.effect_ex=function(data)
    local effect={data=data,size=data.size}
    function effect:set_animation(name) self.animation=name end
    function effect:set_size(size) self.size=size;self.resizes=(self.resizes or 0)+1 end
    function effect:remove()assert(not self.removed,'Warning removed twice');self.removed=true end
    effects[#effects+1]=effect;return effect
end
game.selector=function()
    local selector={}
    function selector:in_range(point,range)assert(range==700);return self end
    function selector:is_enemy(tower)return self end
    function selector:of_visible(tower)return self end
    function selector:add_filter(filter)self.exact_range=filter;return self end
    function selector:sort_nearest(point)return self end
    function selector:first()return candidate and (not self.exact_range or self.exact_range(candidate)) and candidate or nil end
    return selector
end
log={info=function()end}
local module=dofile(root..'game/map/player/defense_towers.lua')
local towers=module.start()
local positions={{2704,432},{3408,1008},{3440,-112},{4496,496},{5104,1392},{5136,-368},{6160,496}}
local last_hp=0
assert(#towers==7 and #created==7,'Exactly seven towers must be created')
for i,tower in ipairs(towers)do
    assert(tower.owner==owner and tower.tower_row==30+i and tower.tower_level==i)
    assert(tower.point[1]==positions[i][1] and tower.point[2]==positions[i][2],'Tower must use workbook row center')
    assert(tower.show_name==rows[30+i] and tower.XLS_data.name==rows[30+i])
    assert(tower.values['单位生命']>last_hp and tower.values['生命']==tower.values['单位生命'],'Increasing max HP and full initial HP')
    assert(tower.values['单位攻击']==50*i and tower.values['单位护甲']==2*(i-1))
    assert(tower.values['移动速度']==0 and tower.values['攻击距离']==700 and tower.values['索敌范围']==700 and tower.values['攻击间隔']==1.5)
    assert(tower.handle.invulnerable==false and tower.removed_abilities.Avul and tower.handle[0x20]==0,'Towers must be damageable through the custom combat system')
    assert(tower.hp_bar and tower.weapon.missile_speed==900,'Towers need visible HP and ranged weapon')
    assert(tower.handle.native_bar==false and tower.targeting,'Hide duplicate native HP bar and start targeting')
    local warning=tower.attack_range_warning
    assert(warning and warning.data.model==[[UI\thief\tower-range.mdx]] and warning.data.follow==tower and warning.animation=='Stand')
    assert(module.warning_radius==100 and warning.data.static,'The precise rim must stay visible in reduced-effect mode')
    assert(warning.data.remove_when_follow_die and warning.data.immediate_remove,'Warnings must follow lifecycle cleanup')
    assert(math.abs(warning.size*module.warning_radius-700)<1e-6,'Warning geometry radius must equal actual attack range')
    last_hp=tower.values['单位生命']
end
local tower=towers[1]
local timer={remove=function(self)self.removed=true end}
candidate={point=game.point(2204,432)}
function candidate:get_point()return self.point end
function candidate:is_alive()return not self.dead end
function candidate:is_enemy()return true end
function candidate:is_visible()return true end
function candidate:has_restriction()return false end
tower.targeting(timer)
assert(tower.target==candidate and tower.orders==1,'Idle tower must issue a native attack order')
tower.targeting(timer)
assert(tower.orders==1,'Keep valid target without interrupting attack windup')
tower.target=nil;tower.disarmed=true;tower.targeting(timer)
assert(tower.orders==1,'Disarmed towers must not acquire targets')
tower.disarmed=false;tower.target=nil
candidate.point=game.point(tower.point[1]+701,tower.point[2]);tower.targeting(timer)
assert(tower.orders==1 and not tower.target,'Expanded native selector results outside the displayed radius cannot acquire a target')
candidate.point=game.point(tower.point[1]+700,tower.point[2]);tower.targeting(timer)
assert(tower.orders==2 and tower.target==candidate,'The displayed rim is inside the inclusive attack boundary')
candidate.point=game.point(tower.point[1]+700.001,tower.point[2]);tower.targeting(timer)
assert(tower.stops==1 and not tower.target,'Leaving the exact rim clears the old native attack order')
tower.targeting(timer);assert(tower.stops==1,'An already cleared target must not spam stop orders')
tower.attack_windup(nil,{target=candidate})
assert(tower.stops==2,'Native attack windup outside the rim is stopped before another shot')
candidate.point=game.point(tower.point[1]+700,tower.point[2]);tower.attack_windup(nil,{target=candidate})
assert(tower.stops==2,'A native attack on the exact rim proceeds normally')
tower.target=candidate;tower.values['攻击距离']=0;tower.targeting(timer)
assert(tower.stops==3 and not tower.target and not tower.attack_range_warning,'Zero range stops attacks and hides the rim')
tower.values['攻击距离']=700;tower.targeting(timer)
tower.disarmed=true
local warning=tower.attack_range_warning
local effect_count=#effects
tower.values['攻击距离']=1000;tower.targeting(timer)
assert(warning==tower.attack_range_warning and math.abs(warning.size*module.warning_radius-1000)<1e-6,'Changed range must resize the existing warning even when disarmed')
tower.targeting(timer);assert(warning.resizes==1 and #effects==effect_count,'Unchanged range must not rebuild or resize warnings')
tower.values['攻击距离']=0;tower.targeting(timer);assert(warning.removed and not tower.attack_range_warning,'Zero range must remove the circle')
tower.values['攻击距离']=700;tower.targeting(timer);warning=tower.attack_range_warning
assert(warning and not warning.removed and #effects==effect_count+1)
tower.disarmed=false;tower.dead=true;tower.targeting(timer)
assert(timer.removed,'Death must remove targeting timer')
assert(warning.removed and not tower.attack_range_warning,'Death must remove the warning')
local removed=towers[2];local old_warning=removed.attack_range_warning;removed.removed=true
local removed_timer={remove=function(t)t.removed=true end};removed.targeting(removed_timer)
assert(removed_timer.removed and old_warning.removed and not removed.attack_range_warning,'Unit removal must also clean its warning')
assert(module.start()==towers and #created==7,'Repeated initialization must not duplicate towers')
game.undead_towers=nil
local hp=config[2].hp;config[2].hp=config[1].hp
assert(not pcall(module.start) and #created==7,'Invalid HP progression must fail before creating partial scenery')
config[2].hp=hp
local old=rows[31];rows[31]=nil
assert(not pcall(module.start) and #created==7,'Missing workbook rows must fail before creation')
rows[31]=old
print('PASS: seven towers with precise static rims, exact inclusive targeting, dynamic/zero range, disarmed updates, death/removal cleanup and idempotence')
