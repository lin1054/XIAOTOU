-- 天赋与辅助技能行为适配；游戏流程参数来自 xlsx.lua 的“游戏流程”。
local C={enabled=true,skill_test_enabled=true,skill_test_multiplayer=false,investment_cap=6,
 talent_order={'thief','academy','worker','burst','accumulate','gear','bag','rebirth'},
 talents={
  thief={name='全职小偷',text='偷钱+1\n每秒黄金+10\n偷钱效率+10%\n攻击速度+30%',art=[[ReplaceableTextures\PassiveButtons\PASBTNPillage.blp]]},
  academy={name='魔法学院',text='额外学习一个[辅助技能]\n\n额外获得一次免费技能抽取和一次辅助选择，辅助技能最多两个。',art=[[ReplaceableTextures\CommandButtons\BTNSorceressAdept.blp]]},
  worker={name='基层员工',text='每秒黄金+10\n农民携带木材+0.5\n农民移动速度+50%\n\n招募一个农民，自动往返伐木获得木材。',art=[[ReplaceableTextures\CommandButtons\BTNGatherGold.blp]]},
  burst={name='能力爆发',text='每秒黄金+10\n暴击几率+5%\n\n物理和法术的暴击伤害加成翻倍。',art=[[ReplaceableTextures\CommandButtons\BTNAvatar.blp]]},
  accumulate={name='日积月累',text='每秒黄金+10\n杀敌经验+1\n杀敌黄金+10\n\n英雄到达3、6、9……级时，额外获得1个强化选择。',art=[[ReplaceableTextures\CommandButtons\BTNZigguratUpgrade.blp]]},
  gear={name='经济齿轮',text='每秒黄金+25\n科技商店解锁[黄金投资]\n\n黄金/木材被动收入改为每0.35秒结算一次，保留每次发放数量。',art=[[ReplaceableTextures\CommandButtons\BTNEngineeringUpgrade.blp]]},
  bag={name='塑料袋',text='每秒黄金+10\n物品栏格子+1',art=[[ReplaceableTextures\CommandButtons\BTNPackBeast.blp]]},
  rebirth={name='重生-来两遍',text='随机获得一个其他开局天赋\n有35%概率获得两个\n\n从完整天赋池抽取，不会重复获得同一天赋，也不会再次抽到重生。',art=[[ReplaceableTextures\CommandButtons\BTNUnholyFrenzy.blp]]},
 },
 investment_cap=6,
}
function C.can_test(s)
 if not C.skill_test_enabled then return false end
 if s and s.profile and s.profile.mode=='cloud' then return false end
 return C.skill_test_multiplayer or not (game.thief and game.thief.states and #game.thief.states>1)
end
return require('game.map.thief.content')(C)
