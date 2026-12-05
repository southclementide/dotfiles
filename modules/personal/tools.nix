{ pkgs, config, ... }:
{
  programs.ripgrep-all = {
    enable = true;
  };

  # Interactive rga search (PDFs, docs, archives...) for yazi: type a query,
  # fzf live-reloads matching files with a context preview, Enter prints the path.
  home.packages = [
    pkgs.ast-grep
    (pkgs.writeShellApplication {
      name = "yazi-rga";
      runtimeInputs = with pkgs; [ ripgrep-all fzf coreutils ];
      text = ''
        rga_files="rga --files-with-matches --smart-case"
        selected=$(
          FZF_DEFAULT_COMMAND=":" fzf --phony --disabled --ansi \
            --prompt "rga> " --query "''${1:-}" \
            --bind "start:reload:$rga_files {q} || true" \
            --bind "change:reload:sleep 0.2; $rga_files {q} || true" \
            --preview "rga --pretty --context 5 --smart-case {q} {}" \
            --preview-window "70%:wrap"
        ) || exit 0
        [ -n "$selected" ] && realpath -- "$selected"
      '';
    })
  ];

  programs.yazi.keymap.mgr.prepend_keymap = [
    {
      on = [ "g" "r" ];
      run = "shell --block -- ya emit reveal \"$(yazi-rga)\"";
      desc = "[G]o to [R]ipgrep-all match";
    }
  ];

  programs.mpv = {
    enable = true;
    scripts = [ pkgs.mpvScripts.uosc ];
  };
}
