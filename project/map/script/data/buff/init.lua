
for key, value in pairs(XLS['BUFF']) do
    local n = value['名称']
    if not game.data.effect[n] or true then
        XLS['BUFF'][key]['特效组'] = {}
        if type(value['特效'])=="table" then
          
          for key2, value2 in pairs(value['特效']) do
            game.data.effect[n..key2] = table.clone(game.data.effect['晕眩'])
            game.data.effect[n..key2].model = value2
            game.data.effect[n..key2].socket = value['附着点'][key2]
            table.insert( XLS['BUFF'][key]['特效组'],n..key2)
          end
        end
        
        
      end
end

require("data.buff.通用属性buff注册")
require("data.buff.base")
require 'data.buff.new'
require("data.buff.伤害不致死")
require("data.buff.商店标记")
require("data.buff.绝对生命值")
require("data.buff.属性类DEBUFF")
require("data.buff.作弊惩戒")
require("data.buff.禁止传送")
require("data.buff.通用模板")
require("data.buff.出场效果")
require("data.buff.角色debuff")
