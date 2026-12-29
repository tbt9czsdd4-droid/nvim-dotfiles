local function diff_source()
    local summary = vim.b.minidiff_summary
    if not summary or not summary.add then return end

    return {
        added = summary.add,
        modified = summary.change,
        removed = summary.delete,
    }
end

local mc_ns = vim.api.nvim_create_namespace 'nvim.multicursor'

local function multicursor_badge()
    local extra = #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, {})
    return extra > 0 and ('MC ' .. (extra + 1)) or ''
end

-- With cmdheight = 0 nothing else shows that a macro is being recorded.
local function recording()
    local register = vim.fn.reg_recording()
    return register ~= '' and ('REC @' .. register) or ''
end

vim.api.nvim_create_autocmd({ 'RecordingEnter', 'RecordingLeave' }, {
    group = vim.api.nvim_create_augroup('lualine-recording', { clear = true }),
    -- Scheduled because reg_recording() still names the register during RecordingLeave.
    callback = vim.schedule_wrap(function() require('lualine').refresh() end),
})

local function workspace_name()
    local owner = require('config.sessions').owner()
    return owner and vim.fs.basename(owner) or 'Standalone'
end

require('lualine').setup {
    options = {
        theme = 'auto',
        globalstatus = true,
        component_separators = { left = '│', right = '│' },
        section_separators = { left = '', right = '' },
    },
    sections = {
        lualine_a = { 'mode' },
        lualine_b = { 'branch', { 'diff', source = diff_source }, 'diagnostics' },
        lualine_c = {
            workspace_name,
            {
                'filename',
                path = 1,
            },
        },
        lualine_x = {
            { 'encoding', cond = function() return (vim.bo.fileencoding ~= '' and vim.bo.fileencoding or vim.o.encoding) ~= 'utf-8' end },
            { 'fileformat', cond = function() return vim.bo.fileformat ~= 'unix' end },
            'filetype',
        },
        lualine_y = {
            { multicursor_badge, cond = function() return multicursor_badge() ~= '' end },
            recording,
            'searchcount',
            'progress',
        },
        lualine_z = { 'location' },
    },
}
