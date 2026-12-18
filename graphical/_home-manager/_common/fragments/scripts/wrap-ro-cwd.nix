{
  config,
  lib,
  pkgs,
  ...
}:
let
  systemdBusWrapper = pkgs.writeShellScriptBin "systemctl" ''
    for arg in "$@"; do
      if [[ "$arg" == "--user" ]]; then
        exec ${lib.getExe' pkgs.systemd "systemctl"} --machine="$USER@.host" "$@"
      fi
    done
    exec ${lib.getExe' pkgs.systemd "systemctl"} "$@"
  '';
in
{
  namedPackages.ro-cwd = pkgs.writeShellScriptBin "wrap-ro-cwd" ''
    set -euo pipefail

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
    proxy_dir=$(${lib.getExe' pkgs.coreutils "mktemp"} -d)

    # per-user scratch dir inside the real /tmp
    persist_tmp="/tmp/ro-cwd-$uid"
    ${lib.getExe' pkgs.coreutils "install"} -d -m 0700 "$persist_tmp"

    ready_fd=""

    cleanup() {
      if [[ -n "$ready_fd" ]]; then
        exec {ready_fd}<&- 2>/dev/null || true
      fi
      rm -rf "$proxy_dir"
    }
    trap cleanup EXIT

    exec {ready_fd}< <(
      exec ${lib.getExe pkgs.xdg-dbus-proxy} "unix:path=/run/user/$uid/bus" "$proxy_dir/bus" \
        --fd=1 \
        --filter \
        --see="org.freedesktop.systemd1" \
        --call="org.freedesktop.systemd1=GetUnit@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=GetUnitByPID@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=GetUnitByInvocationID@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=ListUnits@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=ListUnitsFiltered@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=ListUnitsByNames@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=ListUnitsByPatterns@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=ListJobs@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=ListUnitFilesByPatterns@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=GetUnitFileState@/org/freedesktop/systemd1" \
        --call="org.freedesktop.systemd1=org.freedesktop.DBus.Properties.Get" \
        --call="org.freedesktop.systemd1=org.freedesktop.DBus.Properties.GetAll" \
        --call="org.freedesktop.systemd1=GetUnitProcesses@/org/freedesktop/systemd1"
    )

    if ! IFS= read -r -n 1 -t 5 _ <&"$ready_fd"; then
      echo "Error: xdg-dbus-proxy failed to become ready" >&2
      exit 1
    fi

    "$bwrap_bin" \
      --ro-bind / / \
      --perms 0700 --tmpfs "/run/user/$uid" \
      --setenv XDG_RUNTIME_DIR "/run/user/$uid" \
      --setenv DBUS_SESSION_BUS_ADDRESS "unix:path=/run/user/$uid/bus" \
      --setenv PATH "${systemdBusWrapper}/bin:$PATH" \
      --setenv ZSH_EXTRA_PROMPT "%B%F{yellow}[%bbwrap-ro%B]" \
      --bind "$proxy_dir/bus" "/run/user/$uid/bus" \
      --bind-try /nix/var/nix/daemon-socket /nix/var/nix/daemon-socket \
      --bind "$persist_tmp" /tmp \
      --bind "$PWD" "$PWD" \
      --dev /dev \
      --proc /proc \
      --tmpfs "$HOME/.ssh" \
      --unshare-pid --unshare-uts --unshare-ipc \
      --die-with-parent -- "$@"
  '';

  namedPackages.ro-cwd-zsh = pkgs.writeShellScriptBin "ro-cwd-zsh" ''
    exec ${lib.getExe config.namedPackages.ro-cwd} ${lib.getExe pkgs.zsh} "$@"
  '';
}
