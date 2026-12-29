local project_root = require('config.project').root

-- Avoid extra redraw traffic over SSH; mini.animate stays off there too.
if vim.g.is_ssh then vim.g.snacks_animate = false end

require('snacks').setup {
    bigfile = {
        enabled = true,
        size = 5 * 1024 * 1024,
    },
    picker = {
        sources = {
            files = {
                hidden = true,
            },
            grep = {
                hidden = true,
            },
        },
    },
    indent = {
        enabled = true,
    },
    scope = {
        enabled = true,
    },
}

vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('bigfile-integrations', { clear = true }),
    pattern = 'bigfile',
    callback = function(event)
        vim.b[event.buf].minidiff_disable = true
        vim.b[event.buf].minihipatterns_disable = true
        vim.b[event.buf].snacks_indent = false
        vim.b[event.buf].snacks_scope = false
    end,
    desc = 'Disable remaining expensive integrations for big files',
})

local map = vim.keymap.set

local function pick_files(cwd) Snacks.picker.files { cwd = cwd } end
local function grep(cwd) Snacks.picker.grep { cwd = cwd } end

local function selection_or_word()
    local mode = vim.fn.mode()
    if mode == 'v' or mode == 'V' or mode == '\22' then
        return vim.trim(table.concat(vim.fn.getregion(vim.fn.getpos 'v', vim.fn.getpos '.', { type = mode }), '\n'))
    end

    return vim.fn.expand '<cword>'
end

local function grep_selection()
    Snacks.picker.grep {
        cwd = project_root(),
        regex = false,
        search = selection_or_word(),
    }
end

local function buffer_lines()
    local notified = false
    Snacks.picker.pick {
        title = 'Grep open buffers',
        finder = function()
            local items = {}
            local skipped = 0
            local max_size = Snacks.config.bigfile.size

            for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
                if vim.bo[buffer].buflisted and vim.bo[buffer].buftype == '' then
                    local file = vim.api.nvim_buf_get_name(buffer)
                    local loaded = vim.api.nvim_buf_is_loaded(buffer)
                    local size = loaded and vim.api.nvim_buf_get_offset(buffer, vim.api.nvim_buf_line_count(buffer)) or vim.fn.getfsize(file)
                    if vim.bo[buffer].filetype == 'bigfile' or size > max_size then
                        skipped = skipped + 1
                    else
                        vim.fn.bufload(buffer)
                        -- Loading can also identify minified files as big files.
                        if vim.bo[buffer].filetype == 'bigfile' then
                            skipped = skipped + 1
                        else
                            for line_number, line in ipairs(vim.api.nvim_buf_get_lines(buffer, 0, -1, false)) do
                                table.insert(items, {
                                    buf = buffer,
                                    file = file,
                                    line = line,
                                    pos = { line_number, 0 },
                                    text = file .. ' ' .. line,
                                })
                            end
                        end
                    end
                end
            end

            if skipped > 0 and not notified then
                notified = true
                vim.schedule(function() vim.notify(('Buffer search skipped %d large buffer(s)'):format(skipped)) end)
            end
            return items
        end,
        format = 'file',
        show_empty = true,
    }
end

