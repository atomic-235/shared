-- SQL LSP (sqls)
vim.lsp.config("sqls", {
  cmd = { "sqls" },
  filetypes = { "sql", "mysql" },
  single_file_support = true,
  settings = {
    sqls = {
      lowercaseKeywords = true,
    },
  },
})
vim.lsp.enable("sqls")

return {}
