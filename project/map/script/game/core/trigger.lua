
local runtime = require("jass.runtime")
local setmetatable = setmetatable
local table = table
local mt = {}
mt.__index = mt
game.all_triggers = setmetatable({}, {__mode = "kv"})
--类型
--标志
--未被删除
--事件
mt.type = "trigger"
mt.enable_flag = 1
mt.removed = false
mt.event = nil
--禁用触发器
function mt:disable()
  self.enable_flag = self.enable_flag - 1
end
--启用触发器
function mt:enable()
  self.enable_flag = self.enable_flag + 1
end
--是否启用
function mt:is_enable()
  return self.enable_flag >= 1
end
--未被移除且处于激活  回调相关代码
function mt:__call(...)
  if self.removed then
    return
  end
  if self.enable_flag >= 1 then
    return self:callback(...)
  end
end
--移除触发器和相关标记
function mt:remove()
  if not self.event then
    return
  end
  local event = self.event
  self.event = nil
  self.removed = true
  game.all_triggers[self] = nil
  game.wait_path("script\\game\\core\\trigger.lua:54")(0, function()
    for i, trg in ipairs(event) do
      if trg == self then
        table.remove(event, i)
        break
      end
    end
  end)
end
--事件
--回调函数
--创建文件路径处
--创建触发器
function game.trigger(event, callback, extra_info)

  local info = debug.getinfo(3, "Sl") or {}
  local trg = {
    event = event,
    callback = callback,
    _src = info.short_src,
    _line = info.currentline,
    _extra_info = extra_info
  }
  setmetatable(trg, mt)
  game.all_triggers[trg] = true
  table.insert(event, trg)
  return trg
end
