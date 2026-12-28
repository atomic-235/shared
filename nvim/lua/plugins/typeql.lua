-- TypeDB TypeQL (.tql): syntax highlighting + LSP
vim.lsp.config("typeql", {
  cmd = { "typeql-lsp" },
  filetypes = { "typeql" },
  root_markers = { ".git" },
})
vim.lsp.enable("typeql")

return {
  "typedb-osi/typeql.vim",
}
