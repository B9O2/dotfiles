local project_markers = {
  'Cargo.toml',
  'go.mod',
  'package.json',
  'pyproject.toml',
  'Makefile',
  'CMakeLists.txt',
}

local function current_dir()
  local dir = nil
  if vim.bo.filetype == 'oil' then
    dir = require('oil').get_current_dir()
  else
    dir = vim.fn.expand '%:p:h'
  end
  if not dir or dir == '' or vim.fn.isdirectory(dir) == 0 then
    dir = vim.fn.getcwd()
  end
  return vim.fs.normalize(dir)
end

local function find_files_current_dir()
  local cwd = current_dir()
  Snacks.picker.files {
    cwd = cwd,
    title = 'Find Files (' .. vim.fn.fnamemodify(cwd, ':~') .. ')',
  }
end

local function project_cwd()
  local dir = current_dir()
  local real_dir = (vim.uv or vim.loop).fs_realpath(dir)

  local git_root = vim.fs.root(dir, '.git') or (real_dir and vim.fs.root(real_dir, '.git'))
  if git_root then
    return git_root
  end

  for _, client in ipairs(vim.lsp.get_clients { bufnr = 0 }) do
    if client.root_dir and client.root_dir ~= '' then
      return client.root_dir
    end
  end

  local marker_root = vim.fs.root(dir, project_markers) or (real_dir and vim.fs.root(real_dir, project_markers))
  if marker_root then
    return marker_root
  end

  return vim.fn.getcwd(-1, 0)
end

local function find_files_project()
  local cwd = project_cwd()
  Snacks.picker.files {
    cwd = cwd,
    title = 'Project Files (' .. vim.fn.fnamemodify(cwd, ':~') .. ')',
  }
end

