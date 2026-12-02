return {
  -- lualine
  {
    'nvim-lualine/lualine.nvim',
    enabled = true,
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    options = { theme = 'tokyonight' },
    config = function()
      -- Define the statusline function for showing our custom yank behavior toggle
      -- defined in lua/settings/yank-config.lua

      -- Update lualine on mode change and macro recording
      vim.api.nvim_create_autocmd({ 'ModeChanged', 'RecordingEnter', 'RecordingLeave' }, {
        callback = function()
          require('lualine').refresh()
        end,
      })

      function preserve_yank_status()
        if vim.g.preserve_yank_enabled == true then
          return '📋' -- Display the clipboard icon when enabled
        else
          return '' -- Return nothing when it's disabled
        end
      end

      require('lualine').setup({
        options = {
          icons_enabled = true,
          theme = 'auto',
          component_separators = { left = '|', right = '|' },
          section_separators = { left = '', right = '' },
          disabled_filetypes = {
            statusline = {},
            winbar = {},
          },
          ignore_focus = {},
          always_divide_middle = true,
          globalstatus = true,
          refresh = {
            statusline = 1000,
            tabline = 1000,
            winbar = 1000,
          },
        },
        sections = {
          -- lualine_a = { 'mode' },
          lualine_a = {
            {
              'mode',
              fmt = function(str)
                local mode_map = {
                  ['NORMAL'] = 'N',
                  ['INSERT'] = 'I',
                  ['VISUAL'] = 'V',
                  ['V-LINE'] = 'VL',
                  ['V-BLOCK'] = 'VB',
                  ['COMMAND'] = 'C',
                  ['REPLACE'] = 'R',
                  ['V-REPLACE'] = 'VR',
                  ['EX'] = 'EX',
                  ['SELECT'] = 'S',
                  ['S-LINE'] = 'SL',
                  ['S-BLOCK'] = 'SB',
                  ['TERMINAL'] = 'T',
                  ['O-PENDING'] = 'OP',
                  ['MORE'] = 'M',
                  ['CONFIRM'] = 'CF',
                  ['SHELL'] = 'SH',
                }
                return mode_map[str] or str
              end,
              color = { gui = 'bold' },
            },
          },
          lualine_b = { 'branch', 'diff' }, -- 'diagnostics'
          lualine_c = { 'filename' },
          lualine_x = {
            {
              function()
                return preserve_yank_status()
              end,
            },
            'encoding',
            'fileformat',
            'filetype',
          },
          lualine_y = { 'progress' },
          lualine_z = { 'location' },
        },
        inactive_sections = {
          lualine_a = {},
          lualine_b = {},
          lualine_c = { 'filename' },
          lualine_x = { 'location' },
          lualine_y = {},
          lualine_z = {},
        },
        tabline = {},
        winbar = {},
        inactive_winbar = {},
        extensions = {},
      })
    end,
  },
}
