{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    (import ../_autoload.nix ./.)
  ];

  boot = {
    loader = {
      grub = {
        enable = true;
        efiSupport = true;
        efiInstallAsRemovable = true;
        device = "nodev";
      };
      efi.efiSysMountPoint = "/boot";
    };
    initrd.supportedFilesystems = [ "zfs" ];
    supportedFilesystems = [ "zfs" ];
    zfs = {
      forceImportRoot = true;
      requestEncryptionCredentials = true;
    };
  };

  networking.hostName = "ozen";
  networking.hostId = "12002540";
  services.openssh.enable = true;

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;
  users.users.sam.extraGroups = [ "networkmanager" ];

  # Set your time zone.
  time.timeZone = "Africa/Johannesburg";

  services.xserver.xkb = {
    layout = "us-iso";
    variant = "altgr-intl";
    model = "pc105";
    extraLayouts.us-iso = {
      description = "US International (AltGr) with ISO backslash";
      languages = [ "eng" ];
      symbolsFile = pkgs.writeText "us-iso" ''
        default partial alphanumeric_keys
        xkb_symbols {
          include "pc+us(altgr-intl)+inet(evdev)+compose(ralt)"
          key <LSGT> { [ backslash, bar, backslash, bar ] };
        };
      '';
    };
  };

  console.useXkbConfig = false;
  console.keyMap = "us";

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
