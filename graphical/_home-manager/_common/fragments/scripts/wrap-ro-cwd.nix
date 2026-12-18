{
  config,
  lib,
  pkgs,
  ...
}:
{
  namedPackages.ro-cwd = pkgs.writeShellScriptBin "wrap-ro-cwd" ''
    bwrap_bin="$(command -v bwrap 2>/dev/null || true)"
    if [ -z "$bwrap_bin" ]; then
      bwrap_bin="${lib.getExe pkgs.bubblewrap}"
    fi

    if [[ "''${NIX_CONFIG-}" != *"eval-cache = false"* ]]; then
      NIX_CONFIG+=$'\neval-cache = false'
    fi
    export NIX_CONFIG
    export XDG_CACHE_HOME="/tmp/scratch/cache"

    uid=$(id -u)
    exec "$bwrap_bin" \
      --ro-bind / / \
      --perms 0700 --tmpfs "/run/user/$uid" \
      --setenv XDG_RUNTIME_DIR "/run/user/$uid" \
      --bind-try "/run/user/$uid/systemd" "/run/user/$uid/systemd" \
      --bind-try "/run/user/$uid/bus" "/run/user/$uid/bus" \
      --bind-try /nix/var/nix/daemon-socket /nix/var/nix/daemon-socket \
      --tmpfs /tmp \
      --bind "$PWD" "$PWD" \
      --dev /dev \
      --proc /proc \
      --tmpfs "$HOME/.ssh" \
      --unshare-user --unshare-pid --unshare-uts --unshare-ipc \
      --die-with-parent -- "$@"
  '';

  namedPackages.ro-cwd-zsh = pkgs.writeShellScriptBin "ro-cwd-zsh" ''
    exec ${lib.getExe config.namedPackages.ro-cwd} zsh "$@"
  '';
}
