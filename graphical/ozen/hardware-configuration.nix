{
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/0BA4-A223";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };

  fileSystems."/" = {
    device = "bathwater/soap/root";
    fsType = "zfs";
  };
  fileSystems."/nix" = {
    device = "bathwater/soap/nix";
    fsType = "zfs";
  };
  fileSystems."/tmp" = {
    device = "bathwater/soap/tmp";
    fsType = "zfs";
  };
  fileSystems."/downloads" = {
    device = "bathwater/soap/downloads";
    fsType = "zfs";
  };
  fileSystems."/games" = {
    device = "bathwater/soap/games";
    fsType = "zfs";
  };

  fileSystems."/home" = {
    device = "bathwater/ducks/home";
    fsType = "zfs";
  };
  fileSystems."/var" = {
    device = "bathwater/ducks/var";
    fsType = "zfs";
  };

  fileSystems."/arch" = {
    device = "/dev/disk/by-uuid/55926912-e57e-4a9d-8eed-7f5979e369fd";
    fsType = "btrfs";
    options = [
      "ro"
      "nofail"
      "x-systemd.automount"
      "x-systemd.device-timeout=5s"
    ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware = {
    cpu.amd.updateMicrocode = true;
    graphics.enable = true;
    enableRedistributableFirmware = true;
  };
}
