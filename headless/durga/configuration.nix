{
  config,
  lib,
  pkgs,
  hostFlakePath,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../_autoload.nix
  ];

  custom.sops.secretDir = builtins.path {
    path = ./secrets;
    name = "host-secrets";
  };

  boot.tmp.cleanOnBoot = true;

  zramSwap = {
    enable = true;
    memoryPercent = 33;
  };
  # boot.kernelPackages = pkgs.linuxPackages_hardened;
  boot.kernel.sysctl = lib.mkForce {
    "vm.swappiness" = 15;
    "vm.overcommit_memory" = 1;
  };

  networking.hostName = "durga";
  networking.enableIPv6 = false;
  networking.nameservers = [
    "1.1.1.1"
    "1.0.0.1"
  ];
  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
  };

  services.openssh.enable = true;
  custom.fail2endlessh.enable = true;
  custom.ipset-block = {
    enable = true;
  };

  time.timeZone = "UTC";
  system.stateVersion = "22.11";

  system.autoUpgrade = {
    enable = true;
    allowReboot = false;
    # flake = inputs.self.outPath;
    operation = "boot";
    flags = [ "-L" ];
    dates = "Fri *-*-* 20:00:00";
  };

  systemd.services.nixos-upgrade = {
    path = with pkgs; [
      git-crypt
    ];
    serviceConfig = {
      ExecStartPre = lib.getExe (
        pkgs.writeShellScriptBin "etc-nixos-flake-update" ''
          cd "$(dirname "$(readlink /etc/nixos/flake.nix)")"
          ${lib.getExe' config.nix.package "nix"} flake update --flake "${hostFlakePath}"
          ./prebuild.sh
        ''
      );
      ExecStartPost = "${config.systemd.package}/bin/shutdown -r +1";
    };
  };

  security.pam.loginLimits = [
    {
      domain = "*";
      type = "soft";
      item = "nofile";
      value = "65536";
    }
    {
      domain = "*";
      type = "hard";
      item = "nofile";
      value = "65536";
    }
  ];

  environment.systemPackages = with pkgs; [
    ffmpeg
    btrfs-progs
    compsize
  ];
}
