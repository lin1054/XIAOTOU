local jass = require("jass.common")
local math = math
local table = table
local table_insert = table.insert
local table_sort = table.sort
local setmetatable = setmetatable
local ipairs = ipairs
local math_angle = math.angle
local math_abs = math.abs
local math_random = game.rnd.selector
local MAX_COLLISION = 32
local dummy_group = jass.CreateGroup()
local GroupEnumUnitsInRange = jass.GroupEnumUnitsInRange
local FirstOfGroup = jass.FirstOfGroup
local GroupRemoveUnit = jass.GroupRemoveUnit
local message = require("jass.message")
local mt = {}
local api = {}
mt.__index = api
api.type = "selector"
api.filter_in = 0
api.center = {}
--获取全局初始点
function api.center:get_point()
  return game.point(0, 0)
end
--范围
api.r = 99999
api.filters = nil
api.is_allow_god = false
api.is_allow_dead = false
api.filter_type = 0
api.only_hero = false
api.hit, api.miss, api.total = 0, 0, 0
-- Pool only empty scratch arrays. Unit membership is always enumerated afresh:
-- units can move, spawn or die between two calls at the same game.clock(). Drain
-- the native group before invoking filters/callbacks, so nested selectors cannot
-- consume the outer query. Each active query owns its snapshot until release.
local snapshots = {}
local function drain_group()
  local count = #snapshots
  local list = snapshots[count]
  if list then snapshots[count] = nil else list = {} end
  local n = 0
  while true do
    local handle = FirstOfGroup(dummy_group)
    if handle == nil or handle == 0 then break end
    GroupRemoveUnit(dummy_group, handle)
    n = n + 1
    list[n] = handle
  end
  return list, n
