{ pkgs, ... }:
let
  # 1. Foundation: Creates note and prints target directory
  zkNewLab = pkgs.writeShellApplication {
    name = "zk-new-lab";
    runtimeInputs = with pkgs; [ coreutils zk ];
    text = ''
      TITLE="$1"
      FILE_PATH=$(zk new lab --title "$TITLE" --print-path)

      if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
        echo "Error: zk failed to create note" >&2
        exit 1
      fi

      dirname "$FILE_PATH"
    '';
  };

  # 2. Python Specialist
  initPython = pkgs.writeShellApplication {
    name = "zk-init-python";
    runtimeInputs = with pkgs; [ coreutils gibo ];
    text = ''
      DIR="$1"
      echo "Creating uv project in: $DIR"
      uv init --no-readme --vcs none "$DIR"
      gibo dump Python > "$DIR/.gitignore"
      printf "\n# Lab overrides\n.env\n" >> "$DIR/.gitignore"
      echo "Successfully created Python lab at: $DIR"
    '';
  };

  # 3. Rust Specialist
  initRust = pkgs.writeShellApplication {
    name = "zk-init-rust";
    runtimeInputs = with pkgs; [ coreutils gibo ];
    text = ''
      DIR="$1"
      PKG=$(basename "$DIR")
      echo "Initializing Cargo package ($PKG) in: $DIR"
      cargo init --name "$PKG" --vcs none "$DIR"
      gibo dump Rust > "$DIR/.gitignore"
      printf "\n# Lab overrides\n.env\n" >> "$DIR/.gitignore"
      echo "Successfully created Rust lab at: $DIR"
    '';
  };

  # 4. Go Specialist
  initGo = pkgs.writeShellApplication {
    name = "zk-init-go";
    runtimeInputs = with pkgs; [ coreutils gibo ];
    text = ''
            DIR="$1"
            PKG=$(basename "$DIR")
            echo "Initializing Go module ($PKG) in: $DIR"
            (cd "$DIR" && go mod init "$PKG")
            cat > "$DIR/main.go" <<EOF
      package main

      import "fmt"

      func main() {
      	fmt.Println("Hello from $PKG")
      }
      EOF
            gibo dump Go > "$DIR/.gitignore"
            printf "\n# Lab overrides\n.env\n" >> "$DIR/.gitignore"
            echo "Successfully created Go lab at: $DIR"
    '';
  };
