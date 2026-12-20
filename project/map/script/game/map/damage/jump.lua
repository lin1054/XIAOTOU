
local jass = require("jass.common")
local quene = {
  red = {},
  blue = {},
  white = {},
  green = {}
}
local quene_aoe = {
  red = {},
  blue = {},
  white = {},
  green = {}
}
local get_damage_str = function(damage)
  local str = math.floor(damage)
  if 100000000000000 < damage then
    return ("%.f"):format(9999) .. "D"
  end
  if 10000000000 < damage then
    return ("%.f"):format(damage / 10000000000) .. "D"
  end
  if 100000000 < damage then
    return ("%.f"):format(damage / 100000000) .. "C"
  end
  if 1000000 < damage then
    return ("%.f"):format(damage / 1000000) .. "B"
  end
  if 10000 < damage then
    return ("%.f"):format(damage / 10000) .. "A"
  end
  return str
end
local unit_cache = {}
local warn_count_unit_1s = 8
local min_rate = 0
local lt = 0

function game.texttag_jump(data)
  log.warn("弃用的接口", "game.texttag_jump")
  do return end
  local point = data.point
  local player1 = data.player1
  local player2 = data.player2
  local color = data.color
  local crit = data.crit
  local x_base = 30
  local h
  local mst = ""
  if player1 == game.player.self or player2 == game.player.self then
    h = 100
    mst = nil
  end
  local fl = lt == game.clock()
  lt = game.clock()
  if not fl then
    local str = get_damage_str(data.num)
    local n = 0
    point = point - {
      game.rnd.mover(0, 359),
      game.rnd.mover(0, 40)
    }
    if crit then
      n = 2
      if mst == "" then
        jass.DestroyEffect(jass.AddSpecialEffect("", 0, 0))
      else
        game.effect_ex({
          point = point - {0, x_base},
          model = mst or "effect\\jump\\" .. color .. "\\暴击.mdx",
          high = h
        }):remove()
      end
    end
    for num in string.gmatch(str, "%w") do
      if mst == "" then
        jass.DestroyEffect(jass.AddSpecialEffect("", 0, 0))
      else
        game.effect_ex({
          point = point - {
            0,
            x_base + n * 38 + (tonumber(num) and 0 or 15)
          },
          model = mst or "effect\\jump\\" .. color .. "\\" .. num .. ".mdx",
          high = h
        }):remove()
      end
      n = n + 1
    end
    return
  end
  if not data.aoe then
    local q = quene[color]
    if q[data.target] then
      q[data.target].num = q[data.target].num + data.num
      q[data.target].rate = q[data.target].rate + data.rate
      q[data.target].size = q[data.target].size + 0.01
    else
      q[data.target] = {}
      q[data.target].num = data.num
      q[data.target].rate = data.rate
      q[data.target].size = 1.5
      game.wait_path("script\\game\\map\\damage\\jump.lua:101")(300, function()
        local dt = q[data.target]
        q[data.target] = nil
        if dt.rate < min_rate then
          return
        end
        local t = game.clock()
        if #unit_cache > warn_count_unit_1s then
          if t - unit_cache[warn_count_unit_1s + 1] < 100 then
            return
          end
          table.remove(unit_cache, warn_count_unit_1s + 1)
        end
        table.insert(unit_cache, 1, t)
        local str = get_damage_str(dt.num)
        local n = 0
        point = point - {
          game.rnd.mover(0, 359),
          game.rnd.mover(0, 40)
        }
        for num in string.gmatch(str, "%w") do
          if mst == "" then
            jass.DestroyEffect(jass.AddSpecialEffect("", 0, 0))
          else
            game.effect_ex({
              point = point - {
                0,
                x_base + n * 38 + (tonumber(num) and 0 or 15)
              },
              model = mst or "effect\\jump\\" .. color .. "\\" .. num .. ".mdx",
              high = h,
              size = dt.size
            }):remove()
          end
          n = n + 1
        end
      end)
    end
  else
    local q = quene_aoe[color]
    if q[data.source] then
      local f
      for _, v in ipairs(q[data.source]) do
        if point * v.point < 400 then
          v.points[1] = v.points[1] + point[1]
          v.points[2] = v.points[2] + point[2]
          v.points[3] = v.points[3] + 1
          v.point = game.point(v.points[1] / v.points[3], v.points[2] / v.points[3])
          v.num = v.num + data.num
          v.rate = v.rate + data.rate
          v.size = v.size + 0.01
          f = true
          break
        end
      end
      if not f then
        local dt = {
          point = point,
          points = {
            point[1],
            point[2],
            1
          },
          num = data.num,
          rate = data.rate,
          size = 1.5
        }
        table.insert(q[data.source], dt)
        game.wait_path("script\\game\\map\\damage\\jump.lua:177")(300, function(timer)
          table.removeValue(q[data.source], dt)
          if table.is_empty(q[data.source]) then
            q[data.source] = nil
          end
          if dt.rate < min_rate then
            return
          end
          local t = game.clock()
          if #unit_cache > warn_count_unit_1s then
            if t - unit_cache[warn_count_unit_1s + 1] < 100 then
              return
            end
            table.remove(unit_cache, warn_count_unit_1s + 1)
          end
          table.insert(unit_cache, 1, t)
          local str = get_damage_str(dt.num)
          local n = 0
          point = dt.point - {
            game.rnd.mover(0, 359),
            game.rnd.mover(0, 40)
          }
          for num in string.gmatch(str, "%w") do
            if mst == "" then
              jass.DestroyEffect(jass.AddSpecialEffect("", 0, 0))
            else
              game.effect_ex({
                point = point - {
                  0,
                  x_base + n * 38 + (tonumber(num) and 0 or 15)
                },
                model = mst or "effect\\jump\\" .. color .. "\\" .. num .. ".mdx",
                high = h,
                size = dt.size
              }):remove()
            end
            n = n + 1
          end
        end)
      end
    else
      q[data.source] = {}
      do
        local dt = {
          point = point,
          points = {
            point[1],
            point[2],
            1
          },
          num = data.num,
          rate = data.rate,
          size = 1.5
        }
        table.insert(q[data.source], dt)
        game.wait_path("script\\game\\map\\damage\\jump.lua:234")(300, function(timer)
          table.removeValue(q[data.source], dt)
          if table.is_empty(q[data.source]) then
            q[data.source] = nil
          end
          if dt.rate < min_rate then
            return
          end
          local t = game.clock()
          if #unit_cache > warn_count_unit_1s then
            if t - unit_cache[warn_count_unit_1s + 1] < 100 then
              return
            end
            table.remove(unit_cache, warn_count_unit_1s + 1)
          end
          table.insert(unit_cache, 1, t)
          local str = get_damage_str(dt.num)
          local n = 0
          point = dt.point - {
            game.rnd.mover(0, 359),
            game.rnd.mover(0, 40)
          }
          for num in string.gmatch(str, "%w") do
            if mst == "" then
              jass.DestroyEffect(jass.AddSpecialEffect("", 0, 0))
            else
              game.effect_ex({
                point = point - {
                  0,
                  x_base + n * 38 + (tonumber(num) and 0 or 15)
                },
                model = mst or "effect\\jump\\" .. color .. "\\" .. num .. ".mdx",
                high = h,
                size = dt.size
              }):remove()
            end
            n = n + 1
          end
        end)
      end
    end
  end
end
