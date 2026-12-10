local icons = require 'mini.icons'
icons.setup {
    style = vim.g.have_nerd_font and 'glyph' or 'ascii',
}
icons.mock_nvim_web_devicons()

require('mini.surround').setup {
    mappings = {
        add = 'gsa',
        delete = 'gsd',
        replace = 'gsr',
        find = 'gsf',
        find_left = 'gsF',
        highlight = 'gsh',
    },
}

require('mini.ai').setup {
    mappings = {
        around_next = 'aN',
        inside_next = 'iN',
        around_last = 'aL',
        inside_last = 'iL',
    },
}

require('mini.pairs').setup {
    modes = {
        insert = true,
        command = true,
        terminal = false,
    },
}

require('mini.files').setup {
    options = {
        use_as_default_explorer = true,
    },
    windows = {
        preview = true,
        width_focus = 30,
        width_nofocus = 15,
        width_preview = 50,
    },
}

vim.keymap.set('n', '<leader>e', function()
    local path = vim.api.nvim_buf_get_name(0)
    local MiniFiles = require 'mini.files'

    -- Terminal, grug-far and other special buffers have names that aren't paths.
    if path == '' or not vim.uv.fs_stat(path) then path = vim.uv.cwd() end
    MiniFiles.open(path, false)
end, { desc = 'Open mini.files' })

local diff = require 'mini.diff'
diff.setup {
    view = {
        style = 'sign',
    },
}

vim.keymap.set('n', '<leader>ud', function() diff.toggle_overlay() end, { desc = 'Toggle diff overlay' })

local clue = require 'mini.clue'
clue.setup {
    triggers = {
        { mode = { 'n', 'x' }, keys = '<Leader>' },
        { mode = { 'n', 'x' }, keys = '[' },
        { mode = { 'n', 'x' }, keys = ']' },
        { mode = { 'n', 'x' }, keys = 'g' },
        { mode = { 'n', 'x' }, keys = 'z' },
        { mode = 'n', keys = 'q' },
        { mode = 'n', keys = '<C-w>' },
        { mode = { 'n', 'x' }, keys = "'" },
        { mode = { 'n', 'x' }, keys = '`' },
        { mode = { 'n', 'x' }, keys = '"' },
        { mode = { 'i', 'c' }, keys = '<C-r>' },
    },
    clues = {
        { mode = { 'n', 'x' }, keys = '<Leader>b', desc = '+buffer' },
        { mode = { 'n', 'x' }, keys = '<Leader>c', desc = '+code' },
        { mode = { 'n', 'x' }, keys = '<Leader>f', desc = '+file/find' },
        { mode = { 'n', 'x' }, keys = '<Leader>g', desc = '+git' },
        { mode = { 'n', 'x' }, keys = 'gs', desc = '+surround' },
        { mode = { 'n', 'x' }, keys = '<Leader>q', desc = '+quit/session' },
        { mode = { 'n', 'x' }, keys = '<Leader>s', desc = '+search' },
        { mode = { 'n', 'x' }, keys = '<Leader>u', desc = '+ui/toggles' },
        { mode = { 'n', 'x' }, keys = 'zq', desc = 'Multicursor at motion' },
        { mode = 'n', keys = 'gQ', desc = 'Restore last multicursors' },
        { mode = 'n', keys = 'q=', desc = 'Toggle multicursor follow' },
        { mode = { 'n', 'x' }, keys = '[C', desc = 'Previous multicursor' },
        { mode = { 'n', 'x' }, keys = ']C', desc = 'Next multicursor' },
        clue.gen_clues.square_brackets(),
        clue.gen_clues.g(),
        clue.gen_clues.z(),
        clue.gen_clues.windows(),
        clue.gen_clues.marks(),
        clue.gen_clues.registers(),
    },
    window = {
        delay = 300,
    },
}

require('mini.move').setup {
    mappings = {
        left = '<M-h>',
        right = '<M-l>',
        down = '<M-j>',
        up = '<M-k>',
        line_left = '<M-h>',
        line_right = '<M-l>',
        line_down = '<M-j>',
        line_up = '<M-k>',
    },
}

local hipatterns = require 'mini.hipatterns'
hipatterns.setup {
    highlighters = {
        fixme = { pattern = '%f[%w]()FIXME()%f[%W]', group = 'MiniHipatternsFixme' },
        hack = { pattern = '%f[%w]()HACK()%f[%W]', group = 'MiniHipatternsHack' },
        todo = { pattern = '%f[%w]()TODO()%f[%W]', group = 'MiniHipatternsTodo' },
        note = { pattern = '%f[%w]()NOTE()%f[%W]', group = 'MiniHipatternsNote' },
        hex_color = hipatterns.gen_highlighter.hex_color(),
    },
}

-- Avoid extra redraw traffic over SSH. Snacks also disables animations
-- buffer-locally whenever its big-file mode is active.
if vim.g.is_ssh then return end

local animate = require 'mini.animate'
local max_animated_scroll = 1000

local function should_animate_scroll(total_scroll)
    local mode = vim.api.nvim_get_mode().mode:sub(1, 1)

    -- Animated scrolling can move the cursor between chunks of a bracketed
    -- paste, causing multiline terminal pastes to be inserted out of order.
    if mode == 'i' or mode == 'R' then return false end

    return total_scroll > 1 and total_scroll <= max_animated_scroll
end

animate.setup {
    cursor = {
        enable = true,
        timing = animate.gen_timing.linear { duration = 100, unit = 'total' },
    },
    scroll = {
        enable = true,
        timing = animate.gen_timing.linear { duration = 100, unit = 'total' },
        -- Large jumps require many expensive redraws and can leave `gg`/`G`
        -- partway through the file when the animation is interrupted.
        subscroll = animate.gen_subscroll.equal {
            predicate = should_animate_scroll,
        },
    },
    -- Keep this disabled. It previously triggered the WezTerm resize/statusline bug.
    resize = {
        enable = false,
    },
    open = {
        enable = true,
        timing = animate.gen_timing.linear { duration = 100, unit = 'total' },
    },
    close = {
        enable = true,
        timing = animate.gen_timing.linear { duration = 100, unit = 'total' },
    },
}
