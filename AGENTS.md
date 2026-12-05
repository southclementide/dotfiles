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

## Gotchas

- `home.stateVersion = "25.05"` and the `flake.lock` pins (nixpkgs unstable, home-manager master) are intentional. Do not bump them unless asked.
- `allowUnfree = true` is set in `flake.nix`.
- This is generic Linux (non-NixOS): the personal profile wraps GUI apps with nixGL (`config.lib.nixGL.wrap`, `targets.genericLinux.nixGL`). Keep work-profile changes free of nixGL assumptions.
- Secrets use sops-nix: age key at `~/.config/sops/age/keys.txt`, default file `secrets/secrets.yml`, creation rule `secrets/*.yaml|yml`. Edit with `sops secrets/secrets.yml`; never hand-edit `ENC[...]` values. Declare secrets next to the module that uses them (e.g. `modules/work/git.nix` declares `work_git_config`); `home.nix` only sets the age key and default file.
- Host-level setup is manual and not managed here: Nix/determinate install, `/etc/shells`, podman socket/user services, `tms` config. See `README.md`.
