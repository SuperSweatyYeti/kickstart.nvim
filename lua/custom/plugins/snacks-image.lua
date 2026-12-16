-- Turn images on or off. This only affects images: snacks.nvim itself stays
-- installed, since Yazi uses it too. Restart Neovim after changing it.
-- Show images inside Markdown files, and when opening an image file.
-- Needs ImageMagick for anything other than PNG. Troubleshoot: :checkhealth snacks
local enabled = false
return {
  {
    'folke/snacks.nvim',
    enabled = enabled,
    lazy = false,
    priority = 1000,
    init = function()
      -- snacks doesn't know Rex by name. Its terminal is built on Ghostty's, so use
      -- the same settings, and send the image data itself rather than a file path so
      -- that it also works when the Rex app is on another computer.
      if enabled and vim.env.REX_BLOCK and not vim.env.TMUX then
        vim.env.SNACKS_GHOSTTY = 'true'
        vim.env.SNACKS_SSH = 'true'
      end
    end,
    opts = {
      image = {
        enabled = enabled,
        doc = {
          inline = true, -- false shows the image in a popup under the cursor instead
          max_width = 60,
          max_height = 20,
        },
      },
    },
  },
}
