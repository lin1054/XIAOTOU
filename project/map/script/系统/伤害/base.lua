local function is_element_weak(element1,element2)
    if element1 == "火" and element2 == "水" then
        return true
    end
    if element1 == "土" and element2 == "木" then
        return true
    end
    if element1 == "金" and element2 == "火" then
        return true
    end
    if element1 == "水" and element2 == "土" then
        return true
    end
    if element1 == "木" and element2 == "金" then
        return true
    end
    return false
end
local function dodged(event,data,u,m)
    if data['闪避'] > 0 then
        if game.rnd.damage(0, data['命中']) < (data['闪避']) then
            game.instance:event_notify("UI飘字", {
                type = "上浮文本",
                text = "闪避",
                point = m:get_point(),
                target = m,
                player = m:get_controller() == game.player.self and game.player.self or u:get_controller(),
                color = 'cyan',
                size = 9
            })
            if not m:event_dispatch("单位-触发闪避", event, data) then
                return true
            end
        end
    end
    return false
end

local function modifier(unit,key)
    return (tonumber(unit.thief_record and unit.thief_record[key]) or 0)
         + (tonumber(unit.thief_difficulty and unit.thief_difficulty[key]) or 0)
end
local function remaining_bonus(unit,key)
    return 1-math.max(0,math.min(95,modifier(unit,key)))/100
end
function CalcDamage(event)
    local u = event.source
    local m = event.target
    local data = {
        ['基础伤害'] = event.damage, --受到的基础伤害
        ['类型'] = event.damage_type, --伤害的类型 物理或技能
        ['伤害类型'] = event.attack_type, --攻击的类型 物理或法术
        ['元素'] = event.element, --元素类型 火冰电圣邪
        ['debuff'] = event.debuff_atr, --debuff的类型
        ['护甲'] = m:get("护甲")/100,
        ['魔抗'] = m:get("魔抗")/100,
        ['物理增幅'] = u:get("物理增幅")/100,
        ['法术增幅'] = u:get("法术增幅")/100,
        ['护甲穿透'] = u:get("护甲穿透")/100,
        ['法术穿透'] = u:get("法术穿透")/100,
        ['暴击几率'] = u:get("暴击几率")/100,
        ['暴击伤害'] = u:get("暴击伤害")/100,
        ['伤害减免'] = m:get("伤害减免")/100,
        ['最终增伤'] = u:get("最终增伤")/100,
        ['最终免伤'] = m:get("最终免伤")/100,
        ['伤害增幅'] = u:get("伤害增幅")/100,
        ['闪避'] = m:get("闪避几率"),
        ['命中'] = u:get("命中几率"),
        ['暴击'] = u:get('暴击几率'),
        ['最终异常增幅'] = 1,
        ['增幅'] = 1,
        ['防御'] = 1,
        ['异常增幅'] = 1,
        ['最终暴击伤害'] = 1,
        ['元素强化'] = 0,
        ['伤害易伤'] = m:get("伤害易伤")/100,
        ['暴击伤害减免'] = m:get("暴击伤害减免")/100,
        ['受到暴击伤害'] = m:get("受到暴击伤害")/100,
        ['暴击伤害抗性'] = m:get("暴击伤害抗性")/100,
    }
    if event.skill then
        if event.skill.buff then
            event.skill = false
        end
    end
    if data['类型'] =="技能" then
        data['类型'] = '法术'
    end
    m:event_notify("单位-即将受到伤害", event, data)
    u:event_notify("单位-即将造成伤害", event, data)
    local plan_hit = u.thief_record or m.thief_record
    if plan_hit then
        if (event:is_common_attack() or event.thief_tag=='multi') and data['类型']~='真实' and dodged(event,data,u,m) then return 0 end
        for _,kind in ipairs({'物理','法术'}) do
            local key=kind..'增幅'
            if data[key]>0 then data[key]=data[key]*remaining_bonus(m,kind..'伤害减免ex') end
        end
        if data['最终增伤']>0 then data['最终增伤']=data['最终增伤']*remaining_bonus(m,'最终伤害减免ex') end
    end
    --计算护甲穿透对伤害的增加
    data['伤害'] = data['基础伤害']
    if data['debuff'] then
        data['异常增幅'] = u:get(data['debuff'].."增幅")
    end
    if data['类型'] == "物理" then
        data['增幅'] = (1 + data['物理增幅'])
        data['防御'] = (1 - data['护甲'] * (1 - data['护甲穿透']))
    elseif data['类型'] == "法术" then
        data['增幅'] = (1 + data['法术增幅'])
        data['防御'] = (1 - data['魔抗'] * (1 - data['法术穿透']))
    elseif data['类型'] == "异常" then
        data['暴击'] = 0
        data['最终异常增幅'] = (1 + data['异常增幅'])
        data['增幅'] = (1 + data['法术增幅'])
        data['防御'] = (1 - data['魔抗'] * (1 - data['法术穿透']))
    end
    if data['元素'] then
        data['元素强化'] = u:get(data['元素'] .. "强化")
    end
    
    --计算属性增伤
    if data['元素'] then
        data['属性强化'] = data['属性强化'] + u:get(data['元素'].."属性增伤")
        data['抗性'] = data['抗性'] - u:get(data['元素'].."属性抗性")
    end
    --暴击伤害 增伤 抗性 最终增伤 最终免伤
    if game.rnd.damage(0, 100) < data['暴击'] then
        data['最终暴击伤害'] = ((1 + data['受到暴击伤害']) + data['暴击伤害']- data['暴击伤害减免']- data['暴击伤害抗性'])
        event.crit_flag = true
        u:event_notify("单位-触发暴击", event, data)
    end
    data['最终增伤'] = data['最终增伤'] +  data['伤害易伤']
    data['伤害'] = data['伤害'] * data['防御'] * (1 - data['伤害减免']) * data['增幅'] * (1 + data['伤害增幅']) * data['最终暴击伤害'] *
    (1 + data['元素强化']) * (1 + data['最终增伤']) * data['最终异常增幅']
    data['伤害'] = data['伤害'] * (1 - data['最终免伤'])
    if not plan_hit and data['类型']=='物理' and dodged(event,data,u,m) then return 0 end
    if plan_hit then
        data['伤害']=data['伤害']*(1+modifier(u,'最终伤害ex')/100)
        data['伤害']=data['伤害']*(1+(data['额外承伤'] or 0))
    end
    -- 固伤在护甲、暴击、增幅后加入；闪避和明确取消的零伤害不附加。
    if data['基础伤害'] > 0 then
        data['伤害'] = data['伤害'] + (data['固定附伤'] or 0)
        if plan_hit and data['类型']~='真实' then
            data['伤害']=math.max(0,data['伤害']-math.max(0,modifier(m,'固定减伤')))
            if event.thief_secondary then data['伤害']=data['伤害']*remaining_bonus(m,'附加伤害减免ex') end
        end
    end
    if data['类型'] ~="破灭" and m:get("护盾")>0 then
        if m:has_buff("土护盾") then
            data['护盾元素'] = '土'
        elseif m:has_buff("金护盾") then
            data['护盾元素'] = '金'
        elseif m:has_buff("水护盾") then
            data['护盾元素'] = '水'
        elseif m:has_buff("火护盾") then
            data['护盾元素'] = '火'
        elseif m:has_buff("木护盾") then
            data['护盾元素'] = '木'
        end
        if data['护盾元素'] and is_element_weak(data['元素'],data['护盾元素']) then
            data['伤害'] = data['伤害'] * 0.5
        end
        m:add("护盾",-data['伤害'])
        if m:get("护盾")>=data['伤害']  then
            data['伤害'] = 0
        else
            data['伤害'] = data['伤害']-m:get("护盾")
        end
       if m:get("护盾")<=0 then
        m:set("护盾",0)
        m:set("护盾上限",0)
        m:remove_buff("土护盾")
        m:remove_buff("金护盾")
        m:remove_buff("水护盾")
        m:remove_buff("火护盾")
        m:remove_buff("木护盾")
       end
    end
    data['溅射伤害'] = math.max(u:get("物理溅射"),u:get("法术溅射"))
    if event:is_common_attack() then
        if data['溅射伤害'] > 0 then
            for key, value in game.selector():in_range(m:get_point(), 256):is_enemy(u):is_not(m):ipairs() do
                value:damage({
                    target = value,
                    source = u,
                    damage = data['伤害'] * ((data['溅射伤害'] / 100)),
                    damage_type =
                    data['伤害类型'],
                    skill = false
                })
            end
        end
    end
    if data['伤害']<=0 then
        return 0
    end
    m:event_notify("单位-受到伤害", event, data)
    u:event_notify("单位-造成伤害", event, data)
    m:event_notify("单位-伤害最终结算", event, data)
    return data['伤害']
