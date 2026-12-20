-- Temporary engine smoke test. Executed only by a temporary local hero_init hook.
game.wait(1200, function()
    local hero, tower = game.player[1].hero, game.undead_towers[1]
    assert(hero and tower, 'COMBAT_SMOKE missing scene')
    log.info('COMBAT_SMOKE BEGIN', jass.GetPlayerController(game.player[6].handle),
        hero:get('攻击'), hero:get('生命上限'), tower:get('生命'))
    log.info('COMBAT_SMOKE WEAPON', japi.GetUnitState(tower.handle, jass.ConvertUnitState(0x10)),
        japi.GetUnitState(tower.handle, jass.ConvertUnitState(0x11)),
        japi.GetUnitState(tower.handle, jass.ConvertUnitState(0x12)))
    local native_hits = 0
    local hook = game.instance:event_path('runtime-combat-smoke')('游戏-即将处理伤害')(function(_, source, target)
        native_hits = native_hits + 1
        log.info('COMBAT_SMOKE NATIVE_ATTACK', source:get_name(), target:get_name(), japi.EXGetEventDamageData(2))
    end)
    hero:add_restriction('缴械')
    hero:issue_order('stop')
    jass.SetUnitX(hero.handle, 2204); jass.SetUnitY(hero.handle, 432)
    local hp = hero:get('生命')
    game.wait(6500, function()
        log.info('COMBAT_SMOKE TOWER_RESULT', hp, hero:get('生命'), native_hits,
            tower:getOrder(), tower:get_current_attack_target())
        local tower_ok = hero:get('生命') < hp
        hero:remove_restriction('缴械')
        jass.SetUnitX(hero.handle, 2560); jass.SetUnitY(hero.handle, 432)
        hero:issue_order('attack', tower)
        game.wait(4500, function()
            log.info('COMBAT_SMOKE HERO_RESULT', tower:is_alive(), tower:get('生命'), native_hits)
            local hero_ok = not tower:is_alive()
            hook:remove()
            hero:issue_order('stop')
            jass.SetUnitX(hero.handle, 0); jass.SetUnitY(hero.handle, 0)
            hero:set('生命', hero:get('生命上限'))
            log.info('COMBAT_SMOKE END', tower_ok, hero_ok)
        end)
    end)
end)