in
{
  home.packages = with pkgs; [
    dust
    trash-cli
    bpftrace
    pre-commit
  ];

  home.shellAliases = {
    tput = "trash-put";
    tlist = "trash-list";
    tempty = "trash-empty";
    rm = ''echo " This is not the command you are looking for."; false'';
  };

  systemd.user.services.trashCleanup = {
    Unit = {
      Description = "Empty trash older than 60 days";
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.trash-cli}/bin/trash-empty 60";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  systemd.user.timers.trashCleanup = {
    Unit = {
      Description = "Run trashCleanup daily";
    };
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
    };
    Install = {
      WantedBy = [ "timers.target" ];
    };
  };

  programs.yazi = {
    enable = true;
    # bat/eza are used by the previewers below; the wrapper already ships
    # ffmpeg, poppler, imagemagick, chafa, resvg, 7zz, jq for media/pdf/archive previews.
    package = pkgs.yazi.override { extraPackages = with pkgs; [ bat eza ]; };
    enableFishIntegration = true;
    enableZshIntegration = true;

    settings = {
      mgr = {
        ratio = [ 1 4 3 ]; # parent : current : preview (preview pane on)
        show_hidden = false;
      };
      preview = {
        wrap = "yes";
        max_width = 1000;
        max_height = 1000;
        image_filter = "triangle";
        image_quality = 75;
      };
      plugin = {
        prepend_previewers = [
          # All text/code is highlighted with bat (theme from programs.bat: base16-256,
          # which follows the terminal palette). Replaces yazi's built-in highlighter.
          {
            mime = "text/*";
            run = "piper -- bat --color=always --style=plain --paging=never --wrap=character --terminal-width=$w \"$1\"";
          }
          {
            mime = "*/{json,x-ndjson,xml,javascript,x-sh,toml,yaml,x-yaml,x-wine-extension-ini}";
            run = "piper -- bat --color=always --style=plain --paging=never --wrap=character --terminal-width=$w \"$1\"";
          }
          {
            url = "*/";
            run = "piper -- eza -TL=3 --group-directories-first --no-quotes \"$1\"";
          }
        ];
      };
    };

    # Only ANSI palette names (no hex/RGB) so yazi inherits the terminal theme,
    # including darkman light/dark switches.
    theme = {
      mgr = {
        cwd = { fg = "cyan"; };
        hovered = { reversed = true; };
        preview_hovered = { underline = true; };
        find_keyword = { fg = "yellow"; bold = true; italic = true; };
        find_position = { fg = "magenta"; bold = true; italic = true; };
        marker_copied = { fg = "green"; bg = "green"; };
        marker_cut = { fg = "red"; bg = "red"; };
        marker_marked = { fg = "cyan"; bg = "cyan"; };
        marker_selected = { fg = "yellow"; bg = "yellow"; };
        count_copied = { fg = "reset"; bg = "green"; };
        count_cut = { fg = "reset"; bg = "red"; };
        count_selected = { fg = "reset"; bg = "yellow"; };
        border_style = { fg = "reset"; dim = true; };
      };
      tabs = {
        active = { reversed = true; bold = true; };
        inactive = { };
      };
      mode = {
        normal_main = { reversed = true; bold = true; };
        normal_alt = { fg = "blue"; };
        select_main = { reversed = true; bold = true; fg = "red"; };
        select_alt = { fg = "red"; };
        unset_main = { reversed = true; bold = true; fg = "magenta"; };
        unset_alt = { fg = "magenta"; };
      };
      status = {
        overall = { };
        sep_left = { open = ""; close = ""; };
        sep_right = { open = ""; close = ""; };
        perm_type = { fg = "green"; };
        perm_read = { fg = "yellow"; };
        perm_write = { fg = "red"; };
        perm_exec = { fg = "cyan"; };
        perm_sep = { fg = "reset"; dim = true; };
      };
      input = {
        border = { fg = "blue"; };
        title = { };
        value = { };
        selected = { reversed = true; };
      };
      confirm = {
        border = { fg = "blue"; };
        title = { fg = "blue"; };
        content = { };
        list = { };
        btn_yes = { reversed = true; };
        btn_no = { };
      };
      which = {
        cols = 3;
        mask = { bg = "reset"; };
        cand = { fg = "cyan"; };
        rest = { fg = "reset"; dim = true; };
        desc = { fg = "magenta"; };
        separator = "  ";
      };
      # Yazi's built-in icon set uses hard-coded RGB colours; replace it with
      # generic icons coloured via the ANSI palette.
      icon = {
        globs = [ ];
        dirs = [ ];
        files = [ ];
        exts = [ ];
        conds = [
          { "if" = "dir"; text = ""; fg = "blue"; }
          { "if" = "link"; text = ""; fg = "cyan"; }
          { "if" = "exec"; text = ""; fg = "green"; }
          { "if" = "!dir"; text = ""; }
        ];
      };
      filetype = {
        rules = [
          { mime = "image/*"; fg = "yellow"; }
          { mime = "{audio,video}/*"; fg = "magenta"; }
          { mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}"; fg = "red"; }
          { mime = "application/{pdf,doc,rtf}"; fg = "cyan"; }
          { url = "*"; is = "orphan"; bg = "red"; }
          { url = "*"; is = "exec"; fg = "green"; }
          { url = "*/"; fg = "blue"; }
        ];
      };
    };

    keymap = {
      mgr = {
        prepend_keymap = [
          {
            on = [
              "g"
              "n"
            ];
            run = "cd ~/.config/home-manager";
            desc = "[G]o [N]ix home manager";
          }
        ];
      };
    };

    shellWrapperName = "y";

    plugins = with pkgs.yaziPlugins; {
      piper = piper;
      git = git;
    };
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
    enableZshIntegration = true;

    tmux = {
      enableShellIntegration = true;
    };
    defaultCommand = "fd --type f --exclude .git --ignore-file ~/.gitignore --color=never";
    defaultOptions = [ "--height 40%" "--border" "--layout=reverse" ];
  };

  programs.eza = {
    enable = true;
    enableFishIntegration = true;
    enableZshIntegration = true;
    icons = "auto";
    colors = "always";
  };

  programs.fd = {
    enable = true;
  };

  home.sessionVariables = {
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    MANROFFOPT = "-c";
  };
  programs.bat = {
    enable = true;
    config = {
      style = "plain";
      italic-text = "always";
      pager = "less -FR";
      theme = "base16-256";
    };
  };
  home.shellAliases.cat = "bat --paging=never";

  programs.bottom.enable = true;

  programs.ripgrep = {
    enable = true;
    arguments = [ "--smart-case" ];
  };

  programs.tealdeer = {
    enable = true;
    settings = {
      updates = {
        auto_update = true;
      };
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true; # caches devShell derivation; without this,
    # `use flake` re-evaluates on every cd — slow
    enableZshIntegration = true; # injects `eval "$(direnv hook zsh)"` for you
  };
}
