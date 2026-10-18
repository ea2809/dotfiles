-- Recent nvim-treesitter versions require explicit highlighting activation.
pcall(vim.treesitter.start, 0, 'markdown')

vim.keymap.set('n', '<leader>mr', '<cmd>RenderMarkdown buf_toggle<cr>', {
  buffer = true,
  silent = true,
  desc = 'Markdown: toggle rendered view',
})

vim.b.undo_ftplugin = (vim.b.undo_ftplugin and vim.b.undo_ftplugin .. ' | ' or '')
  .. "silent! execute 'nunmap <buffer> <leader>mr'"
