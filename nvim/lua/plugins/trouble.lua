-- swls (Turtle/.ttl) reports its document symbols with these kinds, so
-- Trouble's symbols view is filtered to them.
return {
  "folke/trouble.nvim",
  opts = {
    modes = {
      symbols = {
        filter = {
          any = {
            kind = {
              "Class",
              "Constructor",
              "Enum",
              "Field",
              "Function",
              "Interface",
              "Method",
              "Module",
              "Namespace",
              "Object",
              "Package",
              "Property",
              "Struct",
              "Trait",
            },
          },
        },
      },
    },
  },
}
