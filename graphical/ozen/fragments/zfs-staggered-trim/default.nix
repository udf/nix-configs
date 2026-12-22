{ pkgs, lib, ... }:
let
  trimScript = pkgs.writers.writeBashBin "zfs-staggered-trim.sh" (
    builtins.readFile ./zfs-staggered-trim.sh
  );
in
{
  services.zfs.trim.enable = false;

  systemd.services.zfs-staggered-trim = {
    description = "Staggered ZFS TRIM per vdev";
    restartIfChanged = false;
    path = [
      pkgs.zfs
      pkgs.jq
    ];
    serviceConfig = {
      Type = "oneshot";
      IOSchedulingClass = "idle";
      CPUSchedulingPolicy = "idle";
      ExecStart = lib.getExe trimScript;
    };
  };

  systemd.timers.zfs-staggered-trim = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
    };
  };
}
