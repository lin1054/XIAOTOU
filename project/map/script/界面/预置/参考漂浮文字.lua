-- 参考 scripts/base/type/TextTag.lua 的 SH/SF/HX/ZB3 动画。
-- 直接用Lua UI文字加载项目字体，避免原生TextTag的客户端字体缓存/皮肤差异。
local FONT = [[resource\fonts.ttf]]
local F = {}
local active, clock = {}, nil
local colors = {
    gold = 'ffffcc00', lumber = 'ff07d200', diamonds = 'ff00d5ff',
    kills = 'ffe854e3', physical = 'ffff8b8b', spell = 'ff5ac3ff',
    pure = 'ffff83e8', cyan = 'ff64ffc8', orange = 'ffff9f38',
    green = 'ff60ff41', mana = 'ff5ea7fa',
}

local function smooth(t) return t < .5 and 4*t*t*t or 1-(-2*t+2)^3/2 end
local function out_quad(t) return 1-(1-t)^2 end
local function out_cubic(t) return 1-(1-t)^3 end

function F.count() return #active end
function F.format(n) return string.format('%.12g', n) end
function F.damage_number(n)
    if n>=100000000 then return tostring(math.floor(n/100000000))..'亿' end
    if n>=10000 then return tostring(math.floor(n/10000))..'万' end
    return tostring(math.floor(n))
end

function F.visible(unit)
    return not unit or not unit.is_visible or unit:is_visible(game.player.self)
end

local function remove(index)
    local item = table.remove(active, index)
    if item.label._id then
        item.label:unbind_world()
        item.label:destroy()
    end
end

local function draw(item)
    local t = math.min(1, item.elapsed/item.duration)
    local x, y, scale = 0, 0, 1
    if item.mode == 'jump' then
        local apex = item.apex
        -- SH 的两段 Quad_EaseOut / Quad_EaseIn；出生坐标固定，目标死亡也播完。
        if t <= apex then
            local q = out_quad(t/apex)
            x, y = item.dx*apex*q, (item.dy*apex+item.height)*q
        else
            local q = ((t-apex)/(1-apex))^2
            x = item.dx*apex+item.dx*(1-apex)*q
            y = item.dy*apex+item.height+(item.dy*(1-apex)-item.height)*q
        end
    elseif item.mode == 'burst' then
        -- ZB3 初始字号 +25，前0.2秒缩到0.242倍，并抵消这段向上速度。
        scale = 1-(1-.242)*math.min(1,item.elapsed/200)
        y = item.speed*math.max(0,item.elapsed-200)/1000
    elseif item.mode == 'reward' then
        y = 120*out_quad(t)
        if t < .3 then scale=1+.5*smooth(t/.3)
        elseif t < .65 then scale=1.5
        else scale=1.5*(1-.2*(t-.65)/.35) end
    elseif item.mode == 'growth' then
        x, y = item.dx*out_cubic(t), (item.dy+item.height)*out_cubic(t)
        scale = .7*(1+(1.7142857142857144-1)*smooth(math.min(1,t/.3)))
    else
        y = item.speed*item.elapsed/1000
    end
    local alpha = t <= item.fade and 255 or math.floor(255*(1-t)/(1-item.fade)+.5)
    local font_size = math.max(1,math.floor(item.size*scale+.5))
    if item.applied_size ~= font_size then
        item.label:set_font_size(font_size,FONT)
        item.applied_size = font_size
    end
    item.label:set_world_position(item.x+x,item.y+y,item.ground+item.z,'center')
    item.label:set_alpha(math.max(0,alpha)/255)
    item.label:update_world_position()
end

function F.show(data)
    if game.hide_jump_text or not data.point then return end
    if data.player and data.player ~= game.player.self then return end
    if not F.visible(data.unit) then return end
    local limit = math.max(1,math.min(90,tonumber(game.config['伤害飘字上限']) or 90))
    -- 所有伤害、收益和提示共用上限，超限淘汰最旧文字。
    while #active >= limit do remove(1) end
    local x,y,z = data.point:get()
    local text = tostring(data.text or ''):gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]','')
    local colored_text='|c'..(colors[data.color] or data.color or 'ffffffff')..text..'|r'
    local size=data.size or 8
    local label=class.text:builder{
        parent=game.float_font_parent,
        w=math.max(160,(utf8.len(text) or #text)*size*4),h=math.max(48,size*6),
        text=colored_text,font_size=size,font_path=FONT,
        align='center',shadow=true,is_show=false,
    }
    if not label or not label._id then return end
    local item = {
        label=label,x=x,y=y,z=data.z or z or 0,
        ground=data.point.getZ and data.point:getZ() or 0,
        text=colored_text,mode=data.mode or 'rise',size=size,
        duration=math.max(1,data.duration or 1000), elapsed=0,
        fade=data.fade or .5, speed=data.speed or 60,
        height=data.height or 150, apex=data.apex or .3, dx=0,dy=0,
    }
    if data.angle and data.angle ~= 90 then
        local radians = data.angle*math.pi/180
        item.dx,item.dy=math.cos(radians)*(data.distance or 100),math.sin(radians)*(data.distance or 100)
    end
    active[#active+1]=item
    draw(item)
    if not clock then
        clock=ui.loop(16,function(timer)
            for i=#active,1,-1 do
                local current=active[i]
                current.elapsed=current.elapsed+timer.interval
                if not current.label._id or current.elapsed>=current.duration then remove(i) else draw(current) end
            end
            if #active==0 then clock=nil;timer:remove() end
        end)
    end
    return item
end

function F.damage(data)
    if data.player1~=game.player.self and data.player2~=game.player.self then return end
    if (data.num or 0)<=.5 then return end
    local pure=data.damage_type=='真实'
    -- 参考项目只显示暴击及真实伤害，普通普攻不显示数字。
    if not data.crit and not pure then return end
    local angle=90
    if data.source and data.target then
        local sx,sy=data.source:get_point():get()
        local tx,ty=data.point:get()
        angle=math.atan(ty-sy,tx-sx)*180/math.pi
    end
    local boss=data.target and data.target.thief_boss
    local size=(data.crit and 12 or 8)*(boss and 1.7 or 1)
    return F.show{unit=data.target,point=data.point,mode='jump',angle=angle,
        text=(data.crit and '暴击' or '')..F.damage_number(data.num),
        color=pure and 'pure' or (data.damage_type=='法术' and 'spell' or 'physical'),
        duration=data.crit and 1000 or 1200,apex=pure and .6 or .3,size=size,height=150,distance=100}
end

function F.status(data)
    return F.show{unit=data.target,player=data.player,point=data.point,mode='burst',
        text=data.text,size=(data.size or 9)+25,color=data.color or 'cyan',
        duration=data.duration or 1000,speed=75,fade=.7}
end

function F.heal(data)
    if data.player1~=game.player.self and data.player2~=game.player.self then return end
    if (data.num or 0)<=0 then return end
    return F.show{unit=data.target,point=data.point,mode='jump',text='+'..F.format(data.num),
        size=7,color=data.atr=='魔法' and 'mana' or 'green',duration=1000,height=100,apex=.4}
end

function F.resource(data)
    local names={['金币']='gold',['黄金']='gold',['木材']='lumber',['钻石']='diamonds',['杀敌']='kills'}
    if (data.num or 0)<=0 or not names[data.resource_type] then return end
    return F.show{unit=data.target,player=data.player1,point=data.point,
        text='+'..F.format(data.num)..(data.crit and '(暴)' or ''),size=data.size or 9,
        color=names[data.resource_type],duration=data.duration or 500,speed=data.crit and 90 or 60}
end

return F
