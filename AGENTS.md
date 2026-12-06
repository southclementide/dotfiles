# AGENTS.md

Home Manager flake for one non-NixOS Linux user (`southclementide`). Two profiles: `personal` and `work`, both built from `home.nix` + `modules/common`.

## Commands

- Preview changes: `nh home switch -n -c personal .`
- Apply personal: `nh home switch -c personal .`
- Evaluate without building: `nix eval --raw .#homeConfigurations.personal.activationPackage.drvPath`
- Debug a failed activation (from README): `nix build .#homeConfigurations.personal.activationPackage && ./result/activate`
- There is no test suite, linter, formatter, or CI. Verify by evaluating/building the config; do not invent other commands.
- **Always test every configuration change by rebuilding and applying it** (`nh home switch -c personal .`), then exercise the changed program (e.g. run it, check its generated config in `~/.config`). Evaluating alone is not enough.
- The flake attr names are literally `personal` / `work`, so `-c` is required.

## Module layout

- `modules/common/` applies to both profiles; `modules/personal/` and `modules/work/` are profile-only.
- Each `modules/*/default.nix` auto-imports every sibling `.nix` file (except `default.nix`) via `utils/importDir.nix`. Add a file in the right directory; no import registration needed.
- Shared helpers/inputs come from `flake.nix` via `extraSpecialArgs` (`helpers`, `inputs`). Use `helpers.mkPodmanWrapper` for containerized CLI tools.
- Put shared packages in `modules/common`, profile-specific ones in the matching profile; keep `home.nix` for base config only.
- `modules/personal/nixgl.nix` holds the nixGL setup and the `ngosen` input package; `flake.nix` only wires profiles to module directories.
- Syntax/code highlighting uses `bat` everywhere (theme `base16-256`, follows the terminal palette). Do not add other highlighters (glow was removed).
- `scripts/` is on `home.sessionPath`; files there are run directly.
- Language toolchains live in `modules/common/language_<lang>.nix` (e.g. `language_c.nix` holds `clang-tools` for clangd).

## Language servers and formatters

This flake installs the programs; two editors use them from `PATH`:

- Neovim: this repo's `nvim/` (linked as `~/.config/nvim-minimax` by `modules/common/neovim.nix`): `vim.lsp.enable()` and conform's `formatters_by_ft` in `nvim/plugin/40_plugins.lua`.
- Claude Code: the `code-intel` plugin in the godfather repo (`~/Documents/godfather/claude-kit/plugins/code-intel/`). `.lsp.json` starts the same servers; `hooks/format.sh` runs the same formatters on each file Claude writes.

Servers: ty, ruff, gopls, rust-analyzer, lua-language-server, nil, yaml-language-server, vscode-json-language-server, docker-langserver, clangd. Formatters: stylua, goimports, gofumpt, ruff, nixpkgs-fmt, shfmt, dprint (global config from `language_json.nix`), rustfmt. buf and prettierd are deliberately not installed.

When you add or remove one here, change the nvim config and `code-intel` to match (bump its version in `plugin.json` and add a `claude-kit/CHANGELOG.md` entry). `format.sh` fails loudly (exit 2) when a formatter is missing from `PATH` or exits non-zero, and shows Claude the program and its error.

## Gotchas

- `home.stateVersion = "25.05"` and the `flake.lock` pins (nixpkgs unstable, home-manager master) are intentional. Do not bump them unless asked.
- `allowUnfree = true` is set in `flake.nix`.
- A file a program already wrote where a module now puts one: home-manager skips it if it is byte-for-byte identical. If it differs, `home.backupCommand` (`modules/common/hm-backup.nix`) moves it to `<file>.hm-bak-<timestamp>` and sends a critical desktop notification with the `diff` command, so activation no longer fails. Do not pass `-b` (it would be ignored: the backup command wins). Review and delete the `.hm-bak-*` copy afterwards.
- This is generic Linux (non-NixOS): the personal profile wraps GUI apps with nixGL (`config.lib.nixGL.wrap`, `targets.genericLinux.nixGL`). Keep work-profile changes free of nixGL assumptions.
- Secrets use sops-nix: age key at `~/.config/sops/age/keys.txt`, default file `secrets/secrets.yml`, creation rule `secrets/*.yaml|yml`. Only the user edits them, with `sops secrets/secrets.yml`. Agents never edit, write or decrypt anything in `secrets/` or `.sops.yaml`: `.claude/settings.json` denies it and `.claude/hooks/protect_secrets.py` blocks file tools, any `sops` command, and Bash commands that touch those paths beyond reading (tests: `python3 -m unittest discover -s .claude/hooks`). Propose the change; the user applies it.
- This repo is public. Never commit plaintext secrets, tokens, private hostnames or work details; put them in a sops file (the user creates it) and reference it like `modules/work/git.nix`. Declare secrets next to the module that uses them (e.g. `modules/work/git.nix` declares `work_git_config`); `home.nix` only sets the age key and default file.
- Host-level setup is manual and not managed here: Nix/determinate install, `/etc/shells`, podman socket/user services, `tms` config. See `README.md`.
