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

    # dictionaries
    hunspell
    hunspellDicts.en_GB-large

    # graphical tools
    bottles
    kdePackages.partitionmanager
    gparted-full

    # graphical editors
    gimp
    inkscape
    kdePackages.kdenlive
    aegisub

    # browsers
    ungoogled-chromium

    # chat
    telegram-desktop
    signal-desktop

    # node
    nodejs
    yarn
    prettier
    eslint

    # power
    acpi
    powertop
  ];
}
