
--物品池效果实现
local packages = {}
game.packages = packages
local package_class
local has_init = false

--初始化函数 并在game.data.item 中遍历所有物品数据，如果物品包含 package 信息，则将该物品加入到相应的物品池中
local init = function()
  has_init = true
  for k, v in pairs(game.data.item) do
    if v.package then
      for name, weight in pairs(v.package) do
        local package = game.packages[name]
        package:add_item(v, k)
      end
    end
  end
end

--定义物品池类
package_class = {
  --创建新物品池
  create = function(name)
    if not has_init then
      init()
    end
    if rawget(packages, name) then
      return packages[name]
    end
    local package = {}
    packages[name] = package
    setmetatable(package, {__index = package_class})
    package.name = name
    package.ipairs = {}
    package.item_data = {}
    if game.data.item[name] then
      package:add_item(game.data.item[name], name)
    end
    return package
  end,

  --根据物品池权重和玩家运气随机选择物品
  get_rnd_name = function(self, luck)
    if #self.ipairs == 0 then
      return
    end
    if #self.ipairs == 1 then
      return self.ipairs[1]
    end
    luck = luck or 0
    local total = 0
    for _, name in ipairs(self.ipairs) do
      total = total + (self[name] or 0) * (self.item_data[name].luckly_plus_rate or 0) / 100 * luck + (self[name] or 0)
    end
    if total == 0 then
      return
    end
    local r = game.rnd.reward() * total
    for _, name in ipairs(self.ipairs) do
      r = r - (self[name] or 0) * (self.item_data[name].luckly_plus_rate or 0) / 100 * luck - (self[name] or 0)
      if r <= 0 then
        return name
      end
    end
    return self.ipairs[#self.ipairs]
  end,

  --返回物品池所有物品的名字
  each_name = function(self)
    return ipairs(self.ipairs)
  end,

  --添加物品到目标物品池
  add_item = function(self, item, name)
    local weight = item.package and item.package[self.name] or 100
    self[name] = weight
    self.item_data[name] = item
    table.insert(self.ipairs, name)
    table.sort(self.ipairs)
  end
}
setmetatable(packages, {
  __call = package_class.create,
  __index = function(self, name)
    return package_class.create(name)
  end
})
table.insert(WorkAfterRequire, init)
