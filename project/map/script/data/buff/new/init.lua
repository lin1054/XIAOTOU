local file_list = {
    "霜冻",
    "坚韧不拔",
    "咒怨",
    "巨人之力",
    "寒冰缚地",
    "发昏",
    "咒刀",
    "弱法诅咒",
    "中毒灼烧",
    "魔羊的囚徒",
    "紫怨",
    "中毒",
    "治疗",
    "感电",
    "自定义",
    "重度中毒",
    "范围光环",
    "分层属性增加",
}
for key, value in pairs(file_list) do
    require('data.buff.new.' .. value)
end
