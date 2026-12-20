local lt = -1
local lf = 60

function game.GetFps()
  local now=os.clock()
  if now-lt>=1 then
    lt=now
    local value=japi.GetFps()
    if type(value)=='number' and value==value and value>0 and value<math.huge then lf=value end
  end
  return lf
end

-- 本地UI每秒采样，按样本数求平均；不将本地FPS用于同步玩法或句柄创建。
local samples={count=0,sum=0,min=math.huge,max=0,low=0,foreground=0,background=0,unknown=0}
function game.record_fps(value)
  if type(value)~='number' or value~=value or value<=0 or value==math.huge then return end
  lf=value;lt=os.clock()
  samples.count=samples.count+1;samples.sum=samples.sum+value
  samples.min=math.min(samples.min,value);samples.max=math.max(samples.max,value)
  if value<30 then samples.low=samples.low+1 end
  local focus=japi.IsWindowActive and japi.IsWindowActive()
  local key=focus==true and 'foreground' or focus==false and 'background' or 'unknown'
  samples[key]=samples[key]+1
  if samples.count>=30 then
    log.debug(('FPS采样 n=%d avg=%.1f min=%.1f max=%.1f below30=%d foreground=%d background=%d unknown=%d'):format(samples.count,samples.sum/samples.count,samples.min,samples.max,samples.low,samples.foreground,samples.background,samples.unknown))
    samples={count=0,sum=0,min=math.huge,max=0,low=0,foreground=0,background=0,unknown=0}
  end
end

local storm = require("jass.storm")

function game.start_performance_test()
  if game._performance_data then
    return
  end
  game._performance_data = {
    info = {
      start_time = game.clock(),
      start_real_time = os.clock(),
      fps_total = game.GetFps(),
      fps_min = game.GetFps(),
      fps_max = game.GetFps(),
      fps_timer = game.loop_path("script\\game\\util\\fps.lua:44")(1000, function(timer)
        if not game._performance_data then
          timer:remove()
          return
        end
        local fps = japi.GetFps()
        game._performance_data.info.fps_total = game._performance_data.info.fps_total + fps
        if fps < game._performance_data.info.fps_min then
          game._performance_data.info.fps_min = fps
        elseif fps > game._performance_data.info.fps_max then
          game._performance_data.info.fps_max = fps
        end
      end)
    }
  }
  game.player.self:sendMsg("开始性能统计，结束时请输入 -stoptest")
end

function game.end_performance_test()
  if not game._performance_data then
    return
  end
  local data = game._performance_data
  game.player.self:sendMsg("性能统计结束")
  local data2 = {}
  for key, value in pairs(data) do
    if key ~= "info" then
      value.src = key
      value.avg = value.sum / value.count
      table.insert(data2, value)
    end
  end
  table.sort(data2, function(a, b)
    return a.avg > b.avg
  end)
  local csv = {
    {
      "类型",
      "平均耗时",
      "总耗时",
      "触发次数",
      "最大",
      "最小",
      "路径",
      "|||||||||||统计信息:",
      "开始帧",
      game._performance_data.info.start_time,
      "结束帧",
      game.clock(),
      "总帧数",
      game.clock() - game._performance_data.info.start_time,
      "现实开始时间",
      game._performance_data.info.start_real_time,
      "现实结束时间",
      os.clock(),
      "总时间",
      os.clock() - game._performance_data.info.start_real_time,
      "游戏总帧数",
      game._performance_data.info.fps_total,
      "游戏平均帧数",
      string.format("%.6f", game._performance_data.info.fps_total / (game.clock() - game._performance_data.info.start_time) * 1000):gsub("0*$", ""),
      "游戏最低帧数",
      game._performance_data.info.fps_min,
      "游戏最高帧数",
      game._performance_data.info.fps_max
    }
  }
  for index, value in ipairs(data2) do
    for key, v in pairs(value) do
      if type(v) == "number" then
        value[key] = string.format("%.6f", v):gsub("0*$", "")
      end
    end
    
    table.insert(csv, {
      value.type,
      value.avg,
      value.sum,
      value.count,
      value.max,
      value.min,
      value.src
    })
  end
 
end
