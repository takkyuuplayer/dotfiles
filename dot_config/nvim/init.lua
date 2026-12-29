vim.o.autoindent = true
vim.o.autoread = true
vim.o.expandtab = true
vim.o.shiftwidth = 2
vim.o.smartindent = true
vim.o.tabstop = 2

vim.o.fileencodings = 'utf-8,iso-2022-jp,euc-jp,sjis'
vim.o.hidden = true
vim.o.ignorecase = true
vim.o.list = true
vim.o.modeline = false
vim.o.smartcase = true
vim.o.splitright = true
vim.o.swapfile = false
vim.o.termguicolors = true
vim.o.updatetime = 300
vim.o.visualbell = false
vim.o.writebackup = false

vim.wo.cursorline = true
vim.wo.number = true
vim.wo.signcolumn = 'yes'
vim.o.statusline = "%f [%{strlen(&fenc)?&fenc:'none'},%{&ff}]%h%m%r%y%=%c,%l/%L %P"

vim.g.mapleader = ','

local map = vim.keymap.set

map('', '/', "/\\v") -- perl like search
map('n', ';', ':')
map('', '<esc><esc>', ':nohlsearch<cr><esc>', { silent = true })
map('', '<C-{><C-{>', ':nohlsearch<cr><esc>', { silent = true })

-- pastetoggle https://stackoverflow.com/questions/76687544/emulate-pastetoggle-in-neovim
map('n', '<f2>', ':set paste!<cr>', { silent = true })
map('i', '<f2> <esc>', ':set paste!<cr>i', { silent = true })

if vim.fn.has('mac') == 1 then
  map('', '<leader>pb', '<Esc>:%! pbcopy;pbpaste<CR>')
  map('', '<leader>pbv', "<Esc>:'<,'>%! pbcopy;pbpaste<CR>")
end

-- https://stackoverflow.com/questions/630884/opening-vim-help-in-a-vertical-split-window
vim.cmd('autocmd FileType help wincmd L')

vim.cmd.colorscheme('habamax')

-- vim.system() throws when the program is not installed. Failures use WARN here and below because
-- an ERROR notification inside a command is raised as an exception
local function start(cmd, cwd, on_exit, on_stdout)
  local options = { cwd = cwd, text = true, stdout = on_stdout }
  local ok, process = pcall(vim.system, cmd, options, on_exit and vim.schedule_wrap(on_exit))
  if ok then return process end
  vim.notify(process, vim.log.levels.WARN)
end

-- Files
local function list_files()
  local process = start({ 'rg', '--files', '--hidden', '--glob', '!.git' })
  if not process then return {} end
  local result = process:wait(5000)
  -- Only up to the last newline: after a timeout, the last name can be incomplete
  local files = vim.split(result.stdout:match('.*\n') or '', '\n', { trimempty = true })
  if result.code == 124 then
    vim.notify('Listing files took too long, so some are missing', vim.log.levels.WARN)
  elseif #files == 0 then
    vim.notify('No files found ' .. result.stderr, vim.log.levels.WARN)
  end
  return files
end

local function match_files(files, name)
  -- Several words are not supported: completion replaces only the last one, so Enter would open
  -- something else than the menu showed
  if name:find('%s') then return {} end
  -- matchfuzzy() returns nothing for an empty name
  return name == '' and vim.list_slice(files, 1, 100) or vim.fn.matchfuzzy(files, name, { limit = 100 })
end

local files_for_completion
vim.api.nvim_create_autocmd('CmdlineLeave', { callback = function() files_for_completion = nil end })

-- Not 'findfunc': gf in Ruby files runs :find, which must not open a file with a similar name
vim.api.nvim_create_user_command('Find', function(command)
  local path = command.args
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= 'file' then
    path = match_files(list_files(), path)[1]
  end
  if not path then
    return vim.notify('No file matches ' .. command.args, vim.log.levels.WARN)
  end
  -- The file would replace the tree in the narrow explorer window
  if vim.bo.filetype == 'netrw' then vim.cmd.wincmd('p') end
  vim.cmd.edit(vim.fn.fnameescape(path))
end, {
  nargs = 1,
  complete = function(_, line, cursor)
    files_for_completion = files_for_completion or list_files()
    local ok, parsed = pcall(vim.api.nvim_parse_cmd, line:sub(1, cursor), {})
    return match_files(files_for_completion, ok and parsed.args[1] or '')
  end,
})

-- setqflist() takes seconds for many thousands of files
local grep_limit = 2000

