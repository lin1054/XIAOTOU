local list = {
    "桐人",
    "普攻溅射",
}
for index, value in ipairs(list) do
    require ('data.skill.英雄.'..value)
end