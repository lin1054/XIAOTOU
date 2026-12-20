-- Compatibility namespaces only. All runtime records live in xlsx.lua.
local X=rawget(_G,'XLS')
if not X or not X['学习技能'] then X=require('xlsx').init({}) end
return {
 xlsx=X,
 learning={['学习技能']=X['学习技能']},
 types={['技能类型']=X['技能类型']},
 units={['怪物']=X['怪物'],['单位类型']=X['单位类型']},
 main={['主线挑战']=X['主线挑战']},
 difficulties={['难度数据']=X['难度数据']},
 items={['物品类型']=X['物品类型']},
 rewards={['海克斯']=X['海克斯'],['强化选择']=X['强化选择'],['超稀有属性']=X['超稀有属性'],['伐木宝箱']=X['伐木宝箱']},
 attributes={['属性系统']=X['属性系统']},
}