-- Not :grep, which passes the pattern through Ex expansion and the shell
vim.api.nvim_create_user_command('Grep', function(command)
  local process
  local chunks, count = {}, 0

  local function on_stdout(_, data)
    if not data or count > grep_limit then return end
    chunks[#chunks + 1] = data
    count = count + select(2, data:gsub('\n', ''))
    if count > grep_limit then process:kill('sigterm') end
  end

  local function on_exit(result)
    if count > 0 then
      -- The text option of vim.system() does not apply to a stdout handler
      local lines = vim.split(table.concat(chunks):gsub('\r\n', '\n'), '\n', { trimempty = true })
      -- Not errorformat, which expands $NAME in file names (routes/$id.tsx)
      local items = vim.tbl_map(function(line)
        local name, row, column, text = line:match('^(.-)%z(%d+):(%d+):(.*)$')
        return name and { filename = name, lnum = row, col = column, text = text } or { text = line }
      end, vim.list_slice(lines, 1, grep_limit))
      vim.fn.setqflist({}, ' ', { title = 'Grep ' .. command.args, items = items })
      if vim.api.nvim_get_mode().mode == 'n' then
        vim.cmd.copen()
      else
        -- Keys being typed would go to the quickfix window, and Neovim would draw over a message at once
        vim.api.nvim_create_autocmd('ModeChanged', {
          pattern = '*:n',
          once = true,
          callback = vim.schedule_wrap(function()
            vim.notify(('Grep finished, matches: %d (:copen shows them)'):format(#items))
          end),
        })
      end
    end
    if count > grep_limit then
      vim.notify(('Stopped after %d lines'):format(grep_limit), vim.log.levels.WARN)
    elseif result.code == 1 then -- nothing matches
      vim.notify('No matches for ' .. command.args, vim.log.levels.WARN)
    elseif result.code ~= 0 then
      vim.notify(result.stderr, vim.log.levels.WARN)
    end
  end

  process = start({
    'rg', '--null', '--column', '--line-number', '--no-heading', '--smart-case',
    '--max-columns', '500', '--max-columns-preview', '--', command.args,
  }, nil, on_exit, on_stdout)
end, { nargs = 1 })

vim.g.netrw_liststyle = 3
vim.g.netrw_winsize = 25

map('n', '<leader>p', ':Find ')
map('n', '<leader>gg', ':Grep ')
map('n', '<leader>b', ':ls<cr>:b ')
map('n', '<leader>h', ':browse oldfiles<cr>')
map('n', '<leader>ef', function()
  -- With a directory, :Lexplore never closes the explorer
  local is_open = vim.fn.bufwinnr(vim.t.netrw_lexbufnr or -1) > 0
  -- netrw expands its argument again, so a directory such as routes/$id must stay escaped
  vim.cmd.Lexplore(not is_open and vim.fn.fnameescape(vim.fn.expand('%:p:h')) or nil)
end)
map('n', '<leader>eo', ':Lexplore<cr>', { silent = true })

-- GitHub
local function define_github_command(name, key, flags, on_success)
  vim.api.nvim_create_user_command(name, function(command)
    local path = vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0))
    if not path then
      return vim.notify('This buffer has no file to show on GitHub', vim.log.levels.WARN)
    end
    local name = vim.fs.basename(path)
    if name:find(':') then
      return vim.notify('gh would read the part after ":" in this file name as a line number', vim.log.levels.WARN)
    end
    -- Without './', gh takes a file named "123" as an issue and one named "-Rowner/repo" as an option
    local target = './' .. name
    if command.range > 0 then
      target = ('%s:%d-%d'):format(target, command.line1, command.line2)
    end
    local function on_exit(result)
      if result.code ~= 0 then
        vim.notify(result.stderr, vim.log.levels.WARN)
      elseif on_success then
        on_success(vim.trim(result.stdout))
      end
    end
    start(vim.list_extend({ 'gh', 'browse', target, '--commit' }, flags), vim.fs.dirname(path), on_exit)
  end, { range = true })
  map({ 'n', 'x' }, key, ':' .. name .. '<cr>')
end

define_github_command('GitHubOpen', '<leader>gh', {})
define_github_command('GitHubBlame', '<leader>gB', { '--blame' })
define_github_command('GitHubCopy', '<leader>gy', { '--no-browser' }, function(url)
  vim.fn.setreg('+', url)
  vim.notify('Copied ' .. url)
end)

-- Code jump
map('n', '<leader>K', vim.lsp.buf.hover)
map('n', '<leader>gr', vim.lsp.buf.references)
map('n', '<leader>gd', vim.lsp.buf.definition)
-- Global, because the Ruby ftplugin maps <C-]> to :tag, by name only, in each buffer where no mapping exists.
-- Not the built-in key alone, because it blocks and waits at most one second for the server
map('n', '<C-]>', function()
  local has_server = #vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/definition' }) > 0
  return has_server and '<Cmd>lua vim.lsp.buf.definition()<CR>' or '<C-]>'
end, { expr = true })
map('n', '<leader>gD', vim.lsp.buf.declaration)
map('n', '<leader>gi', vim.lsp.buf.implementation)
map('n', '<leader>gt', vim.lsp.buf.type_definition)
map('n', '<leader>ge', vim.diagnostic.open_float)
map('n', '<leader>g]', function() vim.diagnostic.jump({ count = 1 }) end)
map('n', '<leader>g[', function() vim.diagnostic.jump({ count = -1 }) end)

