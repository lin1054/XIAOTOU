local jass = require('jass.common')
local regions = require('data.region_config')
local lumber = require('game.map.player.lumber_resource')
local hauling = {}

local SPEED = 160
local ARRIVAL_DISTANCE = 96
local GATHER_TIME = 1000
local TICK = 100
local RETURN_LUMBER = 'Arlm'
local RECEIVE_DISTANCE = 150

-- 接收判定与交付状态在同步逻辑中更新，避免重复结算或只显示飘字而未入账。
function hauling.receive_lumber(state)
    local shop, worker = state.shop, state.worker
    local amount = state.cargo_amount
    if not state.carrying or type(amount) ~= 'number' or not (amount > 0 and amount < math.huge)
        or not worker:is_alive() or not shop:is_alive() or shop:getAbilityLevel(RETURN_LUMBER) == 0
        or worker:get_point():distance(shop:get_point()) > RECEIVE_DISTANCE then
        return false
    end

    local total = lumber.add(state.player, amount)
    state.carrying, state.cargo_amount, state.phase = false, 0, 'to_tree'
    state.deliveries = state.deliveries + 1
    shop.received_lumber = (shop.received_lumber or 0) + amount
    worker:remove_animation_properties('lumber')
    game.instance:event_notify('科技商店-木材交付UI', {
        player = state.player, shop = shop, amount = amount,
    })
    log.info('科技商店接收木材', state.player.id, amount, '当前木材', total)
    return true
end

local function enable_lumber_dropoff(shop)
    if shop:getAbilityLevel(RETURN_LUMBER) == 0 then
        assert(shop:add_ability(RETURN_LUMBER), '添加接收木材能力失败')
    end
    shop:makePermanent(RETURN_LUMBER)
end

