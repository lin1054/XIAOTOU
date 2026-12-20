local jass = require('jass.common')
local japi = require('jass.japi')
local config = require('data.defense_towers')
local regions = require('data.region_config')
local row_names = require('data.region_rows')
local towers = {}
-- 专用静态细线圈：实色外缘半径100，没有预警贴图透明留白或缩放动画。
towers.warning_model = [[UI\thief\tower-range.mdx]]
towers.warning_radius = 100

local function remove_warning(tower)
    if tower.attack_range_warning then
        tower.attack_range_warning:remove()
        tower.attack_range_warning = nil
    end
    tower.warning_range = nil
end

local function update_warning(tower)
    local range = math.max(0, tower:get('攻击距离'))
    if range <= 0 then remove_warning(tower); return end
    local effect = tower.attack_range_warning
    if not effect or effect.removed then
        effect = game.effect_ex({
            model=towers.warning_model, follow=tower, high=2,
            size=range/towers.warning_radius, remove_when_follow_die=true,
            immediate_remove=true, static=true,
        })
        effect:set_animation('Stand')
        tower.attack_range_warning = effect
        tower.warning_range = range
    elseif tower.warning_range ~= range then
        effect:set_size(range/towers.warning_radius)
        tower.warning_range = range
    end
end

-- 空闲时主动索敌，保留有效目标，不重复下令打断攻击前摇。
local function start_targeting(tower)
    -- 原生范围缓冲和带碰撞的枚举不能把新攻击起点延伸到显示圈外。
    tower:event_path('script\\game\\map\\player\\defense_towers.lua:range')('单位-攻击抬手')(function(_, event)
        local target = event and event.target
        local range = math.max(0, tower:get('攻击距离'))
        if target and (range <= 0 or tower:get_point() * target:get_point() > range) then
            tower:issue_order('stop')
        end
    end)
    update_warning(tower)
    tower:loop(250, function(timer)
        if tower.removed or not tower:is_alive() then remove_warning(tower); timer:remove(); return end
        update_warning(tower)
        if tower:has_restriction('缴械') or tower:is_hard_restriction() then return end
        local point, range = tower:get_point(), math.max(0, tower:get('攻击距离'))
        local target = tower:get_current_attack_target()
        if target and (range <= 0 or point * target:get_point() > range) then
            tower:issue_order('stop'); target = nil
        end
        if range <= 0 then return end
        if target and target:is_alive() and target:is_enemy(tower)
            and not target:has_restriction('无敌') and target:is_visible(tower)
            and point * target:get_point() <= range then return end
        target = game.selector():in_range(point, range):is_enemy(tower):of_visible(tower)
            :add_filter(function(unit) return point * unit:get_point() <= range end)
            :sort_nearest(point):first()
        if target then tower:issue_order('attack', target) end
    end)
end

function towers.start()
    if game.undead_towers then return game.undead_towers end
    local positions, previous_hp = {}, 0
    for i, data in ipairs(config) do
        local name = assert(row_names[data.row], '区域表缺少防御塔行: ' .. data.row)
        local rect = assert(regions[name], '防御塔区域不存在: ' .. name)
        assert(#rect == 4, '防御塔需要矩形区域: ' .. name)
        assert(data.hp > previous_hp and data.attack > 0 and data.range > 0 and data.interval > 0,
            '防御塔属性无效，生命必须逐座递增: ' .. name)
        previous_hp = data.hp
        positions[i] = { name = name, point = game.point((rect[1]+rect[3])/2, (rect[2]+rect[4])/2) }
    end
    local owner = assert(game.player[6], '敌方玩家6尚未初始化')
    local weapon_name = '不死族幽魂塔弹道'
    if not game.weapon.get(weapon_name) then
        game.weapon.new({
            name = weapon_name, melee = false, attack_type = '物理', attack_range = 0,
            missile_model = [[Abilities\Weapons\ZigguratMissile\ZigguratMissile.mdl]],
            missile_speed = 900, missile_arc = 0,
        })
    end
    local list = {}
    game.undead_towers = list
    for i, data in ipairs(config) do
        local pos = positions[i]
        local tower = assert(owner:create_unit('不死族防御塔', pos.point, 270), '防御塔创建失败: ' .. pos.name)
        list[i] = tower
        tower.show_name = pos.name
        tower.XLS_data = { name = pos.name }
        tower.tower_row, tower.tower_level = data.row, i
        tower:remove_ability('Avul')
        jass.SetUnitInvulnerable(tower.handle, false)
        tower:set('单位生命', data.hp)
        tower:set('单位攻击', data.attack)
        tower:set('单位护甲', data.armor)
        tower:set('攻击距离', data.range)
        tower:set('索敌范围', data.range)
        tower:set('攻击间隔', data.interval)
        tower:set('移动速度', 0)
        tower:set('生命', tower:get('生命上限'))
        tower:add_weapon(weapon_name)
        -- 实际护甲由 Lua 计算；隐藏原生血条，仅保留项目自定义血条。
        japi.SetUnitState(tower.handle, jass.ConvertUnitState(0x20), 0)
        japi.SetUnitPressUIVisible(tower.handle, false)
        tower:UI_add_hp_bar()
        start_targeting(tower)
        log.info('创建不死族防御塔', data.row, pos.name, data.hp, data.attack, data.armor)
    end
    return list
end

return towers
