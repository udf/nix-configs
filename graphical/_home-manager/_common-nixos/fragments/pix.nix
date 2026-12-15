{ pkgs, ... }: {
  home.packages = [ pkgs.pix ];

  xdg.mimeApps.defaultApplicationPackages = [ pkgs.pix ];
}