end

game.instance:event_path("系统\\时装\\base.lua:494")("单位-造成伤害")(function(trg, event)
     local hero = event.source
     local target = event.target
     if event:is_common_attack() or event.ray_arrow_count then
        local max = hero:get("折射次数")
        if max >0 then
            event.target_group = event.target_group or {}
            local u = game.selector():in_range(target:get_point(),256):is_enemy(hero):is_not(target):add_filter(function (me)
                return not event.target_group[me]
            end):first()
            if u then
                event.ray_arrow_count = (event.ray_arrow_count or 0) + 1
                event.target_group[u] = true
                local data = {
                    source = hero,
                    target = u,
                    start = target:get_point(),
                    attack = true,
                    common_attack = false,
                    damage = hero:get("攻击"),
                    skill = false,
                    damage_type = hero:get_attack_type(),
                    weapon = hero:get_weapon(),
                    ray_arrow_count = event.ray_arrow_count,
                    target_group = event.target_group,
                }
                data.attack_hit_time = game.clock()
                hero:range_attack_start(data)
            end
            
            
        end
     end
    
end)
game.instance:event_path("系统\\时装\\base.lua:494")("单位-攻击抬手")(function(trg, event)
    local hero = event.source
    local target = event.target
    local c= 0
    do
        local max = hero:get("分裂数量")
        if max > 0 then
            for index, u in game.selector():in_range(target:get_point(),256):is_enemy(hero):is_not(target):ipairs() do
                c=c+1
                local data = {
                    source = hero,
                    target = u,
                    attack = true,
                    common_attack = false,
                    damage = hero:get("攻击"),
                    skill = false,
                    damage_type = hero:get_attack_type(),
                    weapon = hero:get_weapon(),
                    is_spilt = true,
                }
                data.attack_hit_time = game.clock()
                hero:range_attack_start(data)
                if c==max then
                    break
                end
            end
        end
    end
    
    
end)
