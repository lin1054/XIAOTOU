function SplitData(str,delimeter)
    local find, sub, insert = string.find, string.sub, table.insert
    local res = {}
    local start, start_pos, end_pos = 1, 1, 1
    if str==nil then
        return ""
    end
    while true do
    start_pos, end_pos = find(str, delimeter, start, true)
    if not start_pos then
        break
    end
    insert(res, sub(str, start, start_pos - 1))
    start = end_pos + 1
    end
    insert(res, sub(str,start))
    return res
end

function SplitDataRet(str,delimeter,num)
    local d=SplitData(str,delimeter)
    if #d<num then
        return nil
    end
    return d[num]
end
code.GetArrayStr=SplitDataRet
code.GetArrayInt=function (...) return tonumber(SplitDataRet(...)) end