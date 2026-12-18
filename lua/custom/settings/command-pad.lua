-- Command pad: type multi-line Ex (Vimscript) or Lua in a popup, run it, and read all of its
-- output in a second popup underneath. Commands run in the window you opened the pad from.
--
--   <leader>:      open / close the pad (also :CommandPad)
--   <C-s>          run the whole pad (normal or insert mode)
--   <CR>           run the whole pad (normal) / run the selection (visual)
--   <C-t>          switch between Vimscript and Lua
--   <Tab>          jump between the input and the output popups (normal)
--   <C-l>          clear the output
--   q / <Esc>      close (normal)
--
-- Output keeps a history of runs, newest at the bottom. In Lua, a lone expression is
-- printed (`vim.fn.getcwd()` works like `:lua =vim.fn.getcwd()`).
-- vim.notify messages go to your notifier (noice) instead of the output popup.

local M = {
  input_buf = nil,
  output_buf = nil,
  input_win = nil,
  output_win = nil,
  target_win = nil,
  lang = 'vim', -- 'vim' or 'lua'
}

local ns = vim.api.nvim_create_namespace 'command_pad'

local function valid_buf(buf)
  return buf and vim.api.nvim_buf_is_valid(buf)
end

local function valid_win(win)
  return win and vim.api.nvim_win_is_valid(win)
end

local function scratch(name)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'hide'
  vim.bo[buf].swapfile = false
  pcall(vim.api.nvim_buf_set_name, buf, name)
  return buf
end

local function input_title()
  return (' Command pad · %s  <C-s> run · <C-t> %s · <Tab> output · q close '):format(
    M.lang == 'lua' and 'Lua' or 'Vimscript',
    M.lang == 'lua' and 'Vimscript' or 'Lua'
  )
end

local function set_lang(lang)
  M.lang = lang
  if valid_buf(M.input_buf) then
    vim.bo[M.input_buf].filetype = lang
  end
  if valid_win(M.input_win) then
    vim.api.nvim_win_set_config(M.input_win, { title = input_title(), title_pos = 'center' })
  end
end

-- Append one run's result to the output popup and scroll to it.
local function show_output(source_lines, output, err)
  local buf = M.output_buf
  local header = ('── %s · %s ─────'):format(os.date '%H:%M:%S', M.lang == 'lua' and 'Lua' or 'Vimscript')
  local lines = { header }
  for _, l in ipairs(source_lines) do
    table.insert(lines, '> ' .. l)
  end
  local out_start = #lines
  if output and output ~= '' then
    vim.list_extend(lines, vim.split(output:gsub('^\n+', ''), '\n', { plain = true }))
  end
  if err then
    vim.list_extend(lines, vim.split(err, '\n', { plain = true }))
  end
  if #lines == out_start then
    table.insert(lines, '(no output)')
  end
  table.insert(lines, '')

  local first = vim.api.nvim_buf_line_count(buf)
  if first == 1 and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == '' then
    first = 0
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, first, -1, false, lines)
  vim.bo[buf].modifiable = false

  vim.api.nvim_buf_set_extmark(buf, ns, first, 0, { line_hl_group = 'Title' })
  for i = first + 1, first + #source_lines do
    vim.api.nvim_buf_set_extmark(buf, ns, i, 0, { line_hl_group = 'Comment' })
  end
  if err then
    for i = first + out_start, first + #lines - 2 do
      vim.api.nvim_buf_set_extmark(buf, ns, i, 0, { line_hl_group = 'ErrorMsg' })
    end
  end

  -- Scroll so the newest run's header is at the top of the output popup.
  if valid_win(M.output_win) then
    vim.api.nvim_win_set_cursor(M.output_win, { first + 1, 0 })
    vim.api.nvim_win_call(M.output_win, function()
      vim.cmd 'normal! zt'
    end)
  end
end

local function run_lua(src)
  local chunk, err = load('return ' .. src, '=command-pad')
  if not chunk then
    chunk, err = load(src, '=command-pad')
  end
  if not chunk then
    return '', err
  end

  local result
  _G.__command_pad_run = function()
    result = vim.F.pack_len(pcall(chunk))
    if result[1] and result.n > 1 then
      for i = 2, result.n do
        vim.print(result[i])
      end
    end
  end
  local ok, out = pcall(vim.api.nvim_exec2, 'lua _G.__command_pad_run()', { output = true })
  _G.__command_pad_run = nil
  if not ok then
    return '', out
  end
  if result and not result[1] then
    return out.output, tostring(result[2])
  end
  return out.output, nil
end

local function run_vim(src)
  local ok, out = pcall(vim.api.nvim_exec2, src, { output = true })
  if not ok then
    -- "…nvim_exec2() called at …, line 1: Vim(echo):E121: …" -> "line 1: E121: …"
    local line, msg = tostring(out):match '(line %d+): Vim[^:]*:(.*)$'
    return '', line and (line .. ': ' .. msg) or tostring(out)
  end
  return out.output, nil
end

