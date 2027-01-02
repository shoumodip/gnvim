local patterns = {"*.png", "*.jpg", "*.jpeg", "*.gif", "*.bmp"}
local extensions = {png = true, jpg = true, jpeg = true, gif = true, bmp = true}
local group = vim.api.nvim_create_augroup("gnvim_images", {clear = true})

local function claim(buf, path)
    vim.b[buf].gnvim_image = vim.fn.fnamemodify(path, ":p")
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})
    vim.bo[buf].buftype = "nowrite"
    vim.bo[buf].swapfile = false
    vim.bo[buf].modified = false
    vim.bo[buf].modifiable = false
end

local last = nil

local function update()
    local list = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local path = vim.b[vim.api.nvim_win_get_buf(win)].gnvim_image
        if path then
            if vim.wo[win].number then
                vim.wo[win][0].number = false
            end

            if vim.wo[win].relativenumber then
                vim.wo[win][0].relativenumber = false
            end

            if vim.wo[win].signcolumn ~= "no" then
                vim.wo[win][0].signcolumn = "no"
            end

            local info    = vim.fn.getwininfo(win)[1]
            local stat    = vim.uv.fs_stat(path)
            local mt_sec  = (((stat or {}).mtime or {}).sec or 0)
            local mt_nsec = (((stat or {}).mtime or {}).nsec or 0)
            table.insert(list, {path, info.winrow - 1 + info.winbar, info.wincol - 1, info.width, info.height, mt_sec, mt_nsec})
        end
    end

    if not vim.deep_equal(list, last) then
        last = list
        vim.rpcnotify(0, "gnvim_images", list)
    end
end

vim.api.nvim_create_autocmd("BufReadCmd", {
    group = group,
    pattern = patterns,
    callback = function(ev) claim(ev.buf, ev.match) end,
})

vim.api.nvim_create_autocmd("SafeState", {group = group, callback = update})
vim.api.nvim_create_autocmd(
    {"VimEnter", "BufWinEnter", "BufWinLeave", "WinNew", "WinClosed", "WinResized", "VimResized", "TabEnter"},
    {group = group, callback = function() vim.schedule(update) end}
)

for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if vim.api.nvim_buf_is_loaded(buf) and extensions[vim.fn.fnamemodify(name, ":e"):lower()] then
        claim(buf, name)
    end
end

vim.schedule(update)
