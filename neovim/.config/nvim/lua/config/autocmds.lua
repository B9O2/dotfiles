local augroup = vim.api.nvim_create_augroup

vim.api.nvim_create_autocmd('FileType', {
  group = augroup('custom-quickfix', { clear = true }),
  pattern = 'qf',
  callback = function(ev)
    vim.keymap.set('n', '<CR>', function()
      local line = vim.fn.line '.'
      local entry = vim.fn.getqflist()[line]
      local fname = vim.fn.bufname(entry.bufnr)
      vim.cmd 'wincmd p'
      vim.cmd('edit ' .. vim.fn.fnameescape(fname))
      vim.fn.cursor(entry.lnum, math.max(entry.col, 1))
    end, { buffer = ev.buf })
  end,
})

vim.api.nvim_create_autocmd('VimEnter', {
  group = augroup('custom-startup', { clear = true }),
  callback = function()
    if vim.fn.argc() == 0 then
      return
    end

    local arg = vim.fn.argv(0) --[[@as string]]
    local dir
    if arg:match '^oil://' then
      dir = arg:gsub('^oil://', '')
    elseif arg ~= '' and vim.fn.isdirectory(arg) == 1 then
      dir = vim.fn.fnamemodify(arg, ':p')
    end

    if dir and dir ~= '' then
      if dir ~= '/' then
        dir = dir:gsub('/$', '')
      end
      if vim.fn.isdirectory(dir) == 1 then
        vim.cmd('cd ' .. vim.fn.fnameescape(dir))
      end
    end

    if vim.fn.isdirectory(vim.api.nvim_buf_get_name(0)) == 1 then
      local dir_buf = vim.api.nvim_get_current_buf()
      vim.cmd 'enew'
      pcall(vim.api.nvim_buf_delete, dir_buf, { force = true })
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = augroup('custom-markdown', { clear = true }),
  pattern = 'markdown',
  callback = function()
    vim.opt_local.conceallevel = 1
  end,
})

vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight yanked text',
  group = augroup('custom-highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})
