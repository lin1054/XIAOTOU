
local item = require("game.map.item.base")
require("game.map.item.item_package")

--注册与单位相关的物品功能
function game.item.register_unit_function()
  table.insert(WorkAfterRequire, function()
    require("game.map.item.unit")
  end)
end
local ht = InitHashtable()
local showId = 0

--获取句柄类型
local get_handle_type = function(handle)
    if handle == nil or handle == 0 then
      return nil
    end
    if GetHandleId(handle) == 1048576 then
      return nil
    end
    --确认是物品句柄[1]还是单位物品[2]
    local retval
    RemoveSavedHandle(ht, 1, 1)
    SaveFogStateHandle(ht, 1, 1, handle)
    if LoadItemHandle(ht, 1, 1) ~= nil and LoadItemHandle(ht, 1, 1) ~= 0 then
      retval = 1
    elseif LoadUnitHandle(ht, 1, 1) ~= nil and LoadUnitHandle(ht, 1, 1) ~= 0 then
      retval = 2
    end
    RemoveSavedHandle(ht, 1, 1)
    return retval
end

--检查鼠标下是否有物品 并根据情况显示和隐藏物品信息
--game.loop(16,function (ti)
--    local a=japi.DzGetUnitUnderMouse()
--    if get_handle_type(a) == 1 then
--        if showId==0 then
--            local instance = game.item.all_items[a]
--            if instance~=nil then
--                showId = a
--                local slkData = game.data.skill[instance.data.name]
--                ui.itemShowUI.name:set_text(instance.data.name)
--                ui.itemShowUI.quality:set_text("品质:T"..slkData.quality[1])
--                local s=''
--                for c,v in pairs(slkData.attribute) do
--                  local atr = game.attrData[v[1]]
--                  if atr then
--                    for _,v2 in pairs(atr) do
--                      print(47,_,v2)
--                    end
--                  
--                    s=s..atr.key..atr.sign[1]..v[2]..atr.on_last.."|n"
--                  end
--                  
--                end
--
--
--                ui.itemShowUI.attrib:set_text("基础属性:|n|n"..s)
--                ui.itemShowUI.icon:set_normal_image(instance.data.art)
--                ui.itemShowUI:show()
--            end
--
--        end
--    elseif get_handle_type(a)==nil or a~=showId then
--        if showId~=0 then
--            ui.itemShowUI:hide()
--            showId=0
--        end
--    end
--end)
return item