end
local function release_snapshot(list, n)
  for i = 1, n do list[i] = nil end
  snapshots[#snapshots + 1] = list
end
local function units_in_range(x, y, r)
  api.total = api.total + 1
  -- Legacy diagnostics count fresh queries as misses; there are no stale hits.
  api.miss = api.miss + 1
  GroupEnumUnitsInRange(dummy_group, x, y, r, nil)
  return drain_group()
end
--添加筛选器
function api:add_filter(f)
  table_insert(self.filters, f)
  return self
end
--目标在指定圆形范围中
function api:in_range(p, r)
  self.filter_in = 0
  self.center = p
  self.r = r
  return self
end
--在指定扇形范围当中
function api:in_sector(p, r, angle, section)
  self.filter_in = 1
  self.center = p
  self.r = r
  self.angle = angle
  self.section = section
  return self
end
--在指定矩形范围当中
function api:in_rect(rect)
  self.filter_in = 3
  self.rect = rect
  return self
end

function api:all()
  self.filter_in = -99
  return self
end
--是在指定点？
function api:is_in_region(region)
  return self:add_filter(function(dest)
    return region < dest:get_point()
  end)
end
--是玩家
function api:in_player(player)
  self.filter_in = 4
  self.player = player
  return self
end
--？？
--中心
--角度
--？？
--宽度
--是否满足一条线？
function api:in_line(p, angle, len, width)
  self.filter_in = 2
  self.center = p
  self.angle = angle
  self.len = len
  self.width = width
  return self
end
--单位类型
function api:of_unit()
  self.filter_type = 0
  return self
end
--物品类型
function api:of_item()
  self.filter_type = 1
  return self
end
--移动物体类型
function api:of_mover()
  self.filter_type = 2
  return self
end
--选取物品添加到result_list表
local result_list
local enum_item = function()
  local item = game.item.j_item(GetEnumItem())
  if item and item.is_visible and result_list then
    table.insert(result_list, item)
  end
end

--在矩形中找物品
function api:seach_item_in_rect(rect)
  result_list = {}
  EnumItemsInRect(game.rect.j_temp(rect), nil, enum_item)
  return result_list
end


--在指定范围内筛选物品
function api:seach_item_in_range(point, range)
  point = point:get_point()
  --创建矩形区域 然后筛选出相关物品
  local rect = game.rect.from(point, range * 2, range * 2)
  local list = self:seach_item_in_rect(rect)
  local num = 0
  local i = 1
  while i <= #list do
    local item = list[i]
    if range < item:get_point() * point then
      table.remove(list, i)
    else
      i = i + 1
    end
    num = num + 1
    if 10000 < num then
      log.error("循环次数太多")
      break
    end
  end
  return list
end
--条件目标单位不是自己
function api:is_not(u)
  return self:add_filter(function(dest)
    return dest ~= u
  end)
end
--条件目标单位是自己
function api:is(u)
  self.filter_in = -1
  table.insert(self.extra, u)
  return self
end
--设置当前选择器的技能
function api:set_skill(skl)
  self.skill = skl.parent_skill or skl
  return self
end
--条件与自己为敌的目标对象
function api:is_enemy(u)
  return self:add_filter(function(dest)
    return dest:is_enemy(u)
  end)
end
--条件与自己为盟友的单位 并排除NPC
function api:is_ally(u)
  self.is_allow_god = true
  self:is_not_type("建筑物")
  return self:add_filter(function(dest)
    return dest:is_ally(u)
  end)
end
--筛选出英雄单位
function api:of_hero()
  self.only_hero = true
  return self:add_filter(function(dest)
    return dest:is_hero() and not dest.is_base_target
  end)
end
--筛选出指定类型的目标对象
function api:is_type(type)
  return self:add_filter(function(dest)
    return dest:is_type(type)
  end)
end

function api:is_not_type(type)
  return self:add_filter(function(dest)
    return not dest:is_type(type)
  end)
end
--筛选出非英雄单位
function api:of_not_hero()
  return self:add_filter(function(dest)
    return not dest:is_hero()
  end)
end
--筛选出建筑类型的目标对象
function api:of_building()
  return self:add_filter(function(dest)
    return dest:is_type("建筑")
  end)
end
--筛选出非建筑类型的目标对象
function api:of_not_building()
  return self:add_filter(function(dest)
    return not dest:is_type("建筑")
  end)
end
--筛选出自身可见的目标对象
function api:of_visible(u)
  return self:add_filter(function(dest)
    return dest:is_visible(u)
  end)
end
--筛选出镜像对象
function api:of_illusion()
  return self:add_filter(function(dest)
    return dest:is_type("镜像")
  end)
end
--筛选出不是镜像的对象
function api:of_not_illusion()
  return self:add_filter(function(dest)
    return not dest:is_type("镜像")
  end)
end
--筛选出已死亡的对象
function api:of_dead()
  self.is_allow_dead = true
  return self:add_filter(function(dest)
    return not dest:is_alive()
  end)
end
--允许包含神级单位？？
function api:allow_god()
  self.is_allow_god = true
  return self
end
--允许包含死亡单位
function api:allow_dead()
  self.is_allow_dead = true
  return self
end

api.disable_selector = true
--执行相关筛选条件和筛选类型  判断单位是否满足相关条件
function api:do_filter(u)
  local filter_type = self.filter_type
  if u.disable_selector and self.disable_selector then
    return false
  end
  if filter_type == 0 then
    if u._is_dummy then
      return false
    end
    if not self.is_allow_god and u:has_restriction("无敌") then
      return false
    end
    if not self.is_allow_dead and not u:is_alive() then
      return false
    end
  elseif filter_type == 2 and u.removed then
    return false
  end
  for i = 1, #self.filters do
    local filter = self.filters[i]
    if not filter(u) then
      return false
    end
  end
  return true
end
--设置排序函数 用于确定相关排序顺序
function api:set_sorter(f)
  self.sorter = f
  self.distance_sort = nil
  return self
end
local function sort_priority(u, kind)
  if kind == 'hero' then return u:is_hero() and 0 or 1 end
  if kind == 'rune' then return u.full_pickup and 0 or 1 end
  if kind == 'boss' then
    return (u:is_type('首领') and 0 or 2) + (u:is_type('精英') and 0 or 1)
  end
  return 0
end
local function distance_sorter(self, poi, kind)
  local point = poi:get_point()
  local sorter = function(u1, u2)
    local a, b = sort_priority(u1, kind), sort_priority(u2, kind)
    if a ~= b then return a < b end
    return u1:get_point() * point < u2:get_point() * point
  end
  self:set_sorter(sorter)
  self.distance_sort = {point = point, kind = kind, sorter = sorter}
  return self
end
local function sort_units(self, units)
  local sorter = self.sorter
  if not sorter or #units < 2 then return end
  local options = self.distance_sort
  if not options or options.sorter ~= sorter then
    table_sort(units, sorter)
    return
  end
  -- Read each position once per sort, not twice per comparator call. These keys
  -- live only for this call: subsequent queries always use current positions.
  local distances, priorities = {}, {}
  for i = 1, #units do
    local u = units[i]
    distances[u] = u:get_point() * options.point
    priorities[u] = sort_priority(u, options.kind)
  end
  table_sort(units, function(a, b)
    local pa, pb = priorities[a], priorities[b]
    if pa ~= pb then return pa < pb end
    return distances[a] < distances[b]
  end)
end
--按照距离poi点距离进行排序
function api:sort_nearest(poi)
  return distance_sorter(self, poi)
end
--将所有英雄列在前面 随后按照poi点距离排序
function api:sort_nearest_hero(poi)
  return distance_sorter(self, poi, 'hero')
end
--将将 full_pickup 标记为 true 的对象排在前面，然后按照距离 poi 最近的顺序排序
function api:sort_nearest_rune(poi)
  return distance_sorter(self, poi, 'rune')
end
--将类型为BOSS的对象排在前面 随后是精英 最后按照poi最近的顺序排序
function api:sort_nearest_boss(poi)
  return distance_sorter(self, poi, 'boss')
end
--将英雄类型单位排在前面  随后按照poi点距离排序
function api:sort_nearest_type_hero(poi)
  return distance_sorter(self, poi, 'hero')
end

--self.filter_in =0则基于中心点和半径选取   =1则选取单位在指定范围内，并且需要角度筛选  =2则选择在直线区域内的单位  =3则选择在矩形区域的单位  =4则选取玩家所拥有的单位
--对象选择函数 返回符合条件的单位
function api:select(select_unit)
  local filter_type = self.filter_type
  --为-99选择所有单位  忽略hero设置
  if self.filter_in == -99 then
    if self.only_hero then
      log.warn("all模式选取不支持only_hero")
    end
    for _, u in ipairs(game.unit.all_units_list) do
      if self:do_filter(u) then
        select_unit(u)
      end
    end
  elseif self.filter_in == -1 then
    return
  elseif self.filter_in == 0 then
    --基于中心点和半径选择单位，考虑范围和碰撞检测
    local p = self.center:get_point()
    local r = self.r
    if r == 99999 then
      log.warn("低性能全图选取", self.skill)
      print(debug.traceback())
    end
    --filter_type = 0 为圆形选取  =1则使用each_item_in_range筛选物品  =2则处理移动[冲锋？]的单位
    if filter_type == 0 then
      local x, y = p()
      if #game.unit.all_units_list <= 50 then
        local ur = r * r
        local ipa = game.unit.each
        if self.only_hero then
          ipa = game.unit.each_hero
        end
        for u in ipa() do
          local ux, uy = GetUnitX(u.handle) - x, GetUnitY(u.handle) - y
          local col = u:get_collision() / 2
          if ux * ux + uy * uy <= ur + col * col and self:do_filter(u) then
            select_unit(u)
          end
        end
      else
        local list, n = units_in_range(x, y, r + MAX_COLLISION)
        -- Retain the legacy synchronous (reverse) / asynchronous (forward)
        -- enumeration order, including equal-distance table.sort tie behavior.
        local first, last, step = 1, n, 1
        if self.use_cache then first, last, step = n, 1, -1 end
        for i = first, last, step do
          local u = game.unit.all_units[list[i]]
          if u and self:do_filter(u) then
            select_unit(u)
          end
        end
        release_snapshot(list, n)
      end
    elseif filter_type == 1 then
      local list = self:seach_item_in_range(p, r)
      for index, u in ipairs(list) do
        if self:do_filter(u) then
          select_unit(u)
        end
      end
    elseif filter_type == 2 then
      local x, y = p:get()
      local r = self.r
      if r == 99999 then
        log.warn("低性能全图选取", self.skill)
        print(debug.traceback())
      end
      local list = message.list_enum_range(game.mover.handle_list, x, y, r)
      if list == nil then
        return
      end
      local movers = {}
      for index, handle in ipairs(list) do
        local mover = game.mover.mover_map[handle]
        if mover then
          movers[mover] = true
        end
      end
      for mover in pairs(movers) do
        if self:do_filter(mover) then
          select_unit(mover)
        end
      end
    end
  elseif self.filter_in == 1 then
    local p = self.center:get_point()
    local x, y = p()
    local r = self.r
    if r == 99999 then
      log.warn("低性能全图选取", self.skill)
      print(debug.traceback())
    end
    local angle = self.angle
    local section = self.section / 2
    --filter_type = 0 为圆形选取并考虑角度  =1则使用each_item_in_range筛选物品  =2则处理移动[冲锋？]的单位
    if filter_type == 0 then
      if #game.unit.all_units_list <= 50 then
        local ur = r * r
        local ipa = game.unit.each
        if self.only_hero then
          ipa = game.unit.each_hero
        end
        for u in ipa() do
          local ux, uy = GetUnitX(u.handle) - x, GetUnitY(u.handle) - y
          local col = u:get_collision() / 2
          if ux * ux + uy * uy <= ur + col * col and section >= math_angle(angle, p / u:get_point()) and self:do_filter(u) then
            select_unit(u)
          end
        end
      else
        local list, n = units_in_range(x, y, r + MAX_COLLISION)
        local first, last, step = 1, n, 1
        if self.use_cache then first, last, step = n, 1, -1 end
        for i = first, last, step do
          local u = game.unit.all_units[list[i]]
          if u and section >= math_angle(angle, p / u:get_point()) and self:do_filter(u) then
            select_unit(u)
          end
        end
        release_snapshot(list, n)
      end
    elseif filter_type == 1 then
      local list = self:seach_item_in_range(p, r)
      for index, u in ipairs(list) do
        if section >= math_angle(angle, p / u:get_point()) and self:do_filter(u) then
          select_unit(u)
        end
      end
    elseif filter_type == 2 then
      local x, y = p:get()
      local r = self.r
      if r == 99999 then
        log.warn("低性能全图选取", self.skill)
        print(debug.traceback())
      end
      local list = message.list_enum_range(game.mover.handle_list, x, y, r)
      if list == nil then
        return
      end
      local movers = {}
      for index, handle in ipairs(list) do
        local mover = game.mover.mover_map[handle]
        if mover then
          movers[mover] = true
        end
      end
      table.sort(movers, function(a, b)
        return a.gchash > b.gchash
      end)
      for mover in pairs(movers) do
        if section >= math_angle(angle, p / mover.mover:get_point()) and self:do_filter(mover) then
          select_unit(mover)
        end
      end
    end
  elseif self.filter_in == 2 then
    local start = self.center:get_point()
    local target = start - {
      self.angle,
      self.len
    }
    local x1, y1 = start()
    local x2, y2 = target()
    local a, b = y1 - y2, x2 - x1
    local c = -a * x1 - b * y1
    local l = (a * a + b * b) ^ 0.5
    local w = self.width / 2
    local r = self.len / 2
    local x, y = (x1 + x2) / 2, (y1 + y2) / 2
    local p = game.point(x, y)
    --filter_type = 0 选择在直线区域内的单位  =1则使用each_item_in_range筛选物品  =2则处理移动[冲锋？]的单位
    if filter_type == 0 then
      if #game.unit.all_units_list <= 50 then
        local ipa = game.unit.each
        if self.only_hero then
          ipa = game.unit.each_hero
        end
        for u in ipa() do
          local ux, uy = GetUnitX(u.handle), GetUnitY(u.handle)
          local col = u:get_collision() / 2
          if math.sqrt((ux - x) * (ux - x) + (uy - y) * (uy - y)) <= r + col then
            local d = math_abs(a * ux + b * uy + c) / l
            if d <= w + col and self:do_filter(u) then
              select_unit(u)
            end
          end
        end
      else
        local list, n = units_in_range(x, y, r + MAX_COLLISION)
        local first, last, step = 1, n, 1
        if self.use_cache then first, last, step = n, 1, -1 end
        for i = first, last, step do
          local u = game.unit.all_units[list[i]]
          if u then
            local x, y = u:get_point()()
            local d = math_abs(a * x + b * y + c) / l
            if d <= w + u:get_collision() and self:do_filter(u) then
              select_unit(u)
            end
          end
        end
        release_snapshot(list, n)
      end
    elseif filter_type == 1 then
      local list = self:seach_item_in_range(p, r)
      for index, u in ipairs(list) do
        local x, y = u:get_point()()
        local d = math_abs(a * x + b * y + c) / l
        if d <= w + u:get_selected_radius() and self:do_filter(u) then
          select_unit(u)
        end
      end
    elseif filter_type == 2 then
      local x, y = p:get()
      local list = message.list_enum_range(game.mover.handle_list, x, y, r)
      if list == nil then
        return
      end
      local movers = {}
      for index, handle in ipairs(list) do
        local mover = game.mover.mover_map[handle]
        if mover then
          movers[mover] = true
        end
      end
      for mover in pairs(movers) do
        local x, y = mover.mover:get_point()()
        local d = math_abs(a * x + b * y + c) / l
        if w >= d and self:do_filter(mover) then
          select_unit(mover)
        end
      end
    end
  --filter_type = 0 选择在矩形区域内的单位  =1则使用each_item_in_range筛选物品
  elseif self.filter_in == 3 then
    local handle = game.rect.j_temp(self.rect or game.rect.map)
    if filter_type == 0 then
      if #game.unit.all_units_list <= 50 then
        local x1, y1, x2, y2 = (self.rect or game.rect.map):get()
        local ipa = game.unit.each
        if self.only_hero then
          ipa = game.unit.each_hero
        end
        for u in ipa() do
          local ux, uy = GetUnitX(u.handle), GetUnitY(u.handle)
          local col = u:get_collision() / 2
          if ux >= x1 - col and ux <= x2 + col and uy >= y1 - col and uy <= y2 + col and self:do_filter(u) then
            select_unit(u)
          end
        end
      else
        GroupEnumUnitsInRect(dummy_group, handle, nil)
        local list, n = drain_group()
        for i = 1, n do
          local u = game.unit.all_units[list[i]]
          if u and self:do_filter(u) then
            select_unit(u)
          end
        end
        release_snapshot(list, n)
      end
    elseif filter_type == 1 then
      local list = self:seach_item_in_rect(self.rect or game.rect.map)
      for index, u in ipairs(list) do
        if self:do_filter(u) then
          select_unit(u)
        end
      end
    end
  elseif self.filter_in == 4 then
    if filter_type == 0 then
      for u in game.unit.each() do
        if u:get_owner() == self.player and self:do_filter(u) then
          select_unit(u)
        end
      end
    --filter_type = 0 选择指定玩家拥有的单位  =1则使用each_item_in_range筛选物品 并且是否是指定玩家的
    elseif filter_type == 1 then
      local list = self:seach_item_in_rect(game.rect.map)
      for index, u in ipairs(list) do
        if self:do_filter(u) and u.in_player == self.player then
          select_unit(u)
        end
      end
    end
  end
end
--获取所有符合条件的单位
function api:get()
  local units = {
    table.unpack(self.extra)
  }
  self:select(function(u)
    table_insert(units, u)
  end)
  sort_units(self, units)
  return units
end
--计算符合条件的单位数量
function api:count()
  local count = #self.extra
  self:select(function(u)
    count = count + 1
  end)
  return count
end
--获取符合条件的单位分组
function api:get_group()
  local units = {}
  self:select(function(u)
    table_insert(units, u)
  end)
  sort_units(self, units)
  if self.filter_type == 0 then
    return game.group.new(game.unit.class):add_members(units)
  elseif self.filter_type == 1 then
    return game.group.new(game.item.class):add_members(units)
  elseif self.filter_type == 2 then
    return game.group.new(not units[1] and game.mover_class or units[1]):add_members(units)
  end
end
--迭代符合条件的单位
function api:ipairs()
  return ipairs(self:get())
end
--随机选取一位单位
function api:random()
  local g = self:get()
  if 0 < #g then
    return g[math_random(1, #g)]
  end
end
--获取第一个符合条件的单位
function api:first()
  local g = self:get()
  if 0 < #g then
    return g[1]
  end
end
--对符合条件的单位执行回调函数
function api:each_do(callback)
  for index, u in ipairs(self:get()) do
    if callback(u, index) then
      return
    end
  end
end
--创建一个新的选择器实例
function game.selector()
  return setmetatable({
    filters = {},
    extra = {},
    -- Retained for legacy synchronous traversal order; membership is not cached.
    use_cache = true
  }, mt)
end
--创建一个新的异步选择器实例
function game.async_selector()
  return setmetatable({
    filters = {},
    extra = {},
    use_cache = false
  }, mt)
end
