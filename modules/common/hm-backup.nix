{ pkgs, ... }:
# When activation finds an existing file in the way of a managed one, keep the
# old file and tell me. Home Manager already skips files that are byte-for-byte
# identical, so this only runs when the two versions differ.
let
  backup = pkgs.writeShellScript "hm-backup" ''
    target="$1"
    backup="$target.hm-bak-$(${pkgs.coreutils}/bin/date +%Y%m%d-%H%M%S)"
    ${pkgs.coreutils}/bin/mv -- "$target" "$backup" || exit 1
    msg="$target differed from the new config; old version kept at $backup. Compare: diff '$backup' '$target'"
    echo "hm-backup: $msg" >&2
    ${pkgs.libnotify}/bin/notify-send --urgency=critical --app-name=home-manager \
      "home-manager replaced a file that differed" "$msg" 2>/dev/null || true
  '';
in
{
  home.backupCommand = "${backup}";
}
