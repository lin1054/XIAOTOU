Debug = true
local messagebox, dummy_text
local get_height = function(str)
    dummy_text:set_text(str)
    return dummy_text:get_height()
end
local server = require("ui.server.util")
local client = require("ui.client.util")
local tween = util.tween
local li_color = {
    ['队伍'] = '|Cff5CD6D6',
    ['敌对'] = '|cffe51313',
    ['全体'] = '|CffFFFFFF',
    ['我'] = '|CffD6BE5C',
}

class.messageviewer = extends(class.button)({
    idle_list = {},
    showing_list = {},
    icon_size = 16,
    f_size = 10,
    enable_shadow = true,
    parent = game.ui_base_parent.l2,
    new = function(icon, str, callback, tooltip, tp, b) --创建文本UI 图片 字符串 回调函数
        local icon_size = class.messageviewer.icon_size
        local fsize = class.messageviewer.f_size
        local shadow = class.messageviewer.enable_shadow
        local panel
        dummy_text = dummy_text or class.text:builder({
            align = "auto_newline",
            w = (messagebox.w and messagebox.w - 15 or 485) - icon_size - 1,
            h = 0,
            y = 2000,
            font_size_auto = fsize,
            text = "",
            shadow = shadow
        })
        if class.messageviewer.idle_list[1] then
            panel = table.remove(class.messageviewer.idle_list, 1)
            panel.icon:set_normal_image(icon)
            panel:show()
        else
            panel = {
                w = messagebox.w and messagebox.w - 15 or 485,
                h = 32,
                icon = {
                    type = "texture",
                    x = 0,
                    w = icon_size,
                    h = icon_size,
                    normal_image = icon
                },
                text = {
                    type = "text",
                    align = "auto_newline",
                    w = (messagebox.w and messagebox.w - 15 or 485) - icon_size - 1,
                    h = 0,
                    x = icon_size + 1,
                    font_size_auto = fsize,
                    text = str,
                    shadow = shadow
                },
                parent = messagebox
            }
            panel = class.messageviewer:builder(panel)
        end
        panel.callback = callback
        panel.tooltip_str = tooltip
        panel.text:set_text(str)
        panel.msg_type = tp
        japi.DzFrameSetFont(panel.text._id, "resource\\fonts.ttf", 9, 0)
        panel.text:set_font_size(9)
        -- panel:set_level(-1)
        -- panel.text:set_level(-1)

        local h = get_height(str)
        panel.text:set_control_size(panel.text.w, h)
        panel:set_control_size(panel.w, h)
        if not b then
            table.insert(class.messageviewer.showing_list, panel)
        end
        return panel
    end,
    on_button_clicked = function(self)
        if not self.callback then
            return
        end
        messagebox:wait_hide()
        xpcall(self.callback, error_handle, self)
    end,
    on_button_mouse_enter = function(self)
        if type(self.tooltip_str) == "string" then
            self:only_tip(self.tooltip_str, "top")
        elseif type(self.tooltip_str) == "table" then
            self:extooltip(self.tooltip_str, "skill_icon", "top")
        end
    end,
    destroy = function(self, ...)
        table.removeValue(class.messageviewer.showing_list, self)
        if game.hotfix_loading then
            class.button.destroy(self, ...)
        else
            self.callback = nil
            self:hide()
            self:set_position(0, 0)
            table.insert(class.messageviewer.idle_list, self)
        end
    end
})
ui.register_event({
    on_key_down = function(code)
        if code < 48 or 112 <= code and japi.GetChatState() then
            game.wait_path("script\\界面\\UI\\聊天信息框.lua:148")(0, game.fresh_all_tooltip)
        end
    end,
    on_key_up = function(code)
        if code < 48 or 112 <= code and japi.GetChatState() then
            game.wait_path("script\\界面\\UI\\聊天信息框.lua:153")(0, game.fresh_all_tooltip)
        end
    end
})
if not game.hotfix_loading then
    game.chat_message = {}
