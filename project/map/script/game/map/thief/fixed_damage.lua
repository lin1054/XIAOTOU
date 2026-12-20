local M={}
-- 参考 Unit_SXXT_shuaxingbfb：白字参与普通/Ex加成，独立绿字直接相加。
function M.total(stats,key)
    local base=stats[key..'_flat'] or 0
    local bonus=base>=0 and base*(stats[key..'_flat_percent'] or 0)/100 or 0
    local ex=math.max(0,(base+bonus)*((stats[key..'_flat_ex'] or 0)+(stats[key..'_flat_final'] or 0))/100)
    return base+bonus+ex+(stats[key..'_flat_green'] or 0)
end
function M.apply(hero,event,data,support)
    -- 不重新激活被格挡、治疗或拳头替换所抑制的命中，不向真实伤害添加。
    if support or event.thief_punch_suppressed or (data['基础伤害'] or 0)<=0 then return end
    local key=({['物理']='固定物伤',['法术']='固定法伤'})[data['类型']]
    if key then data['固定附伤']=math.max(0,hero:get(key) or 0) end
end
return M
