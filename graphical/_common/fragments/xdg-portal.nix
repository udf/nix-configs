{ pkgs, lib, ... }: {
  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gnome
      pkgs.xdg-desktop-portal-gtk
      pkgs.kdePackages.xdg-desktop-portal-kde
    ];
    config = {
      common = {
        default = [
          "kde"
          "gtk"
        ];
      };
      niri = {
        # mkForce: replaces programs.niri's [gnome gtk]; kde first, others kept as fallbacks
        default = lib.mkForce [
          "kde"
          "gnome"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = lib.mkForce "kde";
        "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
      };
    };
  };
}
