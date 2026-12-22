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

  fileSystems."/boot-1" = {
    device = "/dev/disk/by-uuid/0BA4-A223";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
      "nofail"
    ];
  };
  fileSystems."/boot-2" = {
    device = "/dev/disk/by-uuid/2788-2A8D";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
      "nofail"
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
  fileSystems."/arch" = {
    device = "bathwater/soap/arch";
    fsType = "zfs";
  };
  fileSystems."/syncthing" = {
    device = "bathwater/soap/syncthing";
    fsType = "zfs";
  };

  fileSystems."/downloads" = {
    device = "bathwater/faucet/downloads";
    fsType = "zfs";
  };
  fileSystems."/games" = {
    device = "bathwater/faucet/games";
    fsType = "zfs";
  };
  fileSystems."/models" = {
    device = "bathwater/faucet/models";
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

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware = {
    cpu.amd.updateMicrocode = true;
    graphics.enable = true;
    enableRedistributableFirmware = true;
  };
}