end
class.messagebox = extends(class.panel)({
    row_space = 2,
    sum_height = 2,
    cur_index = 0,
    max_cache = 500,
    auto_hide_time = 7000,
    list = game.chat_message or {},
    all_list = {},
    origin_x = 10,
    origin_y = 550,
    new = function()
        local w = 580
        local panel = {
            parent = game.ui_base_parent.l2,
            w = w,
            h = 200,
            x = class.messagebox.origin_x,
            y = class.messagebox.origin_y,
            is_block_wheel = true,
            normal_image = "core\\黑25.tga",
            is_scroll = true,
            not_scroll_button = true,
            scroll_ani = true,
            scroll_interval_y = 100,
            scroll_bg = {
                type = "button",
                x = w - 15,
                y = 0,
                w = 15,
                h = w,
                level = 2,
                is_scroll_static = true,
                message_stop = true,
                is_scroll_button = true,
                on_button_clicked = function(self)
                    local x, y = ui.get_mouse_pos()
                    local btn = self.parent.btn_scroll
                    x, y = x - btn.w / 2, y - btn.h / 2
                    local px, py = self.parent:get_real_position()
                    y = y - py
                    local value = math.min(1, y / (self.parent.h - btn.h / 2))
                    local sy = value * (self.parent:get_child_max_y() - btn.h / 2)
                    self.parent:set_scroll_y(sy)
                end
            },
            btn_scroll = {
                type = "button",
                x = w - 12,
                y = 0,
                w = 10,
                h = 64,
                normal_image = "UI\\panel\\任务面板\\UI_VScrollBar_Progress.tga",
                level = 3,
                is_scroll_static = true,
                message_stop = true,
                is_scroll_button = true,
                is_drag = true,
                _feedback_clock = -1,
                on_button_mousedown = function(self)
                    self.parent:cage_mouse(true)
                end,
                on_button_mouseup = function(self)
                    self.parent:cage_mouse(false)
                end,
                on_button_update_drag = function(self, icon_button, x, y)
                    if os.clock() - self._feedback_clock < 0.03 then
                        return false
                    end
                    self._feedback_clock = os.clock()
                    if icon_button then
                        icon_button:set_control_size(1, 1)
                    end
                    local px, py = self.parent:get_real_position()
                    y = y - py
                    y = y + self.h / 2
                    if y <= self.h / 2 then
                        self.parent:set_scroll_y(0)
                    elseif y >= self.parent.h - self.h / 2 then
                        self.parent:set_scroll_y(self.parent:get_child_max_y())
                    else
                        local rate = (y - self.h / 2) / (self.parent.h - self.h)
                        local sy = rate * (self.parent:get_child_max_y() - self.parent.h)
                        self.parent:set_scroll_y(sy)
                    end
                    return false
                end
            }
        }
        panel = class.messagebox:builder(panel)
        panel.scroll_button = panel.btn_scroll

        panel:set_view_port(true)
        local gi_list = { "全体", "队伍"}
        local panel2 = class.button:builder {
            parent = game.ui_base_parent.l2,
            is_show = false,
            x = panel.x,
            y = panel.y + 202,
            w = 80,
            h = 44,
            list = {},
            tag_list = {},
            ['背景'] = {
                type = 'panel',
                normal_image = 'core\\黑25.tga',
            },
            ['文本'] = {
                type = 'text',
                align = 'center',
                font_size = 8,
                text = '',
            },
            on_button_clicked = function(self)
                local x, y = ui.get_mouse_pos()
                if not self:point_in_rect(x, y) then
                    return
                end
                local eui = self['列表框']
                eui:trun_show()
            end,
            hide = function(self)
                class.ui_base.hide(self)
                self['列表框']:hide()
            end,
            ['列表框'] = {
                type = 'panel',
                is_show = false,
                w = 80,
                h = 99,
                normal_image = 'core\\黑25.tga',
                y = 48,
            },
        }
        for index, value in ipairs(gi_list) do
            local i = #panel2.list
            local tag_li = class.button:builder {
                parent = panel2,
                w = 80,
                h = 30,
                y = -202 - 32,
                x = 0 + i * 95,
                normal_image = 'core\\黑25.tga',
                hover_image = 'core\\紫.blp',
                active_image = 'core\\橙.blp',
                default_image = 'core\\黑25.tga',
                ['文本'] = {
                    type = 'text',
                    align = 'center',
                    font_size = 8,
                    text = value,
                },
                on_button_clicked = function(self)
                    for j = 1, #panel2.tag_list, 1 do
                        local eui = panel2.tag_list[j]
                        eui:set_normal_image(eui.default_image)
                    end
                    for j = 1, #class.messagebox.list, 1 do
                        table.remove(class.messagebox.list, 1)
                    end
                    self:set_normal_image(self.active_image)
                    for j = 1, #class.messageviewer.showing_list, 1 do
                        local eui = table.remove(class.messageviewer.showing_list, 1)
                        eui:destroy()
                    end
                    local tp = self['文本']:get_text()
                    panel2.tag = tp
                    for j, tb in ipairs(class.messagebox.all_list) do
                        
                        if game.player.self:is_add_msg_box(tb[10],tb[11]) then
                            messagebox:add_message(tb[1], tb[2], tb[4], tb[7], tb[9], tb[10], true)
                        end
                    end
                    
                end,
            }
            local li = class.button:builder {
                parent = panel2['列表框'],
                w = 80,
                h = 30,
                y = 0 + i * 32,
                normal_image = 'core\\黑25.tga',
                ['文本'] = {
                    type = 'text',
                    align = 'center',
                    font_size = 8,
                    text = value,
                },
                on_button_clicked = function(self)
                    local h = 0
                    for j = 1, #panel2.list, 1 do
                        local eui = panel2.list[j]
                        eui:show()
                    end
                    self:hide()
                    table.sort(panel2.list, function(a, b)
                        return a.is_show and not b.is_show
                    end)
                    panel2['文本']:set_text(self['文本']:get_text())
                    for j = 1, #panel2.list, 1 do
                        local eui = panel2.list[j]
                        eui:set_position(eui.x, 0 + (j - 1) * 32)
                        if eui.is_show then
                            h = h + eui:get_height()
                        end
                    end
                    panel2['列表框']:set_height(h)
                    panel2['列表框']:hide()
                end,
            }
            table.insert(panel2.list, li)
            table.insert(panel2.tag_list, tag_li)
        end
        panel2.list[1]:on_button_clicked()
        panel2.tag_list[1]:on_button_clicked()
        
        panel.ext_panel = panel2
        return panel
    end,
    get_child_max_y = function(self)
        local sum_height = self.row_space
        for id, data in ipairs(self.list) do
            local dy = sum_height
            sum_height = sum_height + data[6] + self.row_space
        end
        return sum_height
    end,
    set_scroll_y = function(self, y, not_ani)
        if y == 0 and self.scroll_ani_timer then
            self.scroll_ani_timer:remove()
        end
        local max_y = self:get_child_max_y()
        if max_y <= self.h then
            y = 0
        end
        if y == 0 then
        elseif max_y < y + self.h then
            y = max_y - self.h
        elseif y < 0 then
            y = 0
        end
        if self.scroll_ani and not not_ani and math.abs(self.scroll_y - y) > 1 then
            if self.scroll_ani_timer then
                self.scroll_ani_timer:remove()
            end
            self.scroll_ani_timer = ui.loop_path("script\\界面\\UI\\聊天信息框.lua:291")(16, function()
                if not self._id then
                    self.scroll_ani_timer:remove()
                    self.scroll_ani_timer = nil
                    return
                end
                if math.abs(self.scroll_y - y) > 1 then
                    self:set_scroll_y((y - self.scroll_y) * 0.35 + self.scroll_y, true)
                else
                    self.scroll_ani_timer:remove()
                    self.scroll_ani_timer = nil
                end
            end)
            return
        end
        self.scroll_y = y
        local view_maxy = y + self.h
        local sum_height = self.row_space
        for id, data in ipairs(self.list) do
            if data[8] and not data[8]._id then
                data[8] = nil
            end
            local dy = sum_height
            sum_height = sum_height + data[6] + self.row_space
            local is_view = y <= dy + data[6] and view_maxy > dy
            if is_view then
                data[8] = data[8] or class.messageviewer.new(data[1], data[2], data[7], data[9])
                data[8]:set_position(data[8].x, dy)
                self.cur_index = id
            elseif data[8] then
                data[8]:destroy()
                data[8] = nil
            end
        end
        local value = y / (max_y - self.h)
        local button = self.scroll_button
        if button then
            if max_y <= self.h then
                button:hide()
            else
                button:show()
                button:set_position(button.x, value * (self.h - button.h))
                local size = math.min(1, self.h / max_y)
                local max_height = size * self.h
                button:set_control_size(button.w, math.max(64, max_height))
            end
        end
        self:wait_hide()
    end,
    get_front_text = function (self,tp,player)
        if not tp or not player then
            return ""
        end
        tp = game.player.self==player and "我" or tp
        return string.format("%s[%s]|r", li_color[tp], tp)
    end,
    add_message = function(self, icon, str, time, callback, tooltip, tp, b, player)
        log.info("MSG", str)
        local msg = class.messageviewer.new(icon, str, callback, tooltip, tp, b)
        local curh = self.sum_height
        self.sum_height = self.sum_height + msg.h + self.row_space
        local auto_scroll = #self.list == self.cur_index
        tp = game.player.self==player and "我" or tp
        if player and tp then
            str = self:get_front_text(tp,player) .. str
        end
        if not b then
            table.insert(self.all_list, {
                icon,
                str,
                game.clock(),
                time,
                curh,
                msg.h,
                callback,
                nil,
                tooltip,
                tp,
                player
            })
        end
        table.insert(self.list, {
            icon,
            str,
            game.clock(),
            time,
            curh,
            msg.h,
            callback,
            nil,
            tooltip,
            tp
        })

        if #self.list > self.max_cache then
            table.remove(self.list, 1)
        end
        msg:destroy()
        self:update_box(auto_scroll)
    end,
    update_box = function(self, auto_scroll)
        if auto_scroll then
            self:set_scroll_y(self:get_child_max_y(), true)
            self.cur_index = #self.list
        else
            self:set_scroll_y(self.scroll_y, true)
        end
        self:show()
    end,
    wait_hide = function(self)
        if self.wait_hide_timer then
            self.wait_hide_timer:remove()
            self.wait_hide_timer = nil
        end
        self.wait_hide_timer = ui.wait_path("script\\界面\\UI\\聊天信息框.lua:374")(self.auto_hide_time, function()
            if self.always_show then
                return
            end
            self:hide()
            self.wait_hide_timer = nil
        end)
    end,
    hide = function(self)
        class.panel.hide(self)
    end,
    show = function(self)
        class.panel.show(self)
    end
})
messagebox = class.messagebox.new()
messagebox:set_scroll_y(0, true)
UI["聊天信息框"] = messagebox
if game.hotfix_loading then
    messagebox:set_scroll_y(messagebox:get_child_max_y(), true)
