{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    # tools
    gcc
    hyperfine
    demucs-rs
    sshfs
    wol
    e2fsprogs

    # tui
    nvtop

    # graphical tools
    bottles
    kdePackages.partitionmanager
    gparted-full

    # graphical editors
    gimp
    inkscape
    kdePackages.kdenlive
    aegisub

    # chat
    telegram-desktop
    signal-desktop

    # node
    nodejs
    prettier
    eslint

    # power
    acpi
    powertop
  ];
}
