
  local unit = require("game.map.unit.base")

  require("game.map.unit.animation")
  require("game.map.unit.attribute")
  require("game.map.unit.weapon")
  require("game.map.unit.model2")
  require("game.map.unit.restriction")
  require("game.map.unit.monster")
  require("game.map.unit.hero")
   require("game.map.unit.资源")
  game.item.register_unit_function()
  game.effect_class.register_unit_function()
  game.damage.register_unit_function()
  game.buff_class.register_unit_function()
  table.insert(WorkAfterRequire, unit.init)
  return unit
  
