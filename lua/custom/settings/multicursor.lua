-- Clear all built-in multicursors in the current buffer (Neovim 0.13+)
-- See `:help multicursor`. Use `gQ` to restore the cleared cursors.
local function multicursor_clear()
  local ns = vim.api.nvim_create_namespace 'nvim.multicursor'
  vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
end

vim.api.nvim_create_user_command('MultiCursorClear', multicursor_clear, { desc = 'Clear all multicursors in the current buffer' })
