{ config, pkgs, ... }:
{
  home.sessionVariables = {
    NVIM_APPNAME = "nvim-minimax";
  };

  # The config lives in this repo's nvim/ (based on MiniMax, see
  # scripts/minimax-update). Linked out of the store so it stays editable and
  # vim.pack can write nvim-pack-lock.json.
  xdg.configFile."nvim-minimax".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/home-manager/nvim";
  home.packages = with pkgs;[ tree-sitter ];

  # nightly release
  programs.neovim = {
    enable = true;
    #    extraLuaPackages = luaPkgs: with luaPkgs; [ mimetypes ];
    viAlias = true;
    vimAlias = true;
    # package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;
    withPython3 = false;
    withRuby = false;
  };
}
