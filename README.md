# Dotfiles by SouthClementide

```sh
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install --determinate --no-confirm # Install determinate nix
nix shell nixpkgs#nh
# nix run home-manager/master -- init --switch # Setup home manager
nh home switch -c personal .

# create files for zsh
touch ~/.config/zsh/conf.d/env.zsh

# avoid interference with user-dirs
mv ~/.config/user-dirs.dirs ~/.config/user-dirs.dirs.bak
```

Configure tms.

```sh
tms config --paths ~/Documents/ ~/.config
```

Add the shells to the list `/etc/shells`. And change the shell.

If the switch command failed, to expose the hidden errors

```sh
nix build .#homeConfigurations.personal.activationPackage && ./result/activate
```

Use github credentials for flake fetch and build.

```sh
export NIX_CONFIG="access-tokens = github.com=$(gh auth token)"
nix flake lock && nix flake check
```

## Rootful podman API socket (host-level, not managed by home-manager)

Plain `podman` stays rootless. Tools that need root containers (vibecoach labs) talk to the
rootful API socket instead, through a group, so nothing needs `sudo`. This is a system-wide
systemd unit plus a Unix group, so home-manager cannot manage it.

Debian's `podman.socket` listens in `/run/podman`, which is `0700 root`, so the socket moves to
its own directory:

```sh
sudo groupadd podman-api && sudo usermod -aG podman-api "$USER"
sudo mkdir -p /etc/systemd/system/podman.socket.d
sudo tee /etc/systemd/system/podman.socket.d/override.conf <<'CONF'
[Socket]
ListenStream=
ListenStream=/run/podman-api/podman.sock
SocketGroup=podman-api
SocketMode=0660
DirectoryMode=0755
CONF
sudo systemctl daemon-reload && sudo systemctl stop podman.service && sudo systemctl restart podman.socket
podman system connection add rootful unix:///run/podman-api/podman.sock
```

Then **log out and back in** (a new terminal or `newgrp` is not enough, see below). Check:

```sh
ls -l /run/podman-api/podman.sock                               # srw-rw---- root podman-api
grep Groups /proc/self/status                                   # lists the podman-api gid
podman --connection rootful info --format '{{.Host.Security.Rootless}}'   # false
podman info --format '{{.Host.Security.Rootless}}'                        # true
```

Notes:

- Write the drop-in with `tee`, not `systemctl edit`: the editor silently drops text placed
  outside its marked block.
- **`newgrp`/`sg` are not enough for the podman CLI.** They add the group as the primary gid only.
  Rootless `podman`, even with `--connection`/`--remote`, first joins its rootless user namespace
  and switches its primary group there, so the group is lost and the socket returns `EACCES`.
  Programs that open the socket themselves (curl `--unix-socket`, vibecoach) do work under
  `newgrp`/`sg`. A fresh login puts the group in the supplementary list, which survives.
- Membership of `podman-api` is root-equivalent (it can run `--privileged -v /:/host`), the same
  power as a NOPASSWD `sudo podman` rule, which can be removed once this works.
- Don't export `CONTAINER_HOST`: it would send every `podman` command to the root engine.
- `rootful` became the default *remote* connection because it is the only one; plain `podman`
  still runs locally and rootless.

## Neovim (`nvim/`, based on MiniMax)

`nvim/` is the Neovim config (`NVIM_APPNAME=nvim-minimax`), merged in from the old
`nvim-minimax` repo with its history. `modules/common/neovim.nix` links
`~/.config/nvim-minimax` to it with `mkOutOfStoreSymlink`, so edits apply without a switch
and `vim.pack` can write `nvim-pack-lock.json`.

It started from [MiniMax](https://github.com/nvim-mini/MiniMax) `configs/nvim-0.12`. The
`minimax-upstream` branch holds pristine MiniMax snapshots, one commit per sync. To pull
upstream changes with a 3-way merge that keeps your edits:

```sh
minimax-update            # tracks configs/nvim-0.12 on MiniMax main
minimax-update nvim-0.13  # after upgrading Neovim, switch reference config
```

It lists the upstream commits, then leaves the merge uncommitted: resolve conflicts, review
`git diff --cached -- nvim`, then `git commit` (or `git merge --abort`). Plugin versions are not
synced; update them with `:lua vim.pack.update()`. Push `minimax-upstream` too.
