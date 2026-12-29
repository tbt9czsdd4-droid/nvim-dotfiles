local map = vim.keymap.set
local mc_ns = vim.api.nvim_create_namespace 'nvim.multicursor'

map('n', '<Esc>', function()
    vim.cmd.nohlsearch()
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end, { desc = 'Clear search highlight and multicursors' })

-- After `*` or `/`, change every search match live with multicursors (whole buffer in Normal,
-- selection in Visual), leaving the clipboard untouched and clearing cursors on the first <Esc>.
local mc_replace_group = vim.api.nvim_create_augroup('multicursor-search-replace', { clear = true })
map({ 'n', 'x' }, '<leader>sn', function()
    local pattern = vim.fn.getreg '/'
    if pattern == '' or vim.fn.search(pattern, 'nw') == 0 then
        vim.schedule(function() vim.notify('No matches for current search', vim.log.levels.INFO) end)
        return ''
    end
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_clear_autocmds { group = mc_replace_group }
    vim.api.nvim_create_autocmd('InsertLeave', {
        group = mc_replace_group,
        buffer = buf,
        once = true,
        callback = function()
            vim.schedule(function()
                if vim.api.nvim_buf_is_valid(buf) then vim.api.nvim_buf_clear_namespace(buf, mc_ns, 0, -1) end
                vim.cmd.nohlsearch()
            end)
        end,
    })
    vim.schedule(function()
        if vim.api.nvim_get_mode().mode:sub(1, 1) ~= 'i' then vim.api.nvim_clear_autocmds { group = mc_replace_group } end
    end)
    return 'zqngv"_c'
end, { expr = true, remap = false, desc = 'Change all search matches' })

map({ 'n', 'x' }, 'j', "v:count == 0 ? 'gj' : 'j'", {
    expr = true,
    silent = true,
    desc = 'Down',
})
map({ 'n', 'x' }, 'k', "v:count == 0 ? 'gk' : 'k'", {
    expr = true,
    silent = true,
    desc = 'Up',
})

map('n', '<C-h>', '<C-w>h', { desc = 'Focus left window' })
map('n', '<C-j>', '<C-w>j', { desc = 'Focus lower window' })
map('n', '<C-k>', '<C-w>k', { desc = 'Focus upper window' })
map('n', '<C-l>', '<C-w>l', { desc = 'Focus right window' })

map('n', '<C-Up>', '<cmd>resize +2<cr>', { desc = 'Increase window height' })
map('n', '<C-Down>', '<cmd>resize -2<cr>', { desc = 'Decrease window height' })
map('n', '<C-Left>', '<cmd>vertical resize -2<cr>', { desc = 'Decrease window width' })
map('n', '<C-Right>', '<cmd>vertical resize +2<cr>', { desc = 'Increase window width' })

map('n', '<leader>bb', '<cmd>buffer #<cr>', { desc = 'Other buffer' })
map('n', '<leader>bd', function() Snacks.bufdelete() end, { desc = 'Delete buffer' })
map('n', '<leader>bo', function() Snacks.bufdelete.other() end, { desc = 'Delete other buffers' })

map({ 'n', 'i', 'x', 's' }, '<C-s>', '<cmd>write<cr><Esc>', { desc = 'Save file' })
map('n', '<leader>qq', '<cmd>qa<cr>', { desc = 'Quit all' })
map('n', '<leader>qx', function() require('config.sessions').reset_to_starter() end, { desc = 'Close everything and open dashboard' })
map('n', '<leader>qX', function() require('config.sessions').restart_to_starter() end, { desc = 'Reload Neovim and open dashboard' })
map('n', '<leader>qs', function() require('config.sessions').restore_current() end, { desc = 'Restore current folder' })
map('n', '<leader>qS', function() require('config.sessions').select() end, { desc = 'All folders' })
map('n', '<leader>ql', function() require('config.sessions').restore_last() end, { desc = 'Open most recent folder' })
map('n', '<leader>qd', function() require('config.sessions').detach() end, { desc = "Don't save current session" })
map('n', '<leader>qD', function() require('config.sessions').delete_current() end, { desc = 'Delete current session' })

local function jump_to_diagnostic(count)
    vim.diagnostic.jump {
        count = count,
        on_jump = function(_, bufnr) vim.diagnostic.open_float { bufnr = bufnr, scope = 'cursor', focus = false } end,
    }
end
map('n', '[d', function() jump_to_diagnostic(-1) end, { desc = 'Previous diagnostic' })
map('n', ']d', function() jump_to_diagnostic(1) end, { desc = 'Next diagnostic' })

map('n', '<leader>cd', vim.diagnostic.open_float, { desc = 'Line diagnostics' })

map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

map('i', '<C-c>', '<Esc>', {
    desc = 'Leave insert mode',
})

-- Only yanking copies: deleting, changing and pasting over a selection leave
-- the clipboard alone, unless a register is named (`"add`).
for _, key in ipairs { 'd', 'D', 'c', 'C', 'x', 'X', '<Del>' } do
    map({ 'n', 'x' }, key, function()
        local register = vim.v.register
        -- With 'unnamedplus' a plain delete reports `+`, but `"` before the first command of a
        -- session, inside `:g ... normal`, and without a clipboard provider.
        local unnamed = register == '"' or register == '+' and vim.o.clipboard:find 'unnamedplus'
        return (unnamed and '"_' or '') .. key
    end, { expr = true, desc = (key:lower() == 'c' and 'Change' or 'Delete') .. ' without copying' })
end
map({ 'n', 'x' }, '<leader>d', '"+d', { desc = 'Cut to clipboard' })
map('x', 'p', 'P', { desc = 'Paste without copying selection' })

-- Remember where a single-cursor yank started; the TextYankPost autocmd moves the cursor back.
map({ 'n', 'x' }, 'y', function()
    if vim.v.cascading or #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0 then
        vim.w.yank_cursor = nil
    else
        vim.w.yank_cursor = vim.api.nvim_win_get_cursor(0)
    end
    return 'y'
end, { expr = true, desc = 'Yank' })

-- Built-in Neovim 0.13 optional packages, loaded on demand with zero startup cost.
local function open_undotree()
    vim.cmd.packadd 'nvim.undotree'
    require('undotree').open()
end
map('n', '<leader>su', open_undotree, { desc = 'Undo tree' })
vim.api.nvim_create_user_command('Undotree', open_undotree, { desc = 'Toggle built-in undo tree' })

if vim.o.diff then
    vim.cmd.packadd 'nvim.difftool'
else
    vim.api.nvim_create_user_command('DiffTool', function(opts)
        vim.api.nvim_del_user_command 'DiffTool'
        vim.cmd.packadd 'nvim.difftool'
        vim.api.nvim_cmd({ cmd = 'DiffTool', args = opts.fargs }, {})
    end, { nargs = '*', complete = 'file', desc = 'Compare two files or directories' })
end