local highlight_group = vim.api.nvim_create_augroup('LSPDocumentHighlight', {})

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    local bufnr = args.buf

    -- Neovim maps K itself, except when the ftplugin sets 'keywordprg' (Go, Ruby) and $VIMRUNTIME is a
    -- symlink, because it then takes the value for one set by the user
    if client:supports_method('textDocument/hover') then
      map('n', 'K', vim.lsp.buf.hover, { buffer = bufnr, silent = true })
    end

    if client:supports_method('textDocument/documentHighlight') then
      vim.api.nvim_clear_autocmds({ group = highlight_group, buffer = bufnr })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = bufnr,
        group = highlight_group,
        callback = function() vim.lsp.buf.document_highlight() end,
      })
      vim.api.nvim_create_autocmd('CursorMoved', {
        buffer = bufnr,
        group = highlight_group,
        callback = function() vim.lsp.buf.clear_references() end,
      })
    end
  end,
})

-- One root for the whole session, like a folder opened in VS Code. Not detected per file, because
-- dependencies and nested projects also contain a .git or a manifest and would each start a server
local root = vim.fn.getcwd()
local repo -- the outermost one, because tools also read settings from parent directories
for dir in vim.fs.parents(root .. '/.git') do -- parents() leaves out its argument, and root must be checked too
  if vim.uv.fs_stat(dir .. '/.git') then repo = dir end
end

-- Repositories whose code may run, one directory per line. Each covers everything under it
local trust_file = vim.fn.stdpath('state') .. '/lsp_trusted_dirs'
local trusted -- nil until it is known

local function read_trust_file()
  return vim.uv.fs_stat(trust_file) and vim.fn.readfile(trust_file) or {}
end

local function is_trusted()
  -- The trust file stores one absolute path per line.
  if repo:find('[%c]') then return false end
  if trusted ~= nil then return trusted end

  for _, line in ipairs(read_trust_file()) do
    -- A relative line such as "." would mean the current directory, whatever repository that is
    local dir = line:find('^[/~]') and vim.uv.fs_realpath(vim.fs.normalize(line, { expand_env = false }))
    -- Not vim.fs.relpath(), which expands $NAME, so another directory could pass for a trusted one
    if dir and vim.startswith(repo .. '/', dir == '/' and '/' or dir .. '/') then
      trusted = true
      return true
    end
  end
  -- With --headless, input() would wait forever
  if #vim.api.nvim_list_uis() == 0 then return false end

  -- Set before input(), which runs scheduled callbacks: vim.lsp.enable() in one of them comes back here
  trusted = false
  -- Not confirm(): a single key typed before the question appears would answer it
  local question = 'Ruby and Rust language servers run code from this repository:\n%s\nType "yes" to trust it: '
  local ok, answer = pcall(vim.fn.input, question:format(repo)) -- <C-c> throws
  if ok and answer == 'yes' then
    trusted = true
    vim.fn.mkdir(vim.fs.dirname(trust_file), 'p')
    -- Not an append: a hand-edited last line may have no newline, and the two paths would be joined
    vim.fn.writefile(vim.list_extend(read_trust_file(), { repo }), trust_file)
  end
  return trusted
end

local function enable_server(name, config, needs_trust)
  if not repo or vim.fn.executable(config.cmd[1]) == 0 then return end
  -- Only a safeguard for Neovim 0.12, which starts servers in its own current directory. 0.13 uses root_dir
  config.cmd_cwd = root
  config.root_dir = not needs_trust and root or function(_, on_dir)
    if is_trusted() then on_dir(root) end
  end
  vim.lsp.config(name, config)
  vim.lsp.enable(name)
end

enable_server('gopls', {
  cmd = { 'gopls' },
  filetypes = { 'go', 'gomod', 'gowork' },
  -- With cgo, the go command runs the C compiler on code of the repository
  cmd_env = { CGO_ENABLED = '0' },
})

-- These run code of the repository (Gemfile, build.rs, proc macros)
enable_server('ruby-lsp', { cmd = { 'ruby-lsp' }, filetypes = { 'ruby', 'eruby' } }, true)
enable_server('rust-analyzer', { cmd = { 'rust-analyzer' }, filetypes = { 'rust' } }, true)

local typescript_filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' }

local function detect_typescript()
  start({ 'tsc', '--version' }, nil, function(result)
    -- Older versions have no language server
    if (tonumber(result.stdout:match('^Version (%d+)')) or 0) < 7 then return end
    enable_server('typescript', {
      cmd = { 'tsc', '--lsp', '--stdio' },
      filetypes = typescript_filetypes,
      -- Content mappers are programs in node_modules that tsconfig.json can name
      init_options = { runExternalCode = false },
      -- Otherwise it runs `npm install` for the dependencies in package.json
      settings = { ['js/ts'] = { tsserver = { automaticTypeAcquisition = { enabled = false } } } },
    })
  end)
end

vim.api.nvim_create_autocmd('FileType', {
  pattern = typescript_filetypes,
  once = true,
  callback = function()
    if not repo or vim.fn.executable('tsc') == 0 then return end
    if vim.v.vim_did_enter == 1 then return detect_typescript() end
    -- Before VimEnter, vim.lsp.enable() does not attach to buffers that are already open
    vim.api.nvim_create_autocmd('VimEnter', { once = true, callback = detect_typescript })
  end,
})
