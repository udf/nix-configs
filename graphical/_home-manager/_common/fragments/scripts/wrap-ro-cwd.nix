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

  systemdReadOnlyRules = [
    "--filter"
    ''--see="org.freedesktop.systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.GetUnit@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.GetUnitByPID@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.GetUnitByInvocationID@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.ListUnits@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.ListUnitsFiltered@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.ListUnitsByNames@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.ListUnitsByPatterns@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.ListJobs@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.ListUnitFilesByPatterns@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.GetUnitFileState@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Manager.GetUnitProcesses@/org/freedesktop/systemd1"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.systemd1.Unit.GetProcesses"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.DBus.Properties.Get"''
    ''--call="org.freedesktop.systemd1=org.freedesktop.DBus.Properties.GetAll"''
  ];

  rulesStr = lib.concatStringsSep " \\\n        " systemdReadOnlyRules;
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
      exec ${lib.getExe pkgs.xdg-dbus-proxy} \
        --fd=1 \
        "unix:path=/run/user/$uid/bus" "$proxy_dir/bus" \
        ${rulesStr} \
        "unix:path=/run/dbus/system_bus_socket" "$proxy_dir/system_bus_socket" \
        ${rulesStr}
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
      --setenv ZSH_SHOW_PROMPT_SEQ "1" \
      --setenv HISTFILE "/tmp/zsh_history" \
      --unsetenv XDG_SESSION_ID \
      --unsetenv XDG_SEAT \
      --unsetenv XDG_VTNR \
      --unsetenv NOTIFY_SOCKET \
      --bind "$proxy_dir/bus" "/run/user/$uid/bus" \
      --bind "$proxy_dir/system_bus_socket" "/run/dbus/system_bus_socket" \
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
