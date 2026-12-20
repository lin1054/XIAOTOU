
local mt = game.skill_class.__index
local slots = {
  9,
  10,
  11,
  12,
  5,
  6,
  7,
  8,
  1,
  2,
  3,
  4
}
local hide = function(skill)
  if not skill:is_hide() then
    skill:hide()
    skill:remove_ability(skill.ability_id)
  end
end
local show = function(skill)
  if skill:is_hide() then
    skill:add_ability(skill.ability_id)
    skill:show()
  end
  skill:fresh()
  local cd,cd2 = skill:get_show_cd()
  if cd2>0 then
    if cd~=cd2 then
      skill:set_show_cd()
    end
  end
end
local update_page = function(hero)
  local player = hero:get_owner()
  if player:is_self() and japi.GetRealSelectUnit() == hero.handle then
    ClearSelection()
    SelectUnit(hero.handle, true)
  end
end
local hide_page = function(hero, page_type, page_id)
  page_id = page_id or 0
  local page = page_type
  if 0 < page_id then
    page = page_type .. "_" .. page_id
  end
  for i = 1, 12 do
    local skill = hero:find_skill(slots[i], page, true)
    if skill then
      hide(skill)
    end
  end
end
local show_page = function(hero, page_type, page_id)
  page_id = page_id or 0
  local page = page_type
  if 0 < page_id then
    page = page_type .. "_" .. page_id
  end
  for i = 1, 12 do
    local skill = hero:find_skill(slots[i], page, true)
    if skill then
      show(skill)
    end
  end
end

