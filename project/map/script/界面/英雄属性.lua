-- 本地只读面板：单位属性读实时值，局内派生属性读当前结算状态。
local V = {}
local root, title, columns
local build
local opened, held = false, false
local FONT = [[resource\fonts.ttf]]
local function number(n)
    n=tonumber(n) or 0
    if math.abs(n)>=1e8 then return string.format('%.2f亿',n/1e8) end
    if math.abs(n)>=1e4 then return string.format('%.2f万',n/1e4) end
    return string.format('%.2f',n):gsub('%.?0+$','')
end
function V.snapshot(hero, state)
    local stats = state and state.stats or {}
    local equipment = state and state.equipment or {}
    local function split(name)
        return name .. '：|cffffffff'..number(hero:get('单位'..name))..' |cff7feb89+'..number(hero:get('额外'..name))..'|r|r'
    end
    local function attr(key) return hero:get(key) or 0 end
    local function stat(key) return stats[key] or 0 end
    local function row(name, value, suffix) return name .. '：|cffffffff' .. number(value) .. (suffix or '') .. '|r' end
    local function percent(name,key) return row(name,stat(key),'%') end
    return {
        {'核心属性',row('攻击间隔',attr('攻击间隔'),'秒'),
            row('多重数量',1+stat('multishot_bonus')),
            row('攻击速度',attr('攻击速度'),'%'),row('攻击范围',attr('攻击距离')),
            row('技能极速',equipment.haste or stat('haste'),'%'),row('移动速度',attr('移速')),split('力量'),split('敏捷'),split('智力')},
        {'伤害属性',row('暴击几率',attr('暴击几率'),'%'),row('连击概率',stat('combo'),'%'),
            row('暴击伤害',attr('暴击伤害'),'%'),row('最终伤害',stat('final')+attr('最终增伤'),'%'),
            row('物理固伤',attr('固定物伤')),row('物理伤害',stat('physical')+attr('物理增幅'),'%'),
            row('法术固伤',attr('固定法伤')),row('法术伤害',stat('spell')+attr('法术增幅'),'%')},
        {'生存属性',row('回血',attr('生命恢复速度'),'/秒'),row('闪避几率',attr('闪避几率'),'%'),
            row('生命恢复',(equipment.regen or stat('regen_percent')/100)*100,'%'),row('伤害减免',attr('伤害减免'),'%')},
        {'资源属性',row('偷钱',equipment.steal or 1+stat('steal')),
            row('农民移速',(160+(game.thief and game.thief.config.hero.worker_move_bonus or 0))*(1+(state and state.worker_speed_bonus or 0)/100)),
            percent('偷钱效率','efficiency'),row('携带木材',state and state.cargo or 0),
            row('每秒黄金',stat('income')*(1+stat('income_percent')/100)),row('每秒木材',stat('lumber_income'))},
        {'加成属性',percent('攻击加成','attack_percent'),row('力量加成',stat('strength_percent')+stat('attributes_percent'),'%'),
            percent('生命加成','hp_percent'),row('敏捷加成',stat('agility_percent')+stat('attributes_percent'),'%'),
            percent('回血加成','regen_bonus'),row('智力加成',stat('intelligence_percent')+stat('attributes_percent'),'%'),
            percent('护甲加成','armor_percent'),percent('物理固伤加成','physical_flat_percent'),
            percent('法术固伤加成','spell_flat_percent')},
        {'Ex属性（最终加成）',percent('物理伤害ex','physical_ex'),percent('法术伤害ex','spell_ex'),
            row('物理固伤ex',stat('physical_flat_ex')+stat('physical_flat_final'),'%'),
            row('法术固伤ex',stat('spell_flat_ex')+stat('spell_flat_final'),'%'),
            percent('回血加成ex','regen_ex'),percent('护甲加成ex','armor_ex')},
    }
end
local function label(parent, x, y, w, h, text, size, align)
    return class.text:builder{parent=parent,x=x,y=y,w=w,h=h,text=text,font_size=size or 14,
        font_path=FONT,align=align or 'left',shadow=true,is_show=true}
end
function V.close()
    opened=false
    if root then root:hide() end
