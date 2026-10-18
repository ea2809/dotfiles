local ok_render, render = pcall(require, 'render-markdown')
if ok_render then
  render.setup({
    file_types = { 'markdown' },
    -- Normal mode previews; insert mode exposes the Markdown source.
    render_modes = { 'n', 'c' },
    anti_conceal = { enabled = true },
  })
end

local ok_flow, flow = pcall(require, 'mkdnflow')
if ok_flow then
  flow.setup({
    filetypes = { markdown = true, rmd = false },
    -- Use navigation only; keep existing editing and completion mappings.
    modules = {
      bib = false,
      conceal = false,
      folds = false,
      foldtext = false,
      lists = false,
      maps = false,
      tables = false,
      to_do = false,
      templates = false,
      backlinks = false,
    },
    path_resolution = { primary = 'current', sync_cwd = false },
    links = { auto_create = false, conceal = false },
    create_dirs = false,
    on_attach = function(bufnr)
      local function map(lhs, rhs, desc)
        vim.keymap.set('n', lhs, rhs, {
          buffer = bufnr,
          silent = true,
          desc = desc,
        })
        local undo = vim.b[bufnr].undo_ftplugin
        vim.b[bufnr].undo_ftplugin = (undo and undo .. ' | ' or '')
          .. 'silent! execute ' .. vim.fn.string('nunmap <buffer> ' .. lhs)
      end

      map('<CR>', '<cmd>MkdnFollowLink<cr>', 'Markdown: follow link')
      map('gx', '<cmd>MkdnFollowLink<cr>', 'Markdown: open link')
      map(']l', '<cmd>MkdnNextLink<cr>', 'Markdown: next link')
      map('[l', '<cmd>MkdnPrevLink<cr>', 'Markdown: previous link')
      map(']h', '<cmd>MkdnNextHeading<cr>', 'Markdown: next heading')
      map('[h', '<cmd>MkdnPrevHeading<cr>', 'Markdown: previous heading')
      -- Native jump history also handles returning to the first-opened buffer.
      map('<BS>', '<C-o>', 'Markdown: go back')
      map('<S-BS>', '<C-i>', 'Markdown: go forward')
    end,
  })
end
