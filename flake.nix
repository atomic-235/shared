{
  description = "Shared home-manager modules for portable terminal environments";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Release flakes: each upstream version is built and published by its own
    # CI, consumed here as a store-path fetch.
    venice-mcp-flake = {
      url = "github:atomic-235/venice-mcp-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    swls-flake = {
      url = "github:atomic-235/swls-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tmux-flake = {
      url = "github:atomic-235/tmux-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lazygit-flake = {
      url = "github:atomic-235/lazygit-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gittop-flake = {
      url = "github:atomic-235/gittop-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ai-commit-flake = {
      url = "github:atomic-235/ai-commit-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tmux-sessionizer-flake = {
      url = "github:atomic-235/tmux-sessionizer-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tree-sitter-clingo-flake = {
      url = "github:atomic-235/tree-sitter-clingo-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tree-sitter-cypher-flake = {
      url = "github:atomic-235/tree-sitter-cypher-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvim-ai-complete-flake = {
      url = "github:atomic-235/nvim-ai-complete-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    typeql-lsp-flake = {
      url = "github:atomic-235/typeql-lsp-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      venice-mcp-flake,
      swls-flake,
      tmux-flake,
      lazygit-flake,
      gittop-flake,
      ai-commit-flake,
      tmux-sessionizer-flake,
      tree-sitter-clingo-flake,
      tree-sitter-cypher-flake,
      nvim-ai-complete-flake,
      typeql-lsp-flake,
      ...
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };
    in
    {
      homeManagerModules = {
        btop = import ./modules/btop.nix;
        starship = import ./modules/starship.nix;
        shell-tools = import ./modules/shell-tools.nix;
        neovim = import ./modules/neovim.nix;
        lazygit = import ./modules/lazygit.nix;
        lazysql = import ./modules/lazysql.nix;
        opencode = import ./modules/opencode.nix;
        bash = import ./modules/bash.nix;
        yazi = import ./modules/yazi.nix;
        delta = import ./modules/delta.nix;
        khal = import ./modules/khal.nix;
        packages = import ./modules/packages.nix;
        tmux = import ./modules/tmux.nix;
        termusic = import ./modules/termusic.nix;
      };

      overlays = {
        with-jail = final: prev: {
          with-jail = import ./scripts/with-jail.nix { pkgs = prev; };
        };
        default = self.defaultOverlay;
      };

      # Combined overlay for consumers: every package cache-built by shared.
      defaultOverlay = nixpkgs.lib.composeManyExtensions [
        self.overlays.with-jail
        venice-mcp-flake.overlays.default
        swls-flake.overlays.default
        tmux-flake.overlays.default
        lazygit-flake.overlays.default
        gittop-flake.overlays.default
        ai-commit-flake.overlays.default
        tmux-sessionizer-flake.overlays.default
        tree-sitter-clingo-flake.overlays.default
        tree-sitter-cypher-flake.overlays.default
        nvim-ai-complete-flake.overlays.default
        typeql-lsp-flake.overlays.default
      ];

      packages = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system:
        let
          pkgs = pkgsFor system;
        in
        {
          inherit (pkgs)
            waybar
            xdg-desktop-portal
            wl-kbptr
            ;
          default = self.packages.${system}.waybar;
        }
      );

      checks = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system: builtins.removeAttrs self.packages.${system} [ "default" ]
      );

      # For consumers that want to evaluate modules directly
      lib = {
        forAllSystems = forAllSystems;
      };
    };
}
