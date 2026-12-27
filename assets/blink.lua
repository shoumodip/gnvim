local uv = vim.uv or vim.loop
local last
local pending = false

local function color_of(group)
    local hl = vim.api.nvim_get_hl(0, {name = group, link = false})
    return hl.fg or -1
end

local function signature(item)
    local function text(value)
        return type(value) == "string" and vim.trim(value) or ""
    end

    local details = type(item.labelDetails) == "table" and item.labelDetails or {}
    local detail = text(item.detail)
    local params = text(details.detail)

    local result
    if params:sub(1, 1) == "(" and not detail:find("(", 1, true) then
        result = detail .. params
    elseif detail ~= "" then
        result = detail
    elseif params ~= "" then
        result = params
    else
        result = text(details.description)
    end
    return (result:gsub("%s+", " "))
end

local function state()
    local list = package.loaded["blink.cmp.completion.list"]
    local menu = package.loaded["blink.cmp.completion.windows.menu"]
    local win = menu and menu.win and menu.win.id
    if not (list and win and vim.api.nvim_win_is_valid(win)) then return nil end

    local config = package.loaded["blink.cmp.config"]
    local icons = config and config.appearance and config.appearance.kind_icons or {}

    local items = {}
    for i, item in ipairs(list.items or {}) do
        local kind = vim.lsp.protocol.CompletionItemKind[item.kind] or ""
        local icon = item.kind_icon or icons[kind]
        local color = color_of(item.kind_hl or ("BlinkCmpKind" .. kind))
        if color == -1 then color = color_of("BlinkCmpKind") end
        items[i] = {item.label, signature(item), icon or "", color}
    end

    local pos = vim.api.nvim_win_get_position(win)
    local row = 0
    local cmdline = vim.api.nvim_get_mode().mode:sub(1, 1) == "c"
    if not cmdline then
        local info = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1]
        row = info.winrow - 1 + info.winbar + vim.fn.winline() - 1
    end

    local selected = list.selected_item_idx and list.selected_item_idx - 1 or -1
    local docs = package.loaded["blink.cmp.completion.windows.documentation"]
    local docs_win = docs and docs.win and docs.win.id
    local docs_pos = {-1, -1}
    if docs_win and vim.api.nvim_win_is_valid(docs_win) then
        docs_pos = vim.api.nvim_win_get_position(docs_win)
    end

    local size = {vim.api.nvim_win_get_width(win) + 2, vim.api.nvim_win_get_height(win) + 2}
    return {items, selected, row, pos[2], pos[1], cmdline, docs_pos, size}
end

local function update()
    pending = false
    local ok, now = pcall(state)
    if not ok then now = nil end
    if not vim.deep_equal(now, last) then
        last = now
        vim.rpcnotify(0, "gnvim_blink", now or {})
    end
end

local function schedule()
    if not pending then
        pending = true
        vim.schedule(update)
    end
end

vim.api.nvim_set_decoration_provider(vim.api.nvim_create_namespace("gnvim_blink"), {
    on_start = function()
        schedule()
    end,
})

local group = vim.api.nvim_create_augroup("gnvim_blink", {clear = true})
vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = {"BlinkCmpMenuOpen", "BlinkCmpMenuClose", "BlinkCmpMenuPositionUpdate"},
    callback = schedule,
})

local last = {}
local pending = false

local function update()
    pending = false
    local list = {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local ok, win = pcall(vim.api.nvim_buf_get_var, buf, "lsp_floating_preview")
        if ok and type(win) == "number" and vim.api.nvim_win_is_valid(win) then
            local pos = vim.api.nvim_win_get_position(win)
            table.insert(list, {pos[1], pos[2]})
        end
    end

    if not vim.deep_equal(list, last) then
        last = list
        vim.rpcnotify(0, "gnvim_floats", list)
    end
end

vim.api.nvim_set_decoration_provider(vim.api.nvim_create_namespace("gnvim_floats"), {
    on_start = function()
        if not pending then
            pending = true
            vim.schedule(update)
        end
    end,
})
