
local skill = game.skill_class
local mt = skill.__index
mt.TARGET_TYPE_NONE = 0
mt.TARGET_TYPE_UNIT = 1
mt.TARGET_TYPE_POINT = 2
mt.TARGET_TYPE_UNIT_OR_POINT = 3
game.skill.TARGET_TYPE_NONE = 0                --没有目标
game.skill.TARGET_TYPE_UNIT = 1                --单位目标
game.skill.TARGET_TYPE_POINT = 2                --点目标
game.skill.TARGET_TYPE_UNIT_OR_POINT = 3                --单位或点目标
--转换目标类型
mt.convert_targets = {
  ["地面"] = 2.0,
  ["空中"] = 4.0,
  ["建筑"] = 8.0,
  ["守卫"] = 16.0,
  ["物品"] = 32.0,
  ["树木"] = 64.0,
  ["墙"] = 128.0,
  ["残骸"] = 256.0,
  ["装饰物"] = 512.0,
  ["桥"] = 1920.0,
  ["未知"] = 2048.0,
  ["自己"] = 4096.0,
  ["玩家单位"] = 8192.0,
  ["联盟"] = 16384.0,
  ["中立"] = 32768.0,
  ["敌人"] = 65536.0,
  ["可攻击的"] = 1048576.0,
  ["无敌"] = 2097152.0,
  ["英雄"] = 4194304.0,
  ["非-英雄"] = 8388608.0,
  ["存活"] = 1.6777216E7,
  ["死亡"] = 3.3554432E7,
  ["有机生物"] = 6.7108864E7,
  ["机械类"] = 1.34217728E8,
  ["非-自爆工兵"] = 2.68435456E8,
  ["自爆工兵"] = 5.36870912E8,
  ["非-古树"] = 1.073741824E9,
  ["古树"] = 2.147483648E9
}

--合并总类型
function mt.convertTargets(data)
  local result = 0
  if type(data)=="table" then
    for name in pairs(data) do
      local flag = mt.convert_targets[name]
      if not flag then
        error("错误的目标允许类型: " .. name)
      end
      result = result + flag
    end
  else
    for name in data:gmatch("%S+") do
      local flag = mt.convert_targets[name]
      if not flag then
        error("错误的目标允许类型: " .. name)
      end
      result = result + flag
    end
  end
 
  return result
end

mt.TARGET_DATA_ENEMY = "敌人"
mt.TARGET_DATA_ALLY = "自己 玩家单位 联盟 无敌"
game.skill.TARGET_DATA_ENEMY = "敌人"
game.skill.TARGET_DATA_ALLY = "联盟"
mt.target_data = mt.TARGET_DATA_ENEMY
mt.target_type = mt.TARGET_TYPE_NONE

--目标对象
--允许的目标类型
--判断是否为技能
--目标过滤函数
function game.target_filter(dest, target_data, is_skill)
  return function(self)
    if self:has_restriction("无敌") and not self.allow_god then
      return false
    end
    if is_skill and self:has_restriction("魔免") and not self.allow_god then
      return false
    end
    if not self:is_alive() then
      return false
    end
    if dest and not self:is_visible(dest) then
      return false
    end
    if dest and self:is_enemy(dest) and not target_data:find("敌人") then
      return false
    end
    if self == dest then
      if target_data:find("自己") then
        return true
      else
        return false
      end
    end
    if dest and self:get_owner() == dest:get_owner() and not target_data:find("玩家单位") then
      return false
    end
    if dest and self:is_ally(dest) and not target_data:find("联盟") then
      return false
    end
    if self:is_hero() then
      if target_data:find("非-英雄") then
        return false
      end
    elseif target_data:find("英雄") then
      return false
    end
    return true
  end
end