end
function V.update()
    if not root then return end
    if not japi.IsWindowActive() then held=false;V.close();return end
    local player=game.player.self
    local hero=player and player.hero
    if not opened or not hero or hero.removed then V.close();return end
    title:set_text('|cfff1dfad' .. hero:get_xls_name() .. '|r  |cff929ba5Lv.' .. hero:get_level() .. '|r')
    local data=V.snapshot(hero, player.thief)
    for i, group in ipairs(data) do
        for j=2,#group do
            local name,value=group[j]:match('^(.-)：|cffffffff(.-)|r$')
            local row=columns[i].rows[j-1]
            local muted=value=='0' or value=='0%' or value=='0/秒'
            row.name:set_text('|cffb5bbc2'..name:gsub('ex$',' Ex')..'|r')
            local color=muted and '|cff69747f' or (name:find('固伤',1,true) and '|cff78d6cd' or '|cfff0eee8')
            row.value:set_text(color..value..'|r')
        end
    end
    root:show()
end
function V.toggle()
    if not game.player.self or not game.player.self.hero then return end
    if not root then build() end
    opened=not opened;V.update()
end
ui.register_event{
    on_key_down=function(key)
        if japi.GetChatState() or not japi.IsWindowActive() then return end
        if key==KEY.ESC and opened then V.close();return true end
        if key~=KEY.TAB then return end
        if held then return true end
        held=true;V.toggle();return true
    end,
    on_key_up=function(key) if key==KEY.TAB then held=false end end,
}
local function surface(parent,x,y,w,h,texture)
    return class.panel:builder{parent=parent,x=x,y=y,w=w,h=h,
        normal_image='UI\\thief\\attributes-'..texture..'.tga',is_show=true}
end
build=function()
    -- Left navigation ends at x=350; right status begins around x=1400.
    -- Explicit priority also prevents the later-created HUD from covering this window.
    root=class.button:builder{parent=game.ui_base_parent.l10,x=430,y=100,w=940,h=640,level=30,
        role='hero-attributes',normal_image=[[UI\thief\attributes-body.tga]],is_show=false,message_stop=true,
        on_button_clicked=function() end}
    root:set_level(30)
    surface(root,1,1,938,62,'header')
    surface(root,0,0,940,1,'rule');surface(root,0,639,940,1,'rule')
    surface(root,0,0,1,640,'rule');surface(root,939,0,1,640,'rule')
    label(root,24,12,200,22,'|cffbda36bHERO  /  英雄属性|r',10)
    title=label(root,24,34,540,26,'',17)
    label(root,664,24,200,24,'|cff89949fTAB / ESC  收起|r',10,'right')
    class.button:builder{parent=root,x=880,y=18,w=36,h=30,message_stop=true,is_show=true,
        normal_image=[[UI\thief\attributes-card.tga]],hover_image=[[UI\thief\attributes-header.tga]],on_button_clicked=V.close,
        caption={type='text',x=0,y=0,w=36,h=30,text='|cffd9c99e×|r',font_size=16,font_path=FONT,align='center'}}
    columns={}
    local sizes={9,8,4,6,9,6}
    local names={'核心属性','伤害属性','生存属性','资源属性','属性加成','Ex · 最终加成'}
    for i,count in ipairs(sizes) do
        local x=24+(i-1)%3*302
        local y=72+math.floor((i-1)/3)*262
        local card=surface(root,x,y,288,250,'card')
        columns[i]={rows={}}
        label(card,14,10,185,26,'|cffdcc58f'..names[i]..'|r',13)
        label(card,212,10,62,26,'|cff626e7a0'..i..'|r',10,'right')
        for j=1,count do
            local top=44+(j-1)*22
            if j%2==1 then surface(card,8,top,272,22,'row') end
            columns[i].rows[j]={
                name=label(card,16,top,158,22,'',10),
                value=label(card,174,top,98,22,'',10,'right'),
            }
        end
    end
    label(root,24,600,700,24,'|cff89949f固伤在减伤与暴击结算后附加，仅受自身加成影响。|r',10)
    label(root,762,600,154,24,'|cff78a99f实时属性|r',10,'right')
    ui.loop(250,V.update)
end
return V
