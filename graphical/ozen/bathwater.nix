{ ... }:
{
  disko.zfs.enable = true;

  disko.zfs.settings.datasets."bathwater".properties = {
    mountpoint = "none";
    compression = "zstd-fast";
    xattr = "sa";
    acltype = "posix";
    relatime = "on";
    keylocation = "prompt";
  };

  # soap: non-critical, encrypted and no snapshots
  disko.zfs.settings.datasets."bathwater/soap".properties = {
    mountpoint = "none";
    atime = "off";
    "com.sun:auto-snapshot" = "false";
  };

  fileSystems."/" = {
    device = "bathwater/soap/root";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/soap/root".properties = {
    mountpoint = "legacy";
  };

  fileSystems."/nix" = {
    device = "bathwater/soap/nix";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/soap/nix".properties = {
    mountpoint = "legacy";
  };

  fileSystems."/tmp" = {
    device = "bathwater/soap/tmp";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/soap/tmp".properties = {
    quota = 1024 * 1024 * 1024 * 128; # 128G
    mountpoint = "legacy";
    devices = "off";
    setuid = "off";
    sync = "disabled";
  };

  fileSystems."/vm-images" = {
    device = "bathwater/soap/vm-images";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/soap/vm-images".properties = {
    mountpoint = "legacy";
    recordsize = "64K";
    primarycache = "metadata";
  };

  # to be removed
  fileSystems."/arch" = {
    device = "bathwater/soap/arch";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/soap/arch".properties = {
    recordsize = "1M";
    mountpoint = "legacy";
    compression = "zstd-9";
  };

  fileSystems."/syncthing" = {
    device = "bathwater/soap/syncthing";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/soap/syncthing".properties = {
    recordsize = "1M";
    mountpoint = "legacy";
  };

  # ducks: important data
  disko.zfs.settings.datasets."bathwater/ducks".properties = {
    mountpoint = "none";
  };

  fileSystems."/home" = {
    device = "bathwater/ducks/home";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/ducks/home".properties = {
    mountpoint = "legacy";
  };

  fileSystems."/var" = {
    device = "bathwater/ducks/var";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/ducks/var".properties = {
    mountpoint = "legacy";
  };

  fileSystems."/etc" = {
    device = "bathwater/ducks/etc";
    fsType = "zfs";
    neededForBoot = true;
  };
  disko.zfs.settings.datasets."bathwater/ducks/etc".properties = {
    mountpoint = "legacy";
  };

  # faucet: unimportant bulk storage, unencrypted for speed
  disko.zfs.settings.datasets."bathwater/faucet".properties = {
    mountpoint = "none";
    sync = "disabled";
    atime = "off";
    "com.sun:auto-snapshot" = "false";
  };

  fileSystems."/downloads" = {
    device = "bathwater/faucet/downloads";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/faucet/downloads".properties = {
    mountpoint = "legacy";
    recordsize = "1M";
    primarycache = "metadata";
  };

  fileSystems."/games" = {
    device = "bathwater/faucet/games";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/faucet/games".properties = {
    mountpoint = "legacy";
    recordsize = "128K";
  };

  fileSystems."/models" = {
    device = "bathwater/faucet/models";
    fsType = "zfs";
  };
  disko.zfs.settings.datasets."bathwater/faucet/models".properties = {
    mountpoint = "legacy";
    recordsize = "128K";
    compression = "lz4";
    primarycache = "metadata";
  };
}
