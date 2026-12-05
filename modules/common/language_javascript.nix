{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    nodejs_22
    pnpm
    claude-code
  ];

  # Global pnpm installs (e.g. @opencode/cli) live outside the nix store.
  # Newer pnpm puts global binaries in $PNPM_HOME/bin.
  home.sessionVariables.PNPM_HOME = "${config.xdg.dataHome}/pnpm";
  home.sessionPath = [ "${config.xdg.dataHome}/pnpm/bin" ];
}
