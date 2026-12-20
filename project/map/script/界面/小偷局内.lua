local C = require('game.map.thief.config')
local R = require('game.map.thief.rules')
local E = require('game.map.thief.effects')
local client = require('ui.client.util')
local server = require('ui.server.util')
local choice_view = require('界面.成长选择')
local upgrade_view = require('界面.强化选择')
local evolution_view = require('界面.英雄进化')
local chest_view = require('界面.宝箱奖励')
local hex_view = require('界面.海克斯选择')
local technology = require('game.map.thief.technology')
local difficulty_view = require('界面.难度选择')
local coop = require('界面.合作成长')
local plan = C.flow.coop
local reduced = false
-- 只改变客户端装饰特效可见性，不改模型、原生句柄、战斗计时或敌方预警。
game.instance:event_path('thief-local-fx')('特效-创建')(function(_,eff,data)
    if reduced and data and data.thief_cosmetic and eff and eff.handle and japi.EXSetEffectVisible then
        japi.EXSetEffectVisible(eff.handle,false)
    end
end)
local function send(action, a, b) client.send_message({ type = '小偷初版', func_name = 'action', params = { action, a, b } },
        false) end
server.register_event('小偷初版',
    { action = function(action, a, b) if game.thief and type(action) == 'string' then game.thief.action(server.player,
                action, a, b) end end })
local function panel(parent, x, y, w, h) return class.panel:builder({ parent = parent, x = x, y = y, w = w, h = h, normal_image =
    [[UI\new\black_alpha.tga]], is_show = true }) end
local function text(parent, x, y, w, h, value, size, align) return class.text:builder({ parent = parent, x = x, y = y, w = w, h =
    h, text = value or '', font_size = size or 15, align = align or 'topleft', shadow = true, is_show = true }) end
local function button(parent, x, y, w, h, value, fn, size) return class.button:builder({ parent = parent, x = x, y = y, w =
    w, h = h, normal_image = [[uicustom\通用按钮6.tga]], is_show = true, has_highlight = true, caption = { type = 'text', x = 4, y = 0, w = w - 8, h = h, font_size = size or 14, align = 'center', text = value }, on_button_clicked =
    fn }) end
local function fmt(n) if n >= 1e8 then return string.format('%.2f亿', n / 1e8) elseif n >= 1e4 then return string.format(
        '%.2f万', n / 1e4) else return string.format('%.2f', n):gsub('%.?0+$', '') end end
local function match_info(s, m)
    local idle = s.mode == 'idle'
    local wave = idle and '挂机模式' or ('第' .. s.wave .. '/' .. C.wave_count .. '波')
    if m.ended or m.phase == 'victory' or m.phase == 'defeat' then return wave, '本局已结束' end
    local remaining, label = s.remaining, '剩余 '
    if idle then remaining, label = C.flow.match.idle_seconds - s.elapsed, '挂机剩余 '
    elseif m.phase == 'preparation' then label = '准备 '
    elseif m.phase == 'wave_gap' then label = '波间准备 '
    elseif m.phase == 'boss_warning' then remaining, label = m.boss_warning or 0, 'BOSS来袭 '
    elseif m.phase == 'boss' then remaining, label = m.boss_left or 0, 'BOSS '
    elseif m.phase == 'treasure' then remaining, label = m.treasure_left, '已通关 · 存档挑战 ' end
    return wave, label .. math.max(0, remaining) .. '秒'
end
local function brief(str)
    local cut = utf8.offset(str, 110); return cut and str:sub(1, cut - 1) .. '…（物品说明可查看完整效果）' or str
end
local root, hud, startup_notice, resource_labels, status, notice, quest_rows, choice, upgrade, evolution_choice, chest_choice, hex_choice, modal, mode, summary, extra
local requested, skill_requested = false, false; local tab, page = nil, 1
local function open(name)
    if name == 'skill_test' then
        tab = nil; requested = false
        game.instance:event_notify('小偷-打开技能测试', game.player.self); return
    end
    requested = false; skill_requested = false; tab = name; page = 1
end
game.instance:event_path('thief-tech-catalog')('小偷-打开科技列表')(function(_,p)
    if p==game.player.self then open('tech') end
end)
game.instance:event_path('thief-v1-choice-ui')('小偷-打开成长选择')(function(_, p) if p == game.player.self and p.thief and p.thief.talent then
        requested = true; skill_requested = false; tab = nil
    end end)
