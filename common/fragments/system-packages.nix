{
  lib,
  pkgs,
  ...
}:

{
  environment.systemPackages = with pkgs; [
    # version control
    git
    git-crypt

    # network and transfer utilities
    wget
    aria2

    # archiving
    zip
    unzip
    atool
    p7zip

    # hardware/system inspection
    tree
    file
    lsof
    lm_sensors
    usbutils
    pciutils
    compsize
    nix-diff

    # shell utilities
    jq
    ldns
    moreutils
    ripgrep
    pv
    expect
    (lib.hiPrio parallel)

    # interactive
    ncdu
    tmux
    htop
    iotop-c
    btop
  ];
}