end
messagebox:hide()
do
    local f
    game.loop_path("script\\界面\\UI\\聊天信息框.lua:398")(10, function()
        local g = japi.GetChatState()
        if g and not f then
            game.instance:event_notify("异步-打开聊天输入框")
            f = true
        elseif not g and f then
            game.instance:event_notify("异步-关闭聊天输入框")
            f = false
        end
    end)
end
game.instance:event_path("script\\界面\\UI\\聊天信息框.lua:410")("异步-关闭聊天输入框")(function(trg)
    messagebox.always_show = false
    messagebox.ext_panel:hide()
    messagebox:wait_hide()
end)
game.instance:event_path("script\\界面\\UI\\聊天信息框.lua:414")("异步-打开聊天输入框")(function(trg)
    messagebox.always_show = true
    messagebox.ext_panel:show()
    messagebox:show()
end)
game.player.__index.native_sendMsg = game.player.__index.native_sendMsg or game.player.__index.sendMsg
function game.player.__index:is_add_msg_box(tp,player)
    local ntp = messagebox.ext_panel.tag
    if ntp == "全体" or tp =="我" then
        return true
    end
    if not player then
        return false
    end
    local is_ally = self:is_ally(player)
    if tp~=ntp then
        return false
    end
    if player == self then
        return true
    end
    if tp =="队伍" then
        return is_ally
    elseif tp=="敌对" then
        return not is_ally
    end
    return false