return {
  'folke/snacks.nvim',
  priority = 1000,
  lazy = false,
  opts = {
    dashboard = { enabled = false },
    explorer = { enabled = true, replace_netrw = false },
    indent = { enabled = true },
    styles = {
      terminal = {
        border = 'rounded',
      },
    },
    picker = {
      enabled = true,
      main = { current = true },
      layout = { preset = 'ivy', preview = 'main' },
      formatters = {
        file = { filename_first = true },
      },
      sources = {
        projects = {
          format = function(item, picker)
            local path = item.file or item.text or ''
            -- get the directory name (project name)
            local name = vim.fn.fnamemodify(path, ':t')
            if name == '' then
              path = path:gsub('/$', '')
              name = vim.fn.fnamemodify(path, ':t')
            end
            -- get the parent path
            local dir = vim.fn.fnamemodify(path, ':h')

            local ret = {}
            local icon = picker.opts.icons.files.dir_open or ''
            ret[#ret + 1] = { icon .. ' ', 'SnacksPickerDirectory', virtual = true }
            ret[#ret + 1] = { name, 'SnacksPickerFile' }
            ret[#ret + 1] = { ' ' }
            ret[#ret + 1] = { dir, 'SnacksPickerDir' }
            return ret
          end,
        },
        files = {
          hidden = true,
          ignored = true,
          transform = function(item)
            if item.file and (item.file:match '^%.' or item.file:match '/%.') then
              item.hidden = true
            end
            if item.file and (item.file:match 'node_modules/' or item.file:match 'target/') then
              item.ignored = true
            end
            return item
          end,
        },
        grep = {
          hidden = true,
          ignored = true,
          transform = function(item)
            if item.file and (item.file:match '^%.' or item.file:match '/%.') then
              item.hidden = true
            end
            if item.file and (item.file:match 'node_modules/' or item.file:match 'target/') then
              item.ignored = true
            end
            return item
          end,
        },
      },
    },
    notifier = { enabled = false },
  },
  keys = {
    {
      '`',
      function()
        -- 收集决定当前 scratch 身份的上下文
        local branch = vim.trim(vim.fn.system 'git branch --show-current 2>/dev/null')
        local ft = vim.bo.filetype ~= '' and vim.bo.filetype or 'lua'
        local cwd = vim.fn.fnamemodify(vim.loop.cwd() or '', ':~')

        local lines = {
          ('  ft     : %s'):format(ft),
          ('  cwd    : %s'):format(cwd),
        }
        if branch ~= '' then
          table.insert(lines, 2, ('  branch : %s'):format(branch))
        end

        vim.notify(table.concat(lines, '\n'), vim.log.levels.INFO, { title = '󰋊 Scratch' })
        Snacks.scratch()
      end,
      desc = 'Scratch',
    },
    {
      '<leader>>',
      function()
        Snacks.scratch.select()
      end,
      desc = 'Select Scratchs',
    },
    {
      '<leader>e',
      function()
        Snacks.explorer()
      end,
      desc = 'Explorer',
    },
    {
      '<leader><leader>',
      find_files_project,
      desc = 'Find files (SPC SPC)',
    },
    {
      '<leader>,',
      function()
        Snacks.picker.buffers()
      end,
      desc = 'Switch buffers (SPC ,)',
    },
    {
      '<leader>bd',
      function()
        Snacks.bufdelete()
      end,
      desc = 'Delete Buffer',
    },
    {
      '<leader>bo',
      function()
        Snacks.bufdelete.other()
      end,
      desc = 'Delete Other Buffers',
    },

    {
      '<leader>fp',
      find_files_project,
      desc = '[F]ind [P]roject files',
    },
    {
      '<leader>f<tab>',
      function()
        local tabs = {}
        for i = 1, vim.fn.tabpagenr '$' do
          local winnr = vim.fn.tabpagewinnr(i)
          local bufnr = vim.fn.tabpagebuflist(i)[winnr]
          local name = vim.fn.bufname(bufnr)
          table.insert(tabs, {
            idx = i,
            text = i .. ': ' .. (name ~= '' and vim.fn.fnamemodify(name, ':~:.') or '[No Name]'),
          })
        end
        Snacks.picker.pick {
          title = 'Tabs',
          items = tabs,
          format = function(item)
            return { { item.text } }
          end,
          confirm = function(picker, item)
            picker:close()
            vim.cmd('tabnext ' .. item.idx)
          end,
        }
      end,
      desc = '[F]ind [T]abs',
    },
    {
      '<leader>.',
      find_files_current_dir,
      desc = '[F]ind [F]iles (Current Dir)',
    },
    {
      '<leader>sm',
      function()
        Snacks.picker.marks()
      end,
      desc = '[S]earch [M]arks',
    },
    {
      '<leader>sp',
      function()
        local cwd = project_cwd()
        Snacks.picker.grep {
          cwd = cwd,
          title = 'Grep Project (' .. vim.fn.fnamemodify(cwd, ':~') .. ')',
        }
      end,
      desc = '[S]earch [P]roject (Grep)',
    },
    {
      '<leader>un',
      function()
        MiniNotify.clear()
      end,
      desc = 'Dismiss All Notifications',
    },
    {
      '<leader>n',
      function()
        MiniNotify.show_history()
      end,
      desc = 'Notification History',
    },
    {
      '<leader>hh',
      function()
        Snacks.picker.help()
      end,
      desc = '[H]elp Pages',
    },
    {
      '<leader>hk',
      function()
        Snacks.picker.keymaps()
      end,
      desc = '[H]elp [K]eymaps',
    },
    {
      '<leader>ht',
      function()
        Snacks.picker.colorschemes()
      end,
      desc = '[H]elp [T]heme (Colorschemes)',
    },
    {
      '<leader>hm',
      function()
        Snacks.picker.man()
      end,
      desc = '[H]elp [M]an Pages',
    },
    {
      '<leader>hc',
      function()
        Snacks.picker.commands()
      end,
      desc = '[H]elp [C]ommands',
    },
    {
      '<leader>sP',
      function()
        Snacks.picker.pickers()
      end,
      desc = '[S]earch [P]ickers',
    },
    {
      '<leader>ss',
      function()
        Snacks.picker.lsp_symbols()
      end,
      desc = '[S]earch [S]ymbols',
    },
    {
      '<leader>sS',
      function()
        Snacks.picker.lsp_workspace_symbols()
      end,
      desc = '[S]earch Workspace [S]ymbols',
    },
    {
      '<leader>sw',
      function()
        Snacks.picker.grep_word()
      end,
      desc = '[S]earch current [W]ord',
    },
    {
      '<leader>sd',
      function()
        Snacks.picker.diagnostics()
      end,
      desc = '[S]earch [D]iagnostics',
    },
    {
      '<leader>sr',
      function()
        Snacks.picker.resume()
      end,
      desc = '[S]earch [R]esume',
    },
    {
      '<leader>fr',
      function()
        Snacks.picker.recent()
      end,
      desc = '[F]ind [R]ecent Files',
    },
    {
      '<leader>fc',
      function()
        Snacks.picker.files { cwd = vim.fn.stdpath 'config' }
      end,
      desc = '[F]ind [C]onfig files',
    },
    {
      '<leader>pp',
      function()
        Snacks.picker.projects()
      end,
      desc = '[P]roject switch/projects',
    },
    {
      '<leader>sb',
      function()
        Snacks.picker.lines()
      end,
      desc = '[S]earch [B]uffer lines',
    },
  },
}
