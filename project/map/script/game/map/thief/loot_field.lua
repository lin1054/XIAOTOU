-- 四路商店外侧的独立草地。格子只属于召箱掉落，手动丢弃的物品没有 field_slot。
local Field={capacity=25}
local centers={{1280,1920},{1280,-1216},{-1728,-1216},{-1728,1920}}
local offsets={0,-128,128,-256,256}

function Field.point(s,slot)
 local center=centers[s.id]
 local i=(slot or 1)-1
 return game.point(center[1]+offsets[i%5+1],center[2]-offsets[i//5+1])
end

-- 同一条装备记录从草地移动到背包，格子由记录推导，避免拾取后留下占位。
function Field.slots(s)
 local slots,count={},0
 for _,entry in ipairs(s.inventory) do
  if entry.field_slot then slots[entry.field_slot]=entry;count=count+1 end
 end
 return slots,count
end

function Field.free(s)
 local slots=Field.slots(s)
 for i=1,Field.capacity do if not slots[i] then return i end end
end

function Field.clear(s)
 s.pending_loot=nil
 for i=#s.inventory,1,-1 do
  local entry=s.inventory[i]
  if entry.field_slot then
   table.remove(s.inventory,i)
   if not entry.physical.removed then entry.physical:remove() end
  end
 end
end

return Field
