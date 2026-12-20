-- 参考“属性系统.lua/zjhj_pf”：金色上浮，后半程淡出，不合并不同次攻击。
local float = require '界面.预置.参考漂浮文字'
local message = require 'jass.message'
game.instance:event_path('thief-steal-float')('小偷-偷钱飘字')(function(_,data)
    local unit=data.unit
    if data.player~=game.player.self or not unit or unit.removed then return end
    if type(data.amount)~='number' or data.amount<=0 then return end
    local height=message.unit_overhead(unit.handle)*unit:get_real_size()+unit:get_high()
    float.show{player=data.player,unit=unit,point=unit:get_point(),z=height,
        text='+'..float.format(data.amount)..(data.crit and '(暴)' or ''),color='gold',
        size=data.skill and 8.5 or 11,duration=data.skill and 1000 or 2000,
        speed=data.crit and 90 or 60}
end)
