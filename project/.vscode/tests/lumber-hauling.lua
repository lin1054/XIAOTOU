local root = 'map/script/'
local now, balance, created, callback, timer = 0, 0, {}, nil, nil
local native = {
    PLAYER_STATE_RESOURCE_LUMBER = 1,
    CreateDestructable = function(_,x,y) return {x=x,y=y,life=100} end,
    SetDestructableInvulnerable = function() end,
    GetDestructableLife = function(tree) return tree.life end,
    RemoveDestructable = function(tree) tree.life=0;tree.removed=true end,
    SetUnitAcquireRange = function() end,
    GetUnitMoveSpeed = function() return 160 end,
    SetUnitFacing = function() end,
    GetPlayerState = function() return balance end,
    SetPlayerState = function(_,_,value) balance=math.floor(value) end,
}
package.preload['jass.common'] = function() return native end
package.preload['data.region_config'] = function() return dofile(root..'data/region_config.lua') end
package.preload['game.map.player.lumber_resource'] = function() return dofile(root..'game/map/player/lumber_resource.lua') end
local function point(x,y,z)
    return setmetatable({x,y,z or 0},{__index={
        get=function(p) return p[1],p[2],p[3] end,
        distance=function(p,q) return math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2) end,
        angle=function(p,q) return math.atan(q[2]-p[2],q[1]-p[1]) end,
    }})
