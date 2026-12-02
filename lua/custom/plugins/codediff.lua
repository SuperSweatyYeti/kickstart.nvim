-- lua/custom/plugins/codediff.lua
-- VSCode-style git changes explorer: a tree of ONLY the files that changed in
-- the current git repo, with a side-by-side diff (original left, modified right)
-- of whichever file the cursor is on.
--
-- Usage:
--   <leader>gd  open the changes explorer (same as :CodeDiff)
--   j / k       move through files; the diff follows the cursor
--   <CR>        open the diff for the file under the cursor
--   ]c / [c     next / previous hunk      ]f / [f  next / previous file
--   do / dp     pull / push a hunk (like vimdiff)
--   -           stage / unstage file      X        discard file changes
--   i           toggle list / tree view   R        refresh
--   <leader>ge  toggle the explorer       <leader>gf focus the explorer
--   g?          show all keymaps          q        close the diff tab
--
-- Other handy forms: :CodeDiff main (compare against a branch),
-- :CodeDiff --staged, :CodeDiff history %, :CodeDiff file HEAD
-- Docs: https://github.com/esmuellert/codediff.nvim
-- A small prebuilt diff library is downloaded on first use (:CodeDiff install
-- re-runs it if that fails).
return {
  {
    'esmuellert/codediff.nvim',
    cmd = 'CodeDiff',
    keys = {
      { '<leader>gd', '<cmd>CodeDiff<cr>', desc = '[g]it [d]iff explorer (changed files)' },
    },
    opts = {
      diff = {
        layout = 'side-by-side',
        original_position = 'left',
      },
      explorer = {
        position = 'left',
        width = 40,
        view_mode = 'tree', -- folder tree instead of a flat list (toggle with i)
        initial_focus = 'explorer',
        -- j/k/Up/Down in the explorer also open the file under the cursor,
        -- so the diff follows the highlighted file
        auto_open_on_cursor = true,
        focus_on_select = false, -- stay in the explorer after <CR>
      },
      keymaps = {
        view = {
          -- Defaults are <leader>b / <leader>e, which would shadow the
          -- [b]uffers group and the diagnostic float inside the diff tab
          toggle_explorer = '<leader>ge',
          focus_explorer = '<leader>gf',
        },
      },
    },
    config = function(_, opts)
      require('codediff').setup(opts)

      -- which-key labels. Entries without a mapping only label keys that
      -- exist, so the in-tab keys (ge/gf, <leader>h*) show up only inside the
      -- CodeDiff tab, where the plugin maps them on its own buffers
      require('which-key').add {
        { mode = { 'n' }, { '<leader>g', group = '[g]it', hidden = false } },
        { mode = { 'n' }, { '<leader>gd', desc = '[g]it [d]iff explorer (changed files)' } },
        { mode = { 'n' }, { '<leader>ge', desc = '[g]it diff toggle [e]xplorer' } },
        { mode = { 'n' }, { '<leader>gf', desc = '[g]it diff [f]ocus explorer' } },
        { mode = { 'n' }, { '<leader>h', group = '[h]unk (CodeDiff)', hidden = false } },
        { mode = { 'n' }, { '<leader>hs', desc = '[h]unk [s]tage' } },
        { mode = { 'n' }, { '<leader>hu', desc = '[h]unk [u]nstage' } },
        { mode = { 'n' }, { '<leader>hr', desc = '[h]unk [r]eset (discard)' } },
      }
    end,
  },
}
-- vim: ts=2 sts=2 sw=2 et
