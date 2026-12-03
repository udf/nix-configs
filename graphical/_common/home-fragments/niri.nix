{ config, ... }:
let
  niriPkg = config.home-manager.owner.wayland.windowManager.niri.package;
in
{
  home-manager.owner = {
    wayland.windowManager.niri = {
      enable = true;
    };
  };

  services.displayManager = {
    defaultSession = "niri";
    sessionPackages = [ niriPkg ];
  };
}
