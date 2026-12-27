{ config, pkgs, ... }:
let
  ifName = "enp6s0";
in
{
  boot.initrd.availableKernelModules = [ "r8169" ];

  boot.initrd.network = {
    enable = true;
    ssh = {
      enable = true;
      hostKeys = [
        "/var/lib/secrets/initrd/ssh_host_ed25519_key"
      ];
      authorizedKeys = config.users.users.sam.openssh.authorizedKeys.keys;
    };
  };

  boot.initrd.systemd = {
    network = {
      enable = true;
      networks."10-${ifName}" = {
        enable = true;
        matchConfig.Name = ifName;
        address = [
          "192.168.0.102/24"
        ];
        routes = [
          { Gateway = "192.168.0.1"; }
        ];
        # Wait until network interfaces have a routable address
        # https://wiki.archlinux.org/title/Systemd-networkd
        linkConfig.RequiredForOnline = "routable";
      };
    };

    initrdBin = [ pkgs.iproute2 ];

    # flushBeforeStage2 doesn't work when using systemd-networkd in initrd
    services.flush-initrd-network = {
      description = "Flush initrd network configuration before Stage 2";
      wantedBy = [ "initrd-switch-root.target" ];
      before = [ "initrd-switch-root.target" ];
      after = [ "sshd.service" ];
      unitConfig.DefaultDependencies = false;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = [
          "/bin/systemctl stop systemd-networkd.service"
          "/bin/ip addr flush dev ${ifName}"
          "/bin/ip link set dev ${ifName} down"
        ];
      };
    };
  };
}