game.instance:event_path('thief-v1-skill-entry-ui')('小偷-打开技能选择')(function(_, p) if p == game.player.self and p.thief and p.thief.talent then
        requested = true; skill_requested = true; tab = nil
    end end)
local function build()
    root = panel(game.ui_base_parent.l10, 0, 0, 1920, 1080); root:set_normal_image('')
    hud = panel(root, 0, 0, 1920, 1080); hud:set_normal_image(''); hud.role='inmatch-hud'
    -- 1920×1080控制台坐标：复用顶部底图的三格资源栏，钻石独占其下方。
    resource_labels = {}
    for i, key in ipairs({ 'gold', 'lumber', 'kills' }) do
        local label = text(hud, 1168 + (i - 1) * 208, 10, 112, 40, '', 14, 'center')
        label.resource_key = key; resource_labels[key] = label
    end
    resource_labels.diamonds = text(hud, 1122, 64, 180, 36, '', 14)
    resource_labels.diamonds.resource_key = 'diamonds'
    status = text(hud, 1450, 130, 445, 270, '', 15); notice = text(hud,
        360, 735, 1060, 65, '', 16)
    local quests = panel(hud, 20, 175, 315, 280); text(quests, 12, 12, 290, 28, '|cffffd878局内任务 · 按顺序引导|r', 18); quest_rows = {}
    for i = 1, 6 do quest_rows[i] = text(quests, 12, 47 + (i - 1) * 29, 290, 28, '', 14) end
    button(quests, 12, 229, 290, 38, '领取全部已完成奖励', function() send('claim') end)
    local nav = panel(hud, 20, 464, 315, 345)
    root.quest_panel,root.navigation=quests,nav
    local buttons = { { 'F7 召箱 '..plan.chest.cost..'金', 'summon' }, { '前往战场', 'battle' }, { 'F2 返回经营区', 'home' }, { 'F5 杂货店', 'select_shop', 'general' }, { '科技商店', 'select_shop', 'tech' }, { '主线商店', 'select_shop', 'main' }, { '进化挑战', 'evolve' }, { '海克斯挑战', 'hex' }, { '宝石吞噬', 'swallow' }, { '自动主线', 'auto' } }
    for i, d in ipairs(buttons) do
        local row = d; local btn = button(nav, 10 + (i - 1) % 2 * 150, 5 + (i - 1) // 2 * 33, 144, 31, row[1],
            function() send(row[2], row[3]) end, row[2] == 'hex' and 9 or nil); if row[2] == 'hex' then root.hex_button =
            btn end
    end
    local cats = { { '科技研究', 'tech' }, { '杀敌商店', 'kills' }, { '神器商店', 'artifact' }, { '资源挑战', 'resource' }, { '当前构筑', 'build' }, { '装备管理', 'bag' }, { '资源流水', 'ledger' }, { '核心与变异','core' }, { '高难远征','expedition' }, { 'F3 局外养成','profile' }, { '精简特效','fx' } }
    if C.can_test(game.player.self.thief) then cats[#cats + 1] = { 'F6 技能测试', 'skill_test' } end
    for i, d in ipairs(cats) do
        local row = d; local btn=button(nav, 10 + (i - 1) % 2 * 150, 171 + (i - 1) // 2 * 28, 144, 26, row[1],
            function(self)
                if row[2] == 'artifact' then send('select_shop', 'artifact')
                elseif row[2]=='fx' then
                    reduced=not reduced
                    root.fx.caption:set_text(reduced and '恢复特效' or '精简特效')
                else open(row[2]) end
            end,13)
        if row[2]=='fx' then root.fx=btn end
    end
    text(hud, 30, 143, 310, 28, 'F 技能  Q 奖励  F4 自动  S 站撸', 12)
    extra = button(hud, 1400, 785, 220, 48, '塑料袋扩展格',
        function()
            local s = game.player.self.thief; if s and s.extra_item then send('use_item', s.extra_item.thief_uid) end
        end); extra:hide()
    choice = choice_view.new(hud, send, function() requested = false; skill_requested = false end)
    upgrade = upgrade_view.new(hud, send)
    -- 隐藏的独立奖励卡首次收到对应奖励才创建；hide不分配控件。
    local function deferred_view(module)
        local view
        return {
            hide=function() if view then view:hide() end end,
            update=function(_,...) if not view then view=module.new(hud,send) end;view:update(...) end,
        }
    end
    evolution_choice = deferred_view(evolution_view)
    chest_choice = deferred_view(chest_view)
    hex_choice = deferred_view(hex_view)
    modal = panel(hud, 438, 155, 990, 545); modal.title = text(modal, 18, 14, 850, 35, '', 20); button(modal, 930, 12,
        42, 32, '×', function() tab = nil end)
    modal.body = text(modal, 20, 57, 940, 424, '', 15); modal.buttons = {}
    for i = 1, 6 do
        local index = i; modal.buttons[i] = button(modal, 18 + (i - 1) % 2 * 480, 62 + (i - 1) // 2 * 132, 465, 124, '',
            function()
                local d = modal.entries and modal.entries[index]; if d and d.link then open(d.link) elseif d and d.action then send(d.action, d.a, d.b) end
            end)
        modal.buttons[i].on_button_mouse_enter=function(self)
            local entry=modal.entries and modal.entries[index]
            if entry and entry.tooltip then
                local d=C.tech[entry.a]
                self:extooltip({title=entry.title or (d and d.name) or '详细说明',tip=entry.tooltip,
                    art=entry.art or (d and d.raw['图标']) or '',sub_title=entry.action=='treasure' and '存档挑战' or '科技研究'},'skill','top')
            end
        end
        modal.buttons[i].on_button_mouse_leave=function(self)self:remove_tooltip()end
    end
    button(modal, 18, 495, 100, 34, '上一页', function() page = math.max(1, page - 1) end); button(modal, 130, 495, 100, 34,
        '下一页', function() page = math.min(modal.pages or 1, page + 1) end)
    modal.refresh = button(modal, 250, 495, 200, 34, '刷新', function() send('kill_refresh_auto') end)
    modal.skill = button(modal, 465, 495, 220, 34, '技能选择（F）', function() send('buy_skill') end)
    modal.view_field = button(modal, 465, 495, 220, 34, '查看草地', function()
        if tab=='field' then tab=nil;send('view_loot') end
    end)
    modal.back = button(modal, 750, 495, 210, 34, '返回',function() if modal.parent_tab then open(modal.parent_tab) end end)
    modal:hide()
    root.treasure_button=button(hud,20,175,315,38,'存档宝藏',function()
        if tab=='treasure' then tab=nil else tab='treasure' end;page=1
    end)
    root.treasure_button:hide()
    root.profile_button=button(hud,20,218,315,38,'加赛养成',function() open('profile') end)
    root.profile_button:hide()
    root.return_battle=button(hud,20,261,315,38,'返回加赛战场',function() send('battle') end)
    root.return_battle:hide()
    startup_notice=text(root,560,430,800,120,'',22,'center');startup_notice:hide()
    mode = difficulty_view.new(root, send)
    summary = panel(hud, 460, 270, 960, 380); summary.title = text(summary, 24, 20, 900, 50, '', 26); summary.body =
    text(summary, 24, 85, 900, 265, '', 18); summary:hide()
end
local function price(delta)
    local parts = {}; for _, r in ipairs({ { 'gold', '黄金' }, { 'lumber', '木材' }, { 'kills', '杀敌' }, { 'diamonds', '钻石' } }) do
        local n = delta[r[1]]; if n and n ~= 0 then parts[#parts + 1] = fmt(-n) .. r[2] end
    end; return #parts > 0 and table.concat(parts, '／') or '免费'
end
local function catalog(s)
    if not tab then
        modal:hide(); return
    end
    modal:show(); modal.refresh:hide(); modal.skill:hide(); modal.body:hide(); modal.entries = {}; local entries = {}; local title =
    tab
    modal.skill.caption:set_text((s.skill_free or 0)>0 and ('技能选择 · 免费'..s.skill_free..'次') or ('技能选择 · '..fmt(R.skill_price(s))..'木材'))
    local title_extra,rows,parent=coop.catalog(s,tab,fmt)
    modal.parent_tab=parent
    if tab=='field' then modal.view_field:show() else modal.view_field:hide() end
    if parent then modal.back:show() else modal.back:hide() end
    if title_extra then
        title=title_extra;entries=rows
    elseif tab == 'treasure' then
        if game.thief.phase~='treasure' or not s.treasure then tab=nil;modal:hide();return end
        title='防守通关 · '..(s.stars or 0)..' 星 · 加赛剩余 '..game.thief.treasure_left..' 秒'
        local treasure=require('game.map.thief.treasure')
        for _,option in ipairs(treasure.options) do
            entries[#entries+1]={action='treasure',a=option.id,title=option.name,tooltip=option.tip,
             text='|cffffd878'..option.name..'|r|n'..option.tip..'|n'..treasure.status(s,option)}
        end
    elseif tab == 'tech' then
        title = '科技 · 累计研究' .. R.tech_count(s) .. '次 · 每次购买一级 · 悬停查看完整效果'
        for _, id in ipairs(technology.order(s)) do
            local info=technology.info(s,id)
            entries[#entries + 1] = { action = 'research', a = id, text = info.catalog, tooltip=info.tip }
        end
        modal.skill:show()
    elseif tab == 'artifact' then
        title = '神器 · 本局持有 · 花费钻石'
        for _, id in ipairs(game.thief.artifact_stock_order or C.artifact_order) do
            local d = C.artifacts[id]; entries[#entries + 1] = { action = 'artifact', a = id, text = d.name ..
            '（持有' .. (s.artifacts[id] or 0) .. '） ' .. d.price .. '钻石\n' .. brief(d.text) }
        end
        entries[#entries + 1] = { action = 'blind_box', text = '神器盲盒 ' ..
        s.blind_bought .. '/' .. C.flow.shops.blind_limit .. '\n' .. R.blind_price(s) .. '钻石\n随机获得未上架、未抽过的一件神器；满栏不收费' }
    elseif tab == 'kills' then
        title = '杀敌商店 · 每轮限购一项 · 免费刷新 ' .. s.kill_refreshes .. '次 · ' .. s.kill_refresh_left .. '秒恢复1次'; modal.refresh:show()
        modal.refresh.caption:set_text(s.kill_refreshes>0 and '免费刷新' or ('刷新 '..C.flow.shops.kill_refresh_cost..'杀敌'))
        for _, id in ipairs(technology.kill_order) do
            local info=technology.info(s,id)
            entries[#entries + 1] = { action = 'research', a = id, text = info.catalog, tooltip=info.tip }
        end
        for i = 1, C.flow.shops.kill_options do
            local id = s.kill_options and s.kill_options[i]; if id then
                local d = C.kill_shop[id]; local n = (s.kill_counts[id] or 0) + 1; local cost = R.kill_price(s, id); entries[#entries + 1] = { action =
                'kill_buy', a = s.kill_token, b = i, text = d.name .. '\n' .. d.text .. '\n' .. fmt(cost) .. '杀敌 · '..(id=='KD07' and '立即获得' or plan.kill_buff_seconds..'秒') }
            end
        end
    elseif tab == 'resource' then
        title = '局内挑战与合作'
        for _, row in ipairs(C.flow.resources) do entries[#entries + 1] = { action =
            'resource', a = row.id, text = row.name .. '\n' .. row.cooldown .. '秒冷却，到时自动出现\n下次出现：' .. math.max(0,math.ceil((s.resource_cooldowns and s.resource_cooldowns[row.id] or row.cooldown)-s.elapsed)) .. '秒；出现后限时60秒击杀' } end
        for _, other in ipairs(game.thief.states) do if other ~= s then entries[#entries + 1] = { action = 'support', a =
                other.id, text = '成为玩家' .. other.id .. '的辅助\n' .. C.flow.support.seconds .. '秒内可选；停止个人刷怪，偷钱输送主C，主C上限+' .. C.flow.support.spawn_bonus .. '。' } end end
    elseif tab == 'ledger' then
        title = '最近12笔资源流水'; modal.body:show(); local lines = {}
        for i = math.max(1, #s.ledger - 11), #s.ledger do
            local d = s.ledger[i]; lines[#lines + 1] = string.format('%02d:%02d %s %+.2f  余额 %.2f · %s', d.time // 60,
                d.time % 60, d.key, d.amount, d.balance, d.reason)
        end
        modal.body:set_text(table.concat(lines, '\n'))
    elseif tab == 'build' then
        title = '当前构筑 · '..(s.class_title or '未合流')
        modal.body:show()
        local names,passives,schools,buffs={},{},{},{}
        for _,id in ipairs(C.skill_order) do if s.skills[id] then
            names[#names+1]=C.skills[id].name..' '..s.skill_levels[id]..(s.mutations[id] and (s.mutations[id]==1 and '·强攻' or '·汲取') or '')
        end end
        for _,id in ipairs(C.auxiliary_order) do if s.auxiliary[id] then passives[#passives+1]=C.auxiliary[id].name..' '..s.auxiliary[id] end end
        for i,d in ipairs(plan.schools) do if s.resonance[i] then schools[#schools+1]=d.name end end
        for _,d in ipairs(s.buffs) do buffs[#buffs+1]=d.name..' '..math.max(0,d.expires-s.elapsed)..'秒' end
        local attributes={}
        for i,d in ipairs({{'力量','strength'},{'敏捷','agility'},{'智力','intelligence'}}) do
            attributes[i]=d[1]..' '..fmt(s.white or C.hero.attribute)..' |cff7feb89+'..fmt(s.green and s.green[d[2]] or 0)..'|r'
        end
        local damage=s.damage_by_type
        local lines={
            '核心  '..(s.core and plan.cores[s.core].name or '请在「核心与变异」中选择')..'    共鸣  '..table.concat(schools,' / '),
            '主动  '..#names..'/'..C.flow.growth.skill_limit..'    '..table.concat(names,' / '),
            '被动  '..#passives..'/'..s.auxiliary_limit..'    '..table.concat(passives,' / '),
            '符文  '..table.concat(C.sorted(s.hexes),' / '),
            '转职  '..#s.evolutions..'/'..#C.challenge.evolution_units..'    '..(s.conversion or '原始伤害类型'),
            '限时强化  '..table.concat(buffs,' / '),
            '',table.concat(attributes,'      '),
            '累计伤害  '..fmt(s.damage_total)..'    物理 '..fmt(damage['物理'] or 0)..'    法术 '..fmt(damage['法术'] or 0)..'    真实 '..fmt(damage['真实'] or 0),
            '战利品 '..(s.trophies or 0)..'    远征币 '..s.shards..'    神器成长总加成 '..(s.artifact_bonus or 0)..'%',
            '主装吞噬 '..s.swallowed..'/'..C.challenge.swallow_limit..'    伐木经验 '..fmt(s.chest_xp)..'/'..s.chest_need
        }
        modal.body:set_text(table.concat(lines,'\n'));modal.skill:show()
    end
    modal.pages = math.max(1, math.ceil(#entries / 6)); page = math.min(page, modal.pages); modal.title:set_text(title ..
    '  ' .. page .. '/' .. modal.pages)
    for i, btn in ipairs(modal.buttons) do
        local d = entries[(page - 1) * 6 + i]; modal.entries[i] = d; if d then
            btn.caption:set_text(d.text); btn:show()
        else btn:hide() end
    end
end
game.instance:event_path('thief-archive-catalog')('小偷-打开存档宝藏')(function(_,player)
    if player==game.player.self then tab='treasure';page=1 end
end)
game.instance:event_path('thief-archive-enter')('小偷-开始存档挑战')(function(_,player)
    if player==game.player.self then tab=nil end
end)
local function update()
    if not root then return end; local s = game.player.self.thief; if not s then
        root:hide(); return
    end; root:show()
    local m = game.thief
    if m.phase=='treasure' then
        if not root.archive_phase then tab='treasure';page=1;requested=false;skill_requested=false end
        root.archive_phase=true;root.quest_panel:hide();root.navigation:hide();root.treasure_button:show();root.profile_button:show();root.return_battle:show()
    else
        root.archive_phase=false;root.quest_panel:show();root.navigation:show();root.treasure_button:hide();root.profile_button:hide();root.return_battle:hide()
    end
    mode:update(s,m)
    -- 模式和天赋阶段没有英雄；只保留开局面板，不访问英雄或展示局内操作。
    if not s.hero or m.phase=='mode' or m.phase=='talent' then
        hud:hide();tab=nil;requested=false;skill_requested=false
        choice:hide();upgrade:hide();evolution_choice:hide();chest_choice:hide();hex_choice:hide();modal:hide();summary:hide()
        if m.phase=='talent' and s.talent then
            startup_notice:set_text(m.startup_error and ('|cffff7979'..(s.notice or '开局初始化失败，请重新开始本局')..'|r') or '|cffffd878天赋已选定|r|n等待其他玩家完成选择后创建英雄…')
            startup_notice:show()
        else startup_notice:hide() end
        return
    end
    hud:show();startup_notice:hide()
    resource_labels.gold:set_text('|cffffd878' .. fmt(s.gold) .. '|r')
    resource_labels.lumber:set_text('|cff7feb89' .. fmt(s.lumber) .. '|r')
    resource_labels.kills:set_text(fmt(s.kills))
    resource_labels.diamonds:set_text('|cff9ecfff钻石 ' .. fmt(s.diamonds) .. '|r')
    if s.hex_completed < #C.hex_cost then root.hex_button.caption:set_text((plan.trials[s.hex_completed+1].name..'试炼 ') ..
        (s.hex_completed + 1) .. '/' .. #C.hex_cost .. '|n' .. C.hex_cost[s.hex_completed + 1] .. '钻 / ' .. C.challenge.seconds .. '秒') else root.hex_button.caption
            :set_text('符文已完成' .. #C.hex_cost .. '阶') end
    local boss_count = 0; for _, u in ipairs(m.stage_bosses or {}) do if not u.removed and u:is_alive() then boss_count =
            boss_count + 1 end end
    local boss = m.boss_left and ('\nBOSS剩余 ' .. m.boss_left .. '秒，全队存活 ' .. boss_count .. '个') or ''
    local base = m.base and ('\n基地 ' .. fmt(m.base:get('生命')) .. '/' .. fmt(m.base:get('生命上限'))) or ''
    local wave_label, clock_text = match_info(s, m)
    status:set_text('难度 ' ..
    s.difficulty ..
    ' · ' ..
    (s.mode == 'idle' and '挂机模式 · 不推进波次' or ('普通 ' .. wave_label)) ..
    '\n' .. clock_text .. '  ' ..
    (s.elapsed // 60) ..
    ':' ..
    string.format('%02d', s.elapsed % 60) ..
    '\n主线 ' ..
    s.main_completed ..
    '/' .. C.main_count .. ' 阶段 ' ..
    s.main_stage ..
    '/' .. C.main_stages .. '\n进化 ' ..
    #s.evolutions ..
    '/' .. #C.challenge.evolution_units .. ' 符文 ' ..
    s.hex_completed ..
    '/' .. #C.hex_cost .. '\n击杀 ' ..
    s.actual_kills ..
    ' 死亡 ' ..
    s.deaths .. ' 追兵 ' .. #s.enemies .. base ..
    boss .. (s.phase_two and ('\n第二阶段 · 远征 '..s.expedition..'/'..plan.expedition.stages..' · 远征币 '..s.shards) or '') ..
    (s.night and '  |cff9ecfff黑夜|r' or '') ..
    (s.sandbox and '\n|cffff7979测试局 · 永久奖励关闭|r' or '') ..
    (s.profile and s.profile.mode=='session' and '\n等待云记录 · 养成仅本局暂存' or '') ..
    (s.archive and s.archive.save_failed and '\n|cffff7979存档写入未确认|r' or '') ..
    '\nF4自动 ' .. (s.auto and '开' or '关') .. '  站撸 ' .. (s.stand and '开' or '关'))
    local top = UI['游戏界面'] and UI['游戏界面']['上控制台']; if top then
        -- 旧属性面板仍会刷新这两项，隐藏其显示以免与局内余额重叠。
        top['金币面板']['数量文本']:hide(); top['木头面板']['数量文本']:hide()
        top['关卡信息']['波数文本']:set_text(wave_label)
        top['关卡信息']['倒计时文本']:set_text(clock_text)
    end
    local visible = {}; for _, d in ipairs(C.quests) do if not s.quests[d.id].claimed then visible[#visible + 1] = d end end
    for i, label in ipairs(quest_rows) do
        local d = visible[i]; if d then
            local q = s.quests[d.id]; label:set_text((q.progress >= d.goal and '|cff7feb89可领 ' or '|cffffffff') ..
            d.name .. ' ' .. math.min(q.progress, d.goal) .. '/' .. d.goal .. '|r')
        else label:set_text(i == 1 and '全部引导任务已完成' or '') end
    end
    local challenge = s.special and ((({hex='符文试炼',evolution='转职',swallow='吞噬',expedition='远征'})[s.special.kind] or '') .. ' ' .. s.special.left .. '秒') or
    s.challenge == 'running' and ('主线限时 ' .. s.challenge_left .. '秒') or ''
    notice:set_text((s.revive_left and not s.hero:is_alive() and '复活 ' .. s.revive_left .. '秒 · ' or '') ..
    challenge .. '\n' .. (s.notice or ''))
    if s.extra_item and not s.extra_item.removed and R.active(s) then
        extra:show(); extra.caption:set_text(s.extra_item.title .. '\n点击使用')
    else extra:hide() end
    local q = skill_requested and R.skill_offer(s) or R.growth_offer(s)
    if skill_requested and not R.skill_offer(s) then q=nil end
    if not q then requested = false; skill_requested = false end
    local evolution_offer = R.kind_offer(s,'evolution')
    local chest_offer = R.chest_offer(s)
    local hex_offer = R.kind_offer(s,'hex')
    local independent = m.phase~='treasure' and R.active(s) and s.talent and m.phase ~= 'mode' and (evolution_offer or hex_offer or chest_offer)
    if independent then
        tab=nil
        if evolution_offer then evolution_choice:update(s,evolution_offer);hex_choice:hide();chest_choice:hide()
        elseif hex_offer then evolution_choice:hide();hex_choice:update(s,hex_offer);chest_choice:hide()
        else evolution_choice:hide();hex_choice:hide();chest_choice:update(s,chest_offer) end
    else evolution_choice:hide();hex_choice:hide();chest_choice:hide() end
    if m.phase~='treasure' and q and q.kind~='evolution' and q.kind~='hex' and q.kind~='chest' and q.kind~='reward_chest' and requested and not independent and R.active(s) then
        choice:update(s, q)
    else
        choice:hide()
    end
    if not requested and not independent and not tab and m.phase ~= 'mode' and m.phase ~= 'treasure' then upgrade:update(s) else upgrade:hide() end
    catalog(s)
    if not R.active(s) then
        summary:show(); summary.title:set_text(s.status == 'victory' and (s.mode=='idle' and '挂机结束' or '|cff7feb89防守通关 · '..(s.stars or 0)..' 星|r') or '|cffff7979本局挑战结束|r')
        summary.body:set_text(s.result ..
        '\n\n用时 ' ..
        (s.elapsed // 60) ..
        '分' ..
        (s.elapsed % 60) ..
        '秒 · 波次 ' ..
        s.wave ..
        '/' .. C.wave_count .. '\n主线 ' ..
        s.main_completed ..
        '/' .. C.main_count .. ' · 进化 ' ..
        #s.evolutions ..
        '/' .. #C.challenge.evolution_units .. '\n击杀 ' ..
        s.actual_kills ..
        ' · 死亡 ' .. s.deaths .. (s.cleared and s.archive and ('\n历史通关 '..s.archive.wins..' 次'..(s.archive.save_failed and '（本地写入未确认）' or '')) or '') .. '\n累计黄金 ' .. fmt(s.totals.gold and s.totals.gold.earned or 0) .. '\n累计伤害 '..fmt(s.damage_total)..' · 养成币余额 '..require('game.map.thief.progression').get(s,'coins'))
    else
        summary:hide()
    end
end
local held = {}
ui.register_event({
    on_key_down = function(key)
        if key ~= KEY.Q and key ~= KEY.F2 and key ~= KEY.F4 and key ~= KEY.F5 and key ~= KEY.F7 and key ~= KEY.F3 and key ~= KEY.S then return end; if held[key] then return true end; held[key] = true
        if japi.GetChatState() or not japi.IsWindowActive() or not game.player.self.thief then return end
        if not game.player.self.thief.hero or not game.thief or game.thief.phase=='mode' or game.thief.phase=='talent' then return true end
        if key==KEY.F3 then open('profile')
        elseif key==KEY.F7 then if game.thief.phase~='treasure' then send('summon') end
        elseif key == KEY.Q then game.instance:event_notify('小偷-打开成长选择',game.player.self)
        elseif key == KEY.F4 then send('auto') elseif key == KEY.S then send('stand') elseif key == KEY.F2 then send('home') else
            send('select_shop', 'general') end; return true
    end,
    on_key_up = function(key) held[key] = nil end
})
game.wait(0, function()
    build(); update(); ui.loop(250, update)
end)
return { update = update }
