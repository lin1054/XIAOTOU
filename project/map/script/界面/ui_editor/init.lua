local screens_module = '界面.ui_editor.screens.'
local mounted = {}

local function make_control(node, parent)
    local params = {
        parent = parent, x = node.x, y = node.y, w = node.w, h = node.h,
        is_show = node.is_show ~= false,
    }
    local builder = class.panel
    if node.type == 'text' then
        builder = class.text
        params.text = node.text or ''
        params.font_size = node.font_size or 16
        params.align = node.align or 'center'
    else
        params.normal_image = node.normal_image or ''
        if node.type == 'texture' then
            builder = class.texture
        elseif node.type == 'button' then
            builder = class.button
            params.is_enable = false
            if node.text and node.text ~= '' then
                params.caption = {
                    type = 'text', x = 0, y = 0, w = node.w, h = node.h,
                    text = node.text, font_size = node.font_size or 16, align = node.align or 'center',
                }
            end
        else
            assert(node.type == 'panel', '未知控件类型：' .. tostring(node.type))
        end
    end
    local control = assert(builder:builder(params), '控件创建失败：' .. node.id)
    if node.type == 'button' then
        -- 编辑器按钮只负责显示。移出鼠标响应表，避免遮住原有场景交互。
        class.button.unregister_to_map(control)
        if not params.is_show then control:hide() end
    end
    return control
end

local function load_screen(id)
    local screen = require(screens_module .. id)
    local children, seen = {}, {}
    for _, node in ipairs(screen.nodes) do
        assert(type(node.id) == 'string' and node.id ~= '' and not seen[node.id], '控件 ID 无效或重复')
        seen[node.id] = true
        local key = node.parentId or ''
        local siblings = children[key] or {}
        siblings[#siblings + 1] = node
        children[key] = siblings
    end

    local controls = {}
    if #screen.nodes == 0 then return { name = screen.name, controls = controls } end
    local root = assert(class.panel:builder{
        parent = game.ui_base_parent.l10, x = 0, y = 0, w = 1920, h = 1080,
        normal_image = '',
    }, '界面容器创建失败')
    local count = 0
    local function mount(key, parent)
        for _, node in ipairs(children[key] or {}) do
            local control = make_control(node, parent)
            controls[node.id] = control
            count = count + 1
            mount(node.id, control)
        end
    end
    local ok, err = pcall(mount, '', root)
    if not ok or count ~= #screen.nodes then
        root:destroy()
        error(err or '父控件不存在或形成循环')
    end
    return { name = screen.name, root = root, controls = controls }
end

local ok, index = pcall(require, screens_module .. 'index')
if not ok or type(index) ~= 'table' then
    log.error('UI 制作器界面索引加载失败', tostring(index))
    return mounted
end

for _, id in ipairs(index) do
    if type(id) == 'string' and id:match('^[a-zA-Z0-9_-]+$') and id ~= 'index' and not mounted[id] then
        local loaded, screen = pcall(load_screen, id)
        if loaded then
            mounted[id] = screen
        else
            log.error('UI 制作器界面加载失败', id, tostring(screen))
        end
    end
end
return mounted
