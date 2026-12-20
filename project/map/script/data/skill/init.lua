local list = {
    '英雄',
}
for index, value in ipairs(list) do
    require ('data.skill.'..value)
end