map('n', '<leader><space>', function() Snacks.picker.smart { cwd = project_root(), filter = { cwd = true } } end, { desc = 'Smart search (workspace)' })
map('n', '<leader>/', function() grep(project_root()) end, { desc = 'Grep project' })
map('n', '<leader>,', function() Snacks.picker.buffers() end, { desc = 'Buffers' })
map('n', '<leader>:', function() Snacks.picker.command_history() end, { desc = 'Command history' })
map('n', '<leader>ff', function() pick_files(project_root()) end, { desc = 'Find files (project)' })
map('n', '<leader>fF', function() pick_files(vim.uv.cwd()) end, { desc = 'Find files (cwd)' })
map('n', '<leader>fc', function() pick_files(vim.fn.stdpath 'config') end, { desc = 'Find config file' })
map('n', '<leader>fg', function() Snacks.picker.git_files() end, { desc = 'Find Git files' })
map(
    'n',
    '<leader>fr',
    function() Snacks.picker.recent { cwd = project_root(), filter = { cwd = true, paths = false } } end,
    { desc = 'Recent files (workspace)' }
)
map('n', '<leader>fR', function() Snacks.picker.recent { filter = false } end, { desc = 'Recent files' })
map('n', '<leader>fp', function() require('config.sessions').select() end, { desc = 'All folders' })
map('n', '<leader>sR', function() Snacks.picker.resume() end, { desc = 'Resume picker' })
map('n', '<leader>sg', function() grep(project_root()) end, { desc = 'Grep project' })
map('n', '<leader>sG', function() grep(vim.uv.cwd()) end, { desc = 'Grep cwd' })
map('n', '<leader>sb', function() Snacks.picker.lines() end, { desc = 'Buffer lines' })
map('n', '<leader>sB', buffer_lines, { desc = 'Grep open buffers' })
map({ 'n', 'x' }, '<leader>sw', grep_selection, { desc = 'Search word/selection' })
map(
    'n',
    '<leader>st',
    function() Snacks.picker.grep { cwd = project_root(), search = [[\b(TODO|FIXME|HACK|NOTE)\b]], regex = true } end,
    { desc = 'Search TODOs' }
)
map('n', '<leader>s"', function() Snacks.picker.registers() end, { desc = 'Registers' })
map('n', '<leader>sa', function() Snacks.picker.autocmds() end, { desc = 'Autocommands' })
map('n', '<leader>sc', function() Snacks.picker.command_history() end, { desc = 'Command history' })
map('n', '<leader>sC', function() Snacks.picker.commands() end, { desc = 'Commands' })
map('n', '<leader>sd', function() Snacks.picker.diagnostics { filter = { cwd = false } } end, { desc = 'Diagnostics' })
map('n', '<leader>sD', function() Snacks.picker.diagnostics_buffer() end, { desc = 'Buffer diagnostics' })
map('n', '<leader>sh', function() Snacks.picker.help() end, { desc = 'Help pages' })
map('n', '<leader>sk', function() Snacks.picker.keymaps() end, { desc = 'Keymaps' })
map('n', '<leader>sm', function() Snacks.picker.marks() end, { desc = 'Marks' })
map('n', '<leader>?', function() Snacks.picker.keymaps { global = false } end, { desc = 'Buffer-local keymaps' })
-- Only these shells are bottom splits; lazygit and blame keep their floats.
-- Only they leave with <C-h/j/k/l>, which programs in floats (and other terminals) need themselves.
local terminal_win = { position = 'bottom', border = 'top', height = 0.3, keys = {} }
for key, direction in pairs { h = 'left', j = 'lower', k = 'upper', l = 'right' } do
    terminal_win.keys['window_' .. direction] = {
        '<C-' .. key .. '>',
        function() return [[<C-\><C-n><C-w>]] .. key end,
        mode = 't',
        expr = true,
        desc = 'Go to ' .. direction .. ' window',
    }
end
map('n', '<leader>ft', function() Snacks.terminal.toggle(nil, { cwd = project_root(), win = terminal_win }) end, { desc = 'Terminal (project root)' })
map('n', '<leader>fT', function() Snacks.terminal.toggle(nil, { cwd = vim.uv.cwd(), win = terminal_win }) end, { desc = 'Terminal (cwd)' })
map('n', '<leader>gs', function() Snacks.picker.git_status { cwd = project_root() } end, { desc = 'Git status (workspace)' })
map('n', '<leader>gd', function() Snacks.picker.git_diff { cwd = project_root() } end, { desc = 'Git diff (workspace)' })
map('n', '<leader>gl', function() Snacks.picker.git_log { cwd = project_root() } end, { desc = 'Git history (workspace)' })
map('n', '<leader>gf', function() Snacks.picker.git_log_file() end, { desc = 'Git history (current file)' })
map('n', '<leader>gg', function() Snacks.lazygit { cwd = project_root() } end, { desc = 'Lazygit (workspace)' })
map('n', '<leader>gb', function() Snacks.git.blame_line() end, { desc = 'Blame line' })
map({ 'n', 'x' }, '<leader>gB', function()
    Snacks.gitbrowse {
        what = 'permalink',
        -- Over SSH a browser would open on the remote host; copy the link instead.
        notify = not vim.g.is_ssh,
        open = vim.g.is_ssh and function(url)
            vim.fn.setreg('+', url)
            vim.notify('Copied ' .. url)
        end or nil,
    }
end, { desc = 'Git permalink (copied over SSH)' })