end
function game.player.__index:sendMsg(icon, text, min, callback, tooltip, tp, player)
    if not self:is_self() then
        return
    end
    if not text then
        text = icon
        icon = S("系统信息图标")
        min = 10
    end
    if type(text) == "number" then
        min = text
        text = icon
        icon = S("系统信息图标")
    end
    text = string.format("[%d:%02d]%s", game.clock() // 60000, game.clock() // 1000 % 60, text)
    if self:is_add_msg_box(tp,player) then
        messagebox:add_message(icon, text, min, callback, tooltip, tp, nil, player)
    end
end

function game.player.__index:sendMsgF(text, ...)
    if not self:is_self() then
        return
    end
    local icon = S("系统信息图标")
    local min = 10
    text = string.format("[%d:%02d]" .. text, game.clock() // 60000, game.clock() // 1000 % 60, ...)
    messagebox:add_message(icon, text, min)
end

function game.player.__index.sendAllMsgF(text, ...)
    local icon = S("系统信息图标")
    local min = 10
    text = string.format("[%d:%02d]" .. text, game.clock() // 60000, game.clock() // 1000 % 60, ...)
    messagebox:add_message(icon, text, min)
end

if not game.hotfix_loading then
    game.player.self:sendMsg(S("系统信息图标"), "系统:欢迎来到" .. MAP_NAME, 60, nil)
end
game.instance:event_path("script\\界面\\UI\\聊天信息框.lua:457")("玩家-聊天")(function(trg, player, str, is_local)
    local tp = messagebox.ext_panel['文本']:get_text()
    game.player.sendAllMsg(player.hero and 'Btn_xy_bldaqj2.blp' or S("未选择英雄图标"), -- 选择阶段尚未创建英雄
            S("玩家聊天信息", player:get_show_name(), str), 30, function()
                japi.set_copy_str(str)
                game.player.self:show_simple_message("已复制到剪贴板")
                return
            end, nil, tp, player)
    player:event_notify("玩家-广播聊天",player,str,is_local,tp)
end)
local h = japi.FrameGetChatMessage()
japi.FrameClearAllPoints(h)
japi.FrameSetAbsolutePoint(h, 0, 0.8, -0.6)
local ffi = require("ffi")
local input_box = ffi.cast("int *", japi.GetGameUI() + 1020)[0]

function UI.move_chat_box(x, y, w)
    japi.FrameSetPoint(input_box, 0, game_ui, 0, x / 1920 * 0.8, -y / 1080 * 0.6)
    japi.FrameSetSize(input_box, (w or messagebox.w) / 1920 * 0.8, 0.02666666666666667)
end

japi.FrameClearAllPoints(input_box)
japi.FrameSetPoint(input_box, 0, game_ui, 0, (messagebox.x + 80) / 1920 * 0.8,
    -(messagebox.y + messagebox.h) / 1080 * 0.6)
japi.FrameSetSize(input_box, (messagebox.w - 80) / 1920 * 0.8, 0.02666666666666667)
server.register_event("聊天", {
    show_skill = function(str, uuid)
        local player = server.player
        local skill = game.skill_class.from_uuid(uuid)
        if not skill then
            return
        end

        local is_item = not not skill.item
        local show_name = skill:get_title()
        game.player.sendAllMsg(player.hero and 'Btn_xy_bldaqj2.blp' or S("未选择英雄图标"),
            S("玩家聊天信息", player:get_show_name(), str .. "[" .. show_name .. "]"), 30, function(ui)
                ui:extooltip(skill, "skill_icon", "right")
            end, "点击查看详细信息")
    end,
    show_async_skill = function(str, name, level, data_seed)
        local player = server.player
        local skill = game.async_create_skill(name, { level = level, data_seed = data_seed })
        if not skill then
            return
        end
        local show_name = skill:get_title()

        game.player.sendAllMsg(player.hero and 'Btn_xy_bldaqj2.blp' or S("未选择英雄图标"),
            S("玩家聊天信息", player:get_show_name(), str .. "[" .. show_name .. "]"), 30, function(ui)
                ui:extooltip(skill, "skill_icon", "right")
            end, "点击查看详细信息")
    end,
    msg = Debug and function(str)
        local player = server.player
        player:event_notify("玩家-聊天发送", player, str)
        if not player:event_dispatch("玩家-发送聊天消息", player, str) then
            player:event_notify("玩家-聊天", player, str)
        end
    end
})
local cd = -2000
game.instance:event_path("script\\界面\\UI\\聊天信息框.lua:524")("异步-玩家点击技能图标")(function(trg, skl)
    local flag = ui.is_holding("ALT")
    if flag then
        if game.clock() < cd then
            UI.popup("操作太快了~")
            return
        end
        cd = game.clock() + 2000
        if skl.uuid then
            client.send_message({
                type = "聊天",
                func_name = "show_skill",
                params = {
                    "展示:",
                    skl.uuid
                }
            })
        else
            client.send_message({
                type = "聊天",
                func_name = "show_async_skill",
                params = {
                    "展示:",
                    skl.name,
                    skl.level,
                    skl.data_seed
                }
            })
        end
        return true
    end
end)
