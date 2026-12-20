local mt = game.skill['三连溅射']

function mt:on_add()
    local skill = self
    local hero = skill.owner
    skill.attack_count = 0

    skill.attack_event = hero:event_path("script\\data\\skill\\英雄\\普攻溅射.lua:6")("单位-造成伤害")(function(_, damage)
        if damage.source ~= hero or not damage:is_common_attack() then
            return
        end

        skill.attack_count = skill.attack_count + 1
        if skill.attack_count < 3 then
            return
        end
        skill.attack_count = 0

        local target = damage.target
        if not target or not target:is_alive() or not hero:is_enemy(target) then
            return
        end

        local splash_damage = hero:get("攻击") * (skill.damage_rate or 100) / 100
        local center = target:get_point()
        game.effect_ex({
            point = center,
            model = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapCaster.mdl",
            size = 1.2,
            time = 0.8,
        })

        for _, enemy in game.selector():in_range(center, skill.area or 500):is_enemy(hero):is_not(target):ipairs() do
            enemy:damage({
                source = hero,
                damage = splash_damage,
                damage_type = hero:get_attack_type(),
                skill = skill,
                aoe = true,
            })
        end
    end)
end

function mt:on_remove()
    if self.attack_event then
        self.attack_event:remove()
        self.attack_event = nil
    end
    self.attack_count = 0
end
