-- 六格原生占用是唯一事实来源。业务背包、显示和发放共用同一读法。
local jass = require('jass.common')
local B = {}

function B.handle(unit, slot)
  local h = jass.UnitItemInSlot(unit.handle, slot - 1)
  if not h or h == 0 then return nil end
  -- 某些客户端会保留已失效的非零句柄，不能将其当成物品占格。
  if jass.GetItemTypeId and jass.GetItemTypeId(h) == 0 then return nil end
  return h
end

function B.object(unit, slot)
  local h = B.handle(unit, slot)
  if not h then return nil end
  local all = game.item.all_items
  local object = all and all[h]
  if object and not object.removed then return object, h end
  -- 物品句柄重建期间，业务记录仍保留真实物品；显示不依赖旧的 item_map。
  local p = unit:get_owner()
  local s = p and p.thief
  if s and s.hero == unit then
    for _, entry in ipairs(s.inventory) do
      local it = entry.physical
      if it and not it.removed and it.handle == h then return it, h end
    end
  end
  return nil, h
end

local function pooled(h)
  if not jass.GetItemTypeId then return false end
  local id = jass.GetItemTypeId(h)
  local code = string.char(math.floor(id / 16777216) % 256, math.floor(id / 65536) % 256,
    math.floor(id / 256) % 256, id % 256)
  return code:match('^T[%dA-F][%dA-F][%dA-F]$') ~= nil
end

-- 只清理框架初始化占位物或已脱离框架/业务记录的 Txxx 池句柄。
-- 正常原生物品保留，并由界面显示原生图标，不再伪装为空格。
function B.reconcile(s)
  local changed = false
  for slot = 1, 6 do
    local object, h = B.object(s.hero, slot)
    if h then
      if not object then
        s.inventory_native_seen=s.inventory_native_seen or {}
        if not s.inventory_native_seen[h] then
          s.inventory_native_seen[h]=true
          local id=jass.GetItemTypeId and jass.GetItemTypeId(h) or 0
          log.warn('背包未登记原生物品', '格子',slot,'ID',string.format('%08X',id),
            '名称',jass.GetItemName and jass.GetItemName(h) or '?','已购买件数',#s.inventory)
        end
      end
      if object and object.name == '空白占位技能' then
        object:remove(); changed = true
      elseif not object and jass.GetItemTypeId and jass.GetItemTypeId(h)==0x62737064 then
        -- 本玩法不发放原生速度之靴；启动时已有/异步出现的鞋子也不能占用英雄背包。
        -- 框架登记过的合法物品不走这里。
        jass.RemoveItem(h);changed=true
        log.warn('清理英雄背包未登记的速度之靴',slot)
      elseif not object and pooled(h) then
        jass.RemoveItem(h); changed = true
      elseif object and object.thief_state == s and not object.thief_extra
        and (not object.owner or object.owner == s.hero) then
        -- 原生持有关系已确定；修复句柄替换时漏掉的索引和 owner。
        object.owner = s.hero
        if game.item.all_items then game.item.all_items[h] = object end
      end
    end
  end
  if changed and s.hero.update_item_bar then s.hero:update_item_bar() end
end

function B.occupied(unit)
  local n = 0
  for slot = 1, 6 do if B.handle(unit, slot) then n = n + 1 end end
  return n
end

-- 购买前后按句柄对比：只处理本次发放额外产生、且未登记的原生速度之靴。
-- 保留购买前已存在的鞋子，以及框架管理的正常物品。
function B.snapshot(unit)
  local handles,first={},nil
  for slot=1,6 do
    local h=B.handle(unit,slot)
    if h then handles[h]=true elseif not first then first=slot end
  end
  return handles,first
end

function B.finish_purchase(s,before,object,first)
  if not jass.GetItemTypeId then return end
  local removed=false
  for slot=1,6 do
    local h=B.handle(s.hero,slot)
    if h and not before[h] and (not object or h~=object.handle)
      and jass.GetItemTypeId(h)==0x62737064
      and not (game.item.all_items and game.item.all_items[h]) then
      jass.RemoveItem(h);removed=true
      log.warn('物品发放期间出现未登记的速度之靴，已移除',slot)
    end
  end
  if removed and object and object.handle and not object.thief_extra then
    if not jass.UnitHasItem(s.hero.handle,object.handle) then
      jass.UnitAddItem(s.hero.handle,object.handle)
    end
    if first and not B.handle(s.hero,first) and jass.UnitHasItem(s.hero.handle,object.handle) then
      jass.SetItemDroppable(object.handle,true)
      jass.UnitDropItemSlot(s.hero.handle,object.handle,first-1)
    end
  end
  if removed then s.hero:update_item_bar() end
end
return B
