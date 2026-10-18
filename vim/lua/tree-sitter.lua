local ok_config, ts_config = pcall(require, 'nvim-treesitter.config')
if not ok_config then
  ok_config, ts_config = pcall(require, 'nvim-treesitter.configs')
end

if ok_config then
  ts_config.setup({
    -- Prefer current parsers over legacy copies inside plugin checkouts.
    install_dir = vim.fn.stdpath('data') .. '/site',
    ensure_installed = 'all',
    sync_install = false,
    auto_install = true,
    ignore_install = { 'org' },
    highlight = {
      enable = true,
      additional_vim_regex_highlighting = false,
    },
    indent = {
      enable = true,
      disable = { 'python', 'yaml' },
    },
    incremental_selection = {
      enable = true,
      keymaps = {
        init_selection = 'gnn',
        node_incremental = 'grn',
        scope_incremental = 'grc',
        node_decremental = 'grm',
      },
    },
    rainbow = {
      enable = true,
      extended_mode = true,
      max_file_lines = 10000,
    },
  })
end

-- The newer API no longer processes ensure_installed/auto_install above.
-- Reuse runtime parsers when their highlight queries are compatible.
local ok_ts, ts = pcall(require, 'nvim-treesitter')
if ok_ts and type(ts.install) == 'function' then
  local needed = {}
  for _, lang in ipairs({ 'lua', 'markdown', 'markdown_inline' }) do
    local ok, loaded = pcall(vim.treesitter.language.add, lang)
    local query_ok = ok and loaded and pcall(vim.treesitter.query.get, lang, 'highlights')
    if not query_ok then
      table.insert(needed, lang)
    end
  end
  if #needed > 0 then
    ts.install(needed)
  end
end

pcall(function()
  require('treesitter-context').setup({
    enable = true,
    throttle = true,
  })
end)
