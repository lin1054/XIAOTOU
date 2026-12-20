-- row 是 excelData/区域数据.xlsx 的实际行号（包含第1行表头）。
-- 生命、攻击、护甲是框架属性；射程为游戏距离，攻击间隔单位为秒。
return {
    { row = 31, hp = 10000,  attack = 50,  armor = 0,  range = 700, interval = 1.5 },
    { row = 32, hp = 20000,  attack = 100, armor = 2,  range = 700, interval = 1.5 },
    { row = 33, hp = 40000,  attack = 150, armor = 4,  range = 700, interval = 1.5 },
    { row = 34, hp = 80000,  attack = 200, armor = 6,  range = 700, interval = 1.5 },
    { row = 35, hp = 160000, attack = 250, armor = 8,  range = 700, interval = 1.5 },
    { row = 36, hp = 320000, attack = 300, armor = 10, range = 700, interval = 1.5 },
    { row = 37, hp = 640000, attack = 350, armor = 12, range = 700, interval = 1.5 },
}
