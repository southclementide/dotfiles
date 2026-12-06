{ pkgs, ... }:
{
  home.packages = with pkgs; [
    # clangd (language server) and clang-format
    clang-tools
  ];
}
