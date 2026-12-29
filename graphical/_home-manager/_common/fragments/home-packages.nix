{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # nix
    nixd
    nixfmt
    niv
    nix-tree
    nixpkgs-reviewFull
    nix-eval-jobs
    nix-fast-build

    # tools
    colordiff
    demucs-rs
    e2fsprogs
    evtest
    gifsicle
    (pkgs.callPackage ../packages/gifski.nix { })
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
    nvme-cli
    gh

    # tui
    nvtop

    # dictionaries
    hunspell
    hunspellDicts.en_GB-large

    # graphical tools
    bottles
    gparted-full
    czkawka-full

    # graphical editors
    gimp-with-plugins
    krita
    kdePackages.kdenlive
    aegisub

    # browsers
    ungoogled-chromium

    # chat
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
