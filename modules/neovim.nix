{
  config,
  pkgs,
  nvimRelativePath,
  ...
}:

{
  xdg.configFile."nvim" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/${nvimRelativePath}";
    recursive = true;
  };

  # nvim-ai-complete ships as a plain Lua plugin; lazy.nvim resets packpath, so
  # install it where site/lua is already on the runtimepath.
  xdg.dataFile."nvim/site/lua/nvim-ai-complete".source =
    "${pkgs.nvim-ai-complete-nvim}/lua/nvim-ai-complete";
  xdg.dataFile."nvim/site/plugin/nvim-ai-complete.lua".source =
    "${pkgs.nvim-ai-complete-nvim}/plugin/nvim-ai-complete.lua";
}
