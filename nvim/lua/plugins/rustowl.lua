-- RustOwl: visualises ownership moves and lifetimes on hover (green = lifetime,
-- blue/purple = immutable/mutable borrow, yellow = move/call, red = lifetime
-- error). Separate LSP server; the `rustowl` binary must be on PATH, it is not
-- in nixpkgs. Highlighting is off until `:Rustowl enable` (or `toggle`).
return {
  "cordx56/rustowl",
  version = "*", -- latest stable
  lazy = false, -- the plugin is already lazy
  opts = {},
}
