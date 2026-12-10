local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

-- Keep as a fallback for NFS/SSHFS where OS fs-watchers behind autoread may not fire.
autocmd({ 'FocusGained', 'TermClose', 'TermLeave' }, {
    group = augroup('kickstart-checktime', { clear = true }),
    callback = function()
        if vim.o.buftype ~= 'nofile' then vim.cmd 'checktime' end
    end,
})

autocmd('BufReadPost', {
    group = augroup('kickstart-last-location', { clear = true }),
    callback = function(event)
        local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
        local line_count = vim.api.nvim_buf_line_count(event.buf)
        if mark[1] > 0 and mark[1] <= line_count then pcall(vim.api.nvim_win_set_cursor, 0, mark) end
    end,
})

-- Flash yanked and pasted text, and keep the cursor where single-cursor yanks started (see `y` in keymaps.lua).
local mc_ns = vim.api.nvim_create_namespace 'nvim.multicursor'
local yank = augroup('yank-feedback', { clear = true })
autocmd({ 'TextYankPost', 'TextPutPost' }, {
    group = yank,
    callback = function(event)
        vim.hl.hl_op { timeout = 300 }
        if event.event ~= 'TextYankPost' then return end
        local cursor = vim.w.yank_cursor
        vim.w.yank_cursor = nil
        local has_mc = vim.v.cascading or #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0
        if cursor and vim.v.event.operator == 'y' and not has_mc then pcall(vim.api.nvim_win_set_cursor, 0, cursor) end
    end,
})
-- A cancelled yank (`y<Esc>`) must not move the cursor on a later one.
autocmd('ModeChanged', {
    group = yank,
    pattern = 'no*:*',
    callback = function() vim.w.yank_cursor = nil end,
})