local function center(name)
    local r = assert(regions[name], '缺少区域配置: ' .. name)
    assert(#r == 4, '搬运位置必须配置为矩形区域: ' .. name)
    return game.point((r[1] + r[3]) / 2, (r[2] + r[4]) / 2)
end

local function create_scene(p)
    local shop_point, tree_point = center('科技商店'..p.id), center('树'..p.id)
    local shop = p:create_unit('科技商店', shop_point, 270)
    assert(shop, '科技商店创建失败')
    shop.XLS_data = { name = '科技商店', art = '' }
    enable_lumber_dropoff(shop)
    -- 商店和农民按要求出生在同一位置，取消商店阻挡以免工人卡在建筑里。
    shop:set_pathing(false)
    local general_shop = p:create_unit('杂货店', center('杂货店'..p.id), 270)
    assert(general_shop, '杂货店创建失败')
    general_shop.XLS_data = { name = '杂货店', art = '' }
    enable_lumber_dropoff(general_shop)
    -- 按区域中心摆放，保持建筑不阻挡通行。
    general_shop:set_pathing(false)
    local tree = jass.CreateDestructable(war3.string2id('LTlt'), tree_point[1], tree_point[2], 0, 1, 0)
    assert(tree and tree ~= 0, '树创建失败')
    jass.SetDestructableInvulnerable(tree, true)
    return {shop=shop,general_shop=general_shop,tree=tree,tree_point=tree_point,shop_point=shop_point}
end

local function launch_worker(p, scene)
    local shop, general_shop, tree = scene.shop, scene.general_shop, scene.tree
    local shop_point, tree_point = scene.shop_point, scene.tree_point
    local worker = p:create_unit('搬运农民', shop_point, 0)
    assert(worker, '搬运农民创建失败')
    worker.XLS_data = { name = '农民', art = '' }
    -- 初始与购买的工人共用此入口，关闭路径碰撞，避免往返时被单位或建筑堵住。
    worker:set_pathing(false)
    worker:set('移动速度', SPEED)
    -- 运输使用明确的往返状态机，避免原生采集按其默认数量额外发放木材。
    worker:remove_ability('Ahar')
    jass.SetUnitAcquireRange(worker.handle, 0)

    local state = {
        player = p, shop = shop, general_shop = general_shop, tree = tree, worker = worker,
        phase = 'to_tree', carrying = false, cargo_amount = 0, load_amount = 1, deliveries = 0,
    }
    state.scene = scene
    local function move_to(point)
        worker:issue_order('move', point)
    end
    local function arrived(point)
        return worker:get_point():distance(point) <= ARRIVAL_DISTANCE
    end
    local function stop(timer)
        timer:remove()
        state.phase = 'stopped'
        if state.carrying and not worker.removed then
            worker:remove_animation_properties('lumber')
        end
        state.carrying = false
        state.cargo_amount = 0
        if worker:is_alive() then worker:issue_order('stop') end
    end

    move_to(tree_point)
    state.timer = worker:loop(TICK, function(timer)
        if p.leaved or not worker:is_alive() or not shop:is_alive() or jass.GetDestructableLife(scene.tree or tree) <= 0 then
            stop(timer)
            return
        end
        if state.phase == 'to_tree' then
            if arrived(tree_point) then
                worker:issue_order('stop')
                jass.SetUnitFacing(worker.handle, worker:get_point():angle(tree_point) * 180 / math.pi)
                worker:set_animation('attack')
                state.phase = 'gathering'
                state.gather_until = game.clock() + GATHER_TIME
            elseif timer.looped % 10 == 0 then
                move_to(tree_point)
            end
        elseif state.phase == 'gathering' then
            if not arrived(tree_point) then
                state.phase = 'to_tree'
                move_to(tree_point)
            elseif game.clock() >= state.gather_until then
                assert(type(state.load_amount) == 'number' and state.load_amount > 0 and state.load_amount < math.huge, '每趟木材必须是正实数')
                state.carrying = true
                state.cargo_amount = state.load_amount
                if p.thief then game.instance:event_notify('小偷-伐木完成', {player=p, worker=worker, amount=1}) end
                worker:add_animation_properties('lumber')
                state.phase = 'to_shop'
                move_to(shop:get_point())
            end
        elseif state.phase == 'to_shop' then
            if hauling.receive_lumber(state) then
                move_to(tree_point)
            elseif timer.looped % 10 == 0 then
                move_to(shop:get_point())
            end
        end
    end)
    log.info('玩家1木材搬运初始化完成', '实际移速', jass.GetUnitMoveSpeed(worker.handle), '科技商店150码自动接收')
    return state
end

function hauling.start(p)
    if p.id < 1 or p.id > 4 or not p.hero or p.lumber_hauling then return end
    local state = launch_worker(p, create_scene(p))
    p.lumber_hauling = state
    return state
end

-- 复用同一棵树与接收商店，每名工人独立保存货物和往返状态。
function hauling.add_worker(p)
    local primary = p.lumber_hauling
    if not primary or not primary.scene or not primary.shop:is_alive() then return end
    return launch_worker(p, primary.scene)
end

-- Preserve the same point object so every existing worker follows the moved tree.
function hauling.shift_tree(p,steps)
    local scene=p.lumber_hauling and p.lumber_hauling.scene
    if not scene or steps<=0 then return false end
    local source,target=scene.tree_point,scene.shop_point
    local dx,dy=target[1]-source[1],target[2]-source[2]
    local distance=math.sqrt(dx*dx+dy*dy);local shift=75*steps
    if distance-250<shift then return false end
    local x,y=source[1]+dx/distance*shift,source[2]+dy/distance*shift
    local replacement=jass.CreateDestructable(war3.string2id('LTlt'),x,y,0,1,0)
    if not replacement or replacement==0 then return false end
    jass.SetDestructableInvulnerable(replacement,true)
    local old=scene.tree;scene.tree=replacement;source[1],source[2]=x,y
    local workers=p.thief and p.thief.workers_list or {p.lumber_hauling}
    for _,state in ipairs(workers) do state.tree=replacement end
    jass.RemoveDestructable(old)
    return true
end

return hauling
