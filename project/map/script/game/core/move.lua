

--移速突破上限功能
--存储与移动相关的函数和数据
local move = {}
--更新移动状态
function move.update_speed(u, move_speed)
  --移速大于522时添加该单位  小于时移除单位
  if 522 < move_speed and not move.last[u] then
    move.add(u)
  elseif move_speed <= 522 and move.last[u] then
    move.remove(u)
  end
end
--添加单位进相关移动表中
function move.add(u)
  move.last[u] = u:get_point()
  table.insert(move.group, u)
end
--从移动表中移除目标单位
function move.remove(u)
  move.last[u] = nil
  for i, uu in ipairs(move.group) do
    if u == uu then
      table.remove(move.group, i)
      break
    end
  end
end
--初始化
function move.init()
  move.last = setmetatable({}, {__mode = "k"})
  move.group = {}
end
local frame = game.config["物理帧速率"]
local max_move_speed = game.config["最大移动速度"] or 1000
move.max_move_speed = max_move_speed
--last：上次位置
--now：现在位置
--
--更新所有在移动列表中的单位
function move.update()
  if table.is_empty(move.group) then
    return
  end
  for i = #move.group, 1, -1 do
    local u = move.group[i]
    if u.removed then
      table.remove(move.group, i)
      move.last[u] = nil
    else
      local last = move.last[u]
      local now = u:get_point()
      local speed = now * last / frame
      --如果速度在520和最大化速度之间 则校准单位位置
      if 520 < speed and speed < max_move_speed then
        local target = last - {
          last / now,
          u:get("移动速度") * frame
        }
        u:setPoint(target)
        move.last[u] = target
      else
        move.last[u] = now
      end
    end
  end
end

return move