end
game={point=point,clock=function() return now end}
local floats={}
game.texttag=function() error('Lumber delivery must not use native text tags') end
game.instance={event_notify=function(_,name,data)
    assert(name=='科技商店-木材交付UI');floats[#floats+1]=data
end}
war3={string2id=function(id) return id end}
log={info=function() end}
local function player(id)
    local p={id=id,hero={},handle=id}
    function p:create_unit(name,pos)
        local u={name=name,handle={},pos=point(pos[1],pos[2]),alive=true,abilities={}}
        function u:getAbilityLevel(id) return self.abilities[id] or 0 end
        function u:add_ability(id) self.abilities[id]=1;return true end
        function u:makePermanent(id) self.permanent=id end
        function u:set_pathing(flag) self.pathing=flag end
        function u:set(key,value) self[key]=value end
        function u:remove_ability(id) self.removed_ability=id end
        function u:issue_order(order,target) self.order,self.target=order,target end
        function u:get_point() return self.pos end
        function u:set_animation(animation) self.animation=animation end
        function u:add_animation_properties() self.lumber=true end
        function u:remove_animation_properties() self.lumber=false end
        function u:is_alive() return self.alive end
        function u:loop(_,fn)
            callback=fn
            timer={looped=0,remove=function(t) t.removed=true end}
            return timer
        end
        created[#created+1]=u
        return u
    end
    return p
end
local function tick(ms)
    now=now+(ms or 100);timer.looped=timer.looped+1;callback(timer)
end
local hauling=dofile(root..'game/map/player/lumber_hauling.lua')
local lumber=require('game.map.player.lumber_resource')
assert(hauling.start(player(5))==nil and #created==0,'Only active player slots 1–4 may get workers')
local p=player(1)
local state=hauling.start(p)
assert(state.worker['移动速度']==160 and state.shop.pos[1]==976 and state.worker.pos[2]==-112)
assert(state.worker.pathing==false,'Initial lumber worker ignores collision')
assert(state.tree.x==1968 and state.tree.y==-112)
assert(state.general_shop.pos[1]==944 and state.general_shop.pos[2]==976,'General shop region center')
assert(state.shop.pathing==false,'Worker must be able to reach the technology shop receiving radius')
assert(state.general_shop:getAbilityLevel('Arlm')==1 and state.general_shop.permanent=='Arlm','General shop must accept lumber')
assert(state.shop:getAbilityLevel('Arlm')==1 and state.shop.permanent=='Arlm','Delivery shop must accept lumber')
assert(hauling.start(p)==nil and #created==3,'Duplicate initialization')
tick(5000)
assert(balance==0 and not state.carrying,'Travel time alone must not grant lumber')
state.worker.pos=point(1968,-112);tick()
assert(state.phase=='gathering' and balance==0)
state.worker.pos=point(1500,-112);tick(1000)
assert(state.phase=='to_tree' and not state.carrying,'Interrupted harvest must not produce cargo')
for expected=1,2 do
    state.worker.pos=point(1968,-112);tick();tick(1000)
    assert(state.carrying and state.worker.lumber and balance==expected-1,'Pickup must not grant lumber')
    state.worker.pos=point(1500,-112);tick(5000)
    assert(balance==expected-1,'A partial return trip must not grant lumber')
    state.worker.pos=point(944,976);tick()
    assert(balance==expected-1 and state.carrying,'The general shop must not receive this cargo')
    state.worker.pos=point(1126.001,-112);tick()
    assert(balance==expected-1 and state.carrying,'150.001 units must not receive cargo')
    state.worker.pos=point(1126,-112);tick()
    assert(balance==expected and state.deliveries==expected and not state.carrying and not state.worker.lumber)
    tick()
    assert(balance==expected,'Standing at the shop must not repeatedly grant lumber')
end
state.worker.pos=point(1968,-112);tick();tick(1000)
state.worker.pos=point(976,-112)
state.shop.abilities.Arlm=0;tick()
assert(balance==2 and state.carrying,'A shop without the receiving ability cannot accept cargo')
state.shop:add_ability('Arlm');tick()
assert(balance==3 and not state.carrying,'Restoring the receiving ability must accept cargo exactly once')
state.load_amount=0.25
for i=1,4 do
    state.worker.pos=point(1968,-112);tick();tick(1000)
    assert(state.cargo_amount==0.25 and state.worker.target==state.shop.pos,'Real cargo must head to the technology shop')
    state.worker.pos=point(976,-112);tick()
    assert(math.abs(lumber.get(p)-(3+i*0.25))<1e-12,'Fractional lumber must accumulate without truncation')
    assert(balance==math.floor(3+i*0.25),'Native counter must mirror the integer portion')
end
state.load_amount=1.25
state.worker.pos=point(1968,-112);tick();tick(1000)
state.worker.pos=point(976,-112);tick()
assert(lumber.get(p)==5.25 and balance==5 and p.lumber_fraction==0.25)
local tag=floats[#floats]
assert(tag.amount==1.25 and tag.shop==state.shop and tag.player==p,'UI event must carry the real quantity and technology shop')
assert(#floats==state.deliveries and state.shop.received_lumber==5.25,'Exactly one float per delivery')
assert(state.general_shop.received_lumber==nil,'The general shop must not receive the technology shop deliveries')
assert(not hauling.receive_lumber(state) and lumber.get(p)==5.25,'Repeated receiving must not duplicate empty cargo')
state.tree.life=0;tick()
assert(timer.removed and state.phase=='stopped' and balance==5,'Destroyed tree must stop production')
local p2=player(1);local dead=hauling.start(p2);dead.worker.alive=false;tick()
assert(timer.removed and balance==5,'Dead worker must stop production')
local p3=player(1);local left=hauling.start(p3);p3.leaved=true;tick()
assert(timer.removed and left.phase=='stopped' and balance==5,'Leaving must stop production')
local original_total=lumber.get(p)
balance=balance+2
assert(lumber.get(p)==original_total+2,'External native resource changes must preserve the fractional portion')
local boundary={handle=1};balance=0
for _=1,10 do lumber.add(boundary,0.1) end
assert(balance==1 and math.abs(lumber.get(boundary)-1)<1e-12,'Repeated decimal additions must settle at the integer boundary')
local moving=player(4);local moved=hauling.start(moving);local old_tree=moved.tree;local distance=moved.scene.tree_point:distance(moved.scene.shop_point)
assert(hauling.shift_tree(moving,1));assert(old_tree.removed and moved.tree~=old_tree and math.abs(moved.scene.tree_point:distance(moved.scene.shop_point)-(distance-75))<1e-9)
moved.worker.pos=point(moved.scene.tree_point[1],moved.scene.tree_point[2]);tick();tick(1000)
assert(not timer.removed and moved.carrying,'Moving the tree must preserve existing worker production')
local extra=hauling.add_worker(moving)
assert(extra and extra.worker~=moved.worker and extra.worker.pathing==false and extra.scene==moved.scene,'Additional workers share the collision-free launch path')
print('PASS: technology shop 150-unit boundary, general shop rejection, decimal accounting, one UI event per delivery, no native text tags, lifecycle cleanup and real tree relocation')
