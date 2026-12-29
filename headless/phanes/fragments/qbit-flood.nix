{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  unstable = import inputs.nixpkgs-unstable { system = pkgs.stdenv.hostPlatform.system; };
  flood = unstable.callPackage ../../../common/packages/flood { };
  serviceOpts = {
    after = [ "backup-qbit.automount" ];
    requires = [ "backup-qbit.automount" ];
    serviceConfig = {
      Restart = lib.mkForce "always";
      RestartSec = lib.mkForce 5;
      RestartMode = lib.mkForce "direct";
    };
  };
in
{
  services.qbittorrent = {
    enable = true;
    profileDir = "/var/lib/qbittorrent/.config";
    webuiPort = 8081;
    openFirewall = true;
    package = unstable.qbittorrent-nox;
  };

  services.flood = {
    enable = true;
    openFirewall = true;
    host = "0.0.0.0";
    port = 3000;
    package = flood;
  };

  environment.etc."qbit/on_done.sh".source = pkgs.writeScript "on_done.sh" ''
    #!${pkgs.bash}/bin/bash
    # on_done.sh "%N" "%F" "/path/to/dest/" {syncthing api key} {syncthing folder id}
    echo "<4>Download completed: $1"
    cp -al "$2" "$3"
    ${lib.getExe pkgs.curl} -s -X POST -H "X-API-Key:$4" "http://localhost:8384/rest/db/scan?folder=$5"
  '';

  networking.firewall = {
    allowedTCPPorts = [ 32431 ];
    allowedUDPPorts = [ 32431 ];
  };

  custom.ipset-block.exceptPorts = [ 32431 ];

  users.users.sam.extraGroups = [ "qbittorrent" ];

  systemd.services.qbittorrent = lib.mkMerge [
    serviceOpts
    {
      serviceConfig = {
        LimitNOFILE = 65536;
        IOSchedulingClass = "idle";
        IOSchedulingPriority = 7;
        MemoryAccounting = "true";
        MemoryHigh = "4G";
        MemoryMax = "4G";
        MemorySwapMax = "2G";
        ExecStartPre = [
          # prevent stale but reused pid in lockfile from causing a restart loop
          "-${pkgs.coreutils}/bin/rm -f ${config.services.qbittorrent.profileDir}/qBittorrent/config/lockfile"
        ];
      };
    }
  ];
  systemd.services.flood = lib.mkMerge [
    serviceOpts
    {
      serviceConfig.RestrictAddressFamilies = [ "AF_NETLINK" ];
    }
  ];
}
