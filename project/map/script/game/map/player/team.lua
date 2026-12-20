
local mt = game.player.__index

function mt:is_visible(where)
  local x, y = where:get_point():get()
  return jass.IsVisibleToPlayer(x, y, self.handle)
end

function mt:setTeam(team_id)
  jass.SetPlayerTeam(self.handle, team_id - 1)
  self.team_id = team_id
end

function mt:get_team()
  if not self.team_id then
    self.team_id = jass.GetPlayerTeam(self.handle) + 1
  end
  return self.team_id
end

function mt:is_enemy(dest)
  return self:get_team() ~= dest:get_team()
end

function mt:is_ally(dest)
  return self:get_team() == dest:get_team()
end

local GetPlayerAlliance = jass.GetPlayerAlliance

function mt:can_control(target)
  if target.type == "unit" then
    target = target:get_owner()
  end
  if target.type == "player" then
    return target == self or GetPlayerAlliance(target.handle, self.handle, 6)
  end
  return false
end
