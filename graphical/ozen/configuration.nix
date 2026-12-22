{
  inputs,
  ...
}:

{
  imports = [
    inputs.disko-zfs.nixosModules.default
    ./hardware-configuration.nix
    ../_autoload.nix
  ];

  custom.sops.secretDir = builtins.path {
    path = ./secrets;
    name = "host-secrets";
  };

  boot = {
    loader = {
      grub = {
        enable = true;
        efiSupport = true;
        efiInstallAsRemovable = true;
        mirroredBoots = [
          {
            path = "/boot-1";
            efiSysMountPoint = "/boot-1";
            devices = [ "nodev" ];
          }
          {
            path = "/boot-2";
            efiSysMountPoint = "/boot-2";
            devices = [ "nodev" ];
          }
        ];
      };
    };
    initrd.supportedFilesystems = [ "zfs" ];
    supportedFilesystems = [ "zfs" ];
    zfs = {
      forceImportRoot = false;
      requestEncryptionCredentials = true;
    };
    kernelParams = [
      "preempt=full"
      "sysrq_always_enabled=1"
      "threadirqs"
      "amdgpu.gpu_recovery=1"
      "amdgpu.ppfeaturemask=0xffff7fff"
    ];
  };

  networking.hostName = "ozen";
  networking.hostId = "12002540";
  services.openssh.enable = true;

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;
  users.users.sam.extraGroups = [ "networkmanager" ];

  # Set your time zone.
  time.timeZone = "Africa/Johannesburg";

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?
}