local function run(lines)
  -- Drop leading/trailing blank lines so they don't clutter the output log.
  while #lines > 0 and lines[1]:match '^%s*$' do
    table.remove(lines, 1)
  end
  while #lines > 0 and lines[#lines]:match '^%s*$' do
    table.remove(lines)
  end
  if #lines == 0 then
    return
  end

  local src = table.concat(lines, '\n')
  local target = valid_win(M.target_win) and M.target_win or vim.api.nvim_get_current_win()
  local output, err
  vim.api.nvim_win_call(target, function()
    if M.lang == 'lua' then
      output, err = run_lua(src)
    else
      output, err = run_vim(src)
    end
  end)
  show_output(lines, output, err)
end

local function run_all()
  run(vim.api.nvim_buf_get_lines(M.input_buf, 0, -1, false))
end

local function run_selection()
  local s, e = vim.fn.line 'v', vim.fn.line '.'
  if s > e then
    s, e = e, s
  end
  vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'nx', false)
  run(vim.api.nvim_buf_get_lines(M.input_buf, s - 1, e, false))
end

local function clear_output()
  vim.bo[M.output_buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.output_buf, 0, -1, false, {})
  vim.bo[M.output_buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(M.output_buf, ns, 0, -1)
end

function M.close()
  for _, win in ipairs { M.input_win, M.output_win } do
    if valid_win(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
  M.input_win, M.output_win = nil, nil
  if valid_win(M.target_win) then
    vim.api.nvim_set_current_win(M.target_win)
  end
end

local function setup_buffers()
  if not valid_buf(M.input_buf) then
    M.input_buf = scratch 'command-pad://input'
    vim.bo[M.input_buf].filetype = M.lang
  end
  if not valid_buf(M.output_buf) then
    M.output_buf = scratch 'command-pad://output'
    vim.bo[M.output_buf].modifiable = false
    vim.bo[M.output_buf].filetype = 'commandpadoutput'
  end

  for _, buf in ipairs { M.input_buf, M.output_buf } do
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, nowait = true, silent = true, desc = 'Command pad: ' .. desc })
    end
    map({ 'n', 'i' }, '<C-s>', function()
      vim.cmd.stopinsert()
      run_all()
    end, 'run')
    map({ 'n', 'i' }, '<C-t>', function()
      set_lang(M.lang == 'lua' and 'vim' or 'lua')
    end, 'switch language')
    map({ 'n', 'i' }, '<C-l>', clear_output, 'clear output')
    map('n', 'q', M.close, 'close')
    map('n', '<Esc>', M.close, 'close')
    map('n', '<Tab>', function()
      local other = vim.api.nvim_get_current_win() == M.input_win and M.output_win or M.input_win
      if valid_win(other) then
        vim.api.nvim_set_current_win(other)
      end
    end, 'switch popup')
  end
  vim.keymap.set('n', '<CR>', run_all, { buffer = M.input_buf, desc = 'Command pad: run' })
  vim.keymap.set('x', '<CR>', run_selection, { buffer = M.input_buf, desc = 'Command pad: run selection' })
end

function M.open()
  if valid_win(M.input_win) then
    vim.api.nvim_set_current_win(M.input_win)
    return
  end
  M.target_win = vim.api.nvim_get_current_win()
  setup_buffers()

  local width = math.min(math.floor(vim.o.columns * 0.8), 140)
  local avail = vim.o.lines - vim.o.cmdheight - 6
  local input_h = math.max(5, math.floor(avail * 0.35))
  local output_h = math.max(5, avail - input_h)
  local col = math.floor((vim.o.columns - width) / 2)
  local row = 1

  M.input_win = vim.api.nvim_open_win(M.input_buf, true, {
    relative = 'editor',
    row = row,
    col = col,
    width = width,
    height = input_h,
    border = 'rounded',
    title = input_title(),
    title_pos = 'center',
    style = 'minimal',
  })
  M.output_win = vim.api.nvim_open_win(M.output_buf, false, {
    relative = 'editor',
    row = row + input_h + 2,
    col = col,
    width = width,
    height = output_h,
    border = 'rounded',
    title = ' Output  <C-l> clear ',
    title_pos = 'center',
    style = 'minimal',
  })
  vim.wo[M.input_win].number = true
  vim.wo[M.output_win].wrap = true

  -- Closing either popup (e.g. with :q) closes both.
  local group = vim.api.nvim_create_augroup('command_pad_close', { clear = true })
  vim.api.nvim_create_autocmd('WinClosed', {
    group = group,
    pattern = { tostring(M.input_win), tostring(M.output_win) },
    once = true,
    callback = function()
      vim.schedule(M.close)
    end,
  })
end

function M.toggle()
  if valid_win(M.input_win) then
    M.close()
  else
    M.open()
  end
end

vim.api.nvim_create_user_command('CommandPad', M.toggle, { desc = 'Toggle the multi-line command pad' })
vim.keymap.set('n', '<leader>:', M.toggle, { desc = 'Command pad (multi-line command + output)' })

return M
