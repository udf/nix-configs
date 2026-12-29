{
  config,
  lib,
  pkgs,
  ...
}:
let
  serviceOpts = {
    serviceConfig = {
      Restart = lib.mkForce "always";
      RestartSec = lib.mkForce 5;
      RestartMode = lib.mkForce "direct";
    };
  };
  groupName = config.services.qbittorrent.group;
  qbittorrentRules = "g:${groupName}:rwX,d:g:${groupName}:rwX";

  flood = pkgs.callPackage ../../../common/packages/flood { };

  mediaAclConf = pkgs.writeText "media-acls.conf" ''
    A+ /downloads/qbit - - - - ${qbittorrentRules}
    A+ /booty/media/qbit - - - - ${qbittorrentRules}
    A+ /syncthing/durga/flexget - - - - ${qbittorrentRules}
  '';
in
{
  services.qbittorrent = {
    enable = true;
    profileDir = "/var/lib/qbittorrent/.config";
    webuiPort = 8081;
    openFirewall = false;
  };

  services.flood = {
    enable = true;
    openFirewall = false;
    host = "localhost";
    port = 3000;
    package = flood;
  };

  networking.firewall = {
    allowedTCPPorts = [ 32469 ];
    allowedUDPPorts = [ 32469 ];
  };

  users.users.sam.extraGroups = [ groupName ];

  systemd.services.apply-qbit-acls = {
    description = "Apply ACLs to qbit download directories after mounts are ready";
    wantedBy = [ "multi-user.target" ];

    unitConfig.RequiresMountsFor = [
      "/downloads/qbit"
      "/booty/media/qbit"
      "/syncthing/durga/flexget"
    ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.systemd}/bin/systemd-tmpfiles --create ${mediaAclConf}";
    };
  };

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