function mt:book_set_skill(name, index, data)
  if self.is_spellbook == nil or self.skills == nil then
    log.warn("非魔法书技能被set_skill")
    return
  end
  local hero = self.owner
  local skill_list = self.skill_list
  local skill_book = self.skill_book
  local max_index = #self.skills
  if not index then
    for idx, skl in ipairs(self.skills) do
      if not skl then
        index = idx
        break
      end
    end
  end
  index = index or max_index + 1
  if max_index < index then
    for i = max_index + 1, index do
      self.skills[i] = false
    end
  end
  self.skills[index] = name
  max_index = #self.skills
  local maxc = 11
  if self.is_hide_next then
    maxc=12
  end
  local max_page_count = math.modf((#self.skills - 1) / maxc)
  local index_in_page = (index - 1) % maxc + 1
  local page = self.page_type
  if maxc < index then
    page = page .. "_" .. math.modf((index - 1) / maxc)
  end
  local d = {
    book = self,
    page_name = page,
    index_in_page = index_in_page
  }
  if data then
    for key, value in pairs(data) do
      d[key] = value
    end
  end
  local showing_skill = hero:find_skill(slots[index_in_page], hero.skill_page or "英雄")
  if showing_skill then
    hide(showing_skill)
  end
  local idx1, idx2 = -1, -1
  local origin_skill = hero:find_skill(slots[index_in_page], page)
  if origin_skill then
    idx1 = table.indexOf(skill_list, origin_skill)
    idx2 = table.indexOf(skill_book, origin_skill)
    log("移除原技能", idx1, idx2, origin_skill)
    if 0 < idx1 and 0 < idx2 then
      skill_list[idx1] = false
      skill_book[idx2] = false
    end
    origin_skill:remove()
  end
  local skill = hero:add_skill(name, page, slots[index_in_page], d)
  if 0 < idx1 and 0 < idx2 then
    skill_list[idx1] = skill
    skill_book[idx2] = skill
  else
    table.insert(skill_list, skill)
    table.insert(skill_book, skill)
  end
  if hero.skill_page ~= page then
    hide(skill)
    if showing_skill and showing_skill ~= origin_skill then
      show(showing_skill)
    end
  else
    show(skill)
  end
  page = self.page_type
  if not self.is_hide_next then
    for page_id = 0, max_page_count do
      if 0 < page_id then
        page = self.page_type .. "_" .. page_id
      end
      local end_name = "下一页"
      if max_page_count > page_id then
        end_name = "下一页"
      else
        end_name = "关闭"
      end
      local showing_skill = hero:find_skill(slots[12], hero.skill_page or "英雄")
      if showing_skill then
        hide(showing_skill)
      end
      local skl = hero:find_skill(slots[12], page)
      if skl then
        skl:remove()
      end
       
        local skill = hero:add_skill(end_name, page, slots[12], {
          book = self,
          page_name = page,
          page_count = max_page_count,
          current_page = page_id,
          index_in_page = 12
        })
      table.insert(skill_list, skill)
      if hero.skill_page ~= page then
        hide(skill)
      else
        show(skill)
      end
      if showing_skill and showing_skill ~= skl then
        show(showing_skill)
      end
    end
  else
    local showing_skill = hero:find_skill(5, "隐藏")
    if showing_skill then
      hide(showing_skill)
    end
    local skl = hero:find_skill(5, "隐藏")
    if skl then
      skl:remove()
    end
    
      local skill = hero:add_skill("关闭", "隐藏", 5, {
        book = self,
        page_name = page,
        page_count = max_page_count,
        current_page = self.page_type .. "_" .. 1,
        index_in_page = 12
      })
    
    table.insert(skill_list, skill)
    if hero.skill_page ~= page then
      hide(skill)
    else
      show(skill)
    end
    if showing_skill and showing_skill ~= skl then
      show(showing_skill)
    end
  end
  
  update_page(hero)
  return skill, origin_skill
end

game.instance:event_path("script\\game\\map\\skill\\book.lua:166")("单位-失去技能")(function(trg, hero, self)
  if not self.book then
    return
  end
  if not self.book.skill_list then
    return
  end
  table.removeValue(self.book.skill_list, self)
  if self.index_in_page ~= 12 then
    table.removeValue(self.book.skill_book, self)
    self.book.skills[self.index_in_page] = false
  end
end)
game.instance:event_path("script\\game\\map\\skill\\book.lua:176")("技能-获得")(function(_, hero, self)
  if self.is_spellbook == nil or self.skills == nil then
    return
  end
  self:set("skills", table.clone(self.data.skills))
  self:set("page_type", self:get_type() .. "_" .. string.format("%01x", self.slotid))
  self:set("skill_list", {})
  self:set("skill_book", {})
  for index, value in ipairs(self.skills) do
    if value then
      self:book_set_skill(value, index)
    end
  end
end)
game.instance:event_path("script\\game\\map\\skill\\book.lua:245")("技能-施法完成")(function(_, hero, self)
  if self.is_spellbook == nil or self.skills == nil then
    return
  end
  if hero:get_owner().selected ~= self.owner then
    return
  end
  local page_type = self:get_type() .. "_" .. string.format("%01x", self.slotid)
  hero.skill_page = page_type
  hero:find_skill("关闭","隐藏").book = self.parent_skill
  self.parent_skill.hide_book = true
  hide_page(hero, self:get_type(), 0)
  show_page(hero, page_type, 0)
end)
game.instance:event_path("script\\game\\map\\skill\\book.lua:268")("单位-失去技能")(function(_, hero, self)
  if self.is_spellbook == nil or self.skills == nil then
    return
  end
  local skl = hero:find_skill("关闭", hero.skill_page or "英雄")
  if skl and not skl:is_hide() then
    skl:close()
  end
  if self.skill_list then
    for index, skill in ipairs(self.skill_list) do
      skill:remove()
    end
    self.skill_list = nil
  end
  self.skill_book = nil
end)
local mt = game.skill["关闭"]
function mt:on_cast_start()
  local hero = self.owner
  local player = hero:get_owner()
  local book = self.book
  if book.hide_book == nil then
    return
  end
  hero.skill_page = book:get_type()
  book.hide_book = nil
  for index, skill in ipairs(book.skill_list) do
    hide(skill)
  end
  for skill in hero:each_skill(book:get_type()) do
    show(skill)
  end
end

function mt:close()
  local hero = self.owner
  local player = hero:get_owner()
  local book = self.book
  if book.hide_book == nil then
    return
  end
  hero.skill_page = nil
  book.hide_book = nil
  for index, skill in ipairs(book.skill_list) do
    hide(skill)
  end
  for skill in hero:each_skill("英雄") do
    show(skill)
  end
end

local mt = game.skill["下一页"]

function mt:on_cast_start()
  local hero = self.owner
  local player = hero:get_owner()
  local book = self.book
  if book.hide_book == nil then
    return
  end
  local page_type = book:get_type() .. "_" .. string.format("%01x", book.slotid)
  local current_page = self.current_page
  hide_page(hero, page_type, current_page)
  show_page(hero, page_type, current_page + 1)
  hero.skill_page = page_type .. "_" .. current_page + 1
end

game.instance:event_path("script\\game\\map\\skill\\book.lua:334")("单位-获得技能")(function(_, hero, skill)
  if skill and skill.slot_type == "英雄" then
    local skl = hero:find_skill("关闭", hero.skill_page or "英雄")
    if skl and not skl:is_hide() then
      skl:close()
    end
  end
end)
game.instance:event_path("script\\game\\map\\skill\\book.lua:342")("玩家-取消选择单位")(function(_, player, unit)
  if not unit then
    return
  end
  if unit:get_owner() ~= player then
    return
  end
  local sp = unit.skill_page or "英雄"
  if sp == "英雄" then
    return
  end
  local skl = unit:find_skill("关闭", unit.skill_page or "英雄") or unit:find_skill("下一页", unit.skill_page or "英雄")
  repeat
    if skl and not skl:is_hide() then
      if skl.name == "关闭" then
        skl:close()
      elseif skl.name == "下一页" then
        skl:on_cast_start()
      end
    end
    skl = unit:find_skill("关闭", unit.skill_page or "英雄") or unit:find_skill("下一页", unit.skill_page or "英雄")
  until not skl or skl:is_hide()
  if player:is_self() then
    game.fresh_all_tooltip()
  end
end)
table.insert(WorkAfterRequire, function()
  local client = require("ui.client.util")
local server = require("ui.server.util")
  server.register_event("关闭", {
    start = function( unit)
      unit = game.unit.from_uuid(unit)
      local player = server.player
      if not unit or not player:can_control(unit) then
        return
      end
      if not unit:is_alive() then
        return
      end
      local skl = unit:find_skill("关闭", "隐藏")
      if not skl then
        return
      end
      skl:cast_force()
    end
  })
  ui.register_event({
    on_key_down = function(code)
      if japi.GetChatState() then
        return
      end
      if code == KEY.ESC then
        local hero = game.unit.all_units[japi.GetRealSelectUnit()]
        if not (hero and game.player.self:can_control(hero)) or not hero:find_skill("关闭", "隐藏") then
          hero = game.player.self.hero
        end
        if not hero or not hero:find_skill("关闭", "隐藏") then
          return
        end
        local skill = hero:find_skill("关闭", "隐藏")
        --if hero:get("耐力") < skill.sta_cost * 0.8 then
        --  hero:get_owner():show_simple_message(S("耐力不足"))
        --  return
        --end
        if skill and not skill:is_cooling() then
          client.send_message({
            type = "关闭",
            func_name = "start",
            params = {
              hero.uuid
            }
          }, false)
        end
      end
    end
  })
  
end)
