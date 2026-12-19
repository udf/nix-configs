{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # tools
    colordiff
    demucs-rs
    e2fsprogs
    evtest
    gifsicle
    gifski
    hdparm
    hyperfine
    imagemagickBig
    jdupes
    mediainfo
    psmisc
    sshfs
    trash-cli
    whois
    wol
    edir
    binwalk
    cloc
    sops

    # tui
    nvtop

    # dictionaries
    hunspell
    hunspellDicts.en_GB-large

    # graphical tools
    bottles
    gparted-full

    # graphical editors
    gimp-with-plugins
    inkscape-with-extensions
    kdePackages.kdenlive
    aegisub

    # browsers
    ungoogled-chromium

    # chat
    telegram-desktop
    signal-desktop

    # code
    gcc

    nodejs
    yarn
    prettier
    eslint

    # power
    acpi
    powertop
  ];
}
