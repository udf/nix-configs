{ config, pkgs, ... }:
let
  niriPkg = config.home-manager.owner.wayland.windowManager.niri.package;
in
{
  home-manager.owner = {
    wayland.windowManager.niri = {
      enable = true;
    };
  };

  systemd.packages = [
    (pkgs.writeTextDir "lib/systemd/user/niri.service.d/priority.conf" ''
      [Service]
      Nice=-10
      CPUWeight=500
    '')
  ];

  programs.niri = {
    enable = true;
    package = niriPkg;
    useNautilus = false;
  };

  services.displayManager = {
    defaultSession = "niri";
    sessionPackages = [ niriPkg ];
  };
}
