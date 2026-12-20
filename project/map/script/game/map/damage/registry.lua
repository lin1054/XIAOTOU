-- 原生单位事件随触发器销毁才释放；按失效注册数回收，不能按存活单位数判断。
local R={}
function R.new(trigger,create,destroy,register,defer)
    local list,index={},{}
    local stale,pending,rebuilds=0,false,0
    local self={}
    function self:add(u)
        if index[u] or u.removed then return end
        register(trigger,u)
        list[#list+1]=u;index[u]=#list
    end
    local function rebuild()
        pending=false
        if stale==0 then return end
        local replacement=create()
        for _,u in ipairs(list) do register(replacement,u) end
        local old=trigger;trigger=replacement;stale=0;rebuilds=rebuilds+1
        destroy(old)
    end
    function self:remove(u)
        local i=index[u];if not i then return end
        local last=list[#list];list[i]=last;list[#list]=nil;index[last]=i;index[u]=nil
        stale=stale+1
        if stale>=128 and not pending then pending=true;defer(rebuild) end
    end
    function self:stats() return #list,stale,rebuilds end
    return self
end
return R
