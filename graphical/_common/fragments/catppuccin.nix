{
  config,
  pkgs,
  ...
}:
{
  catppuccin = {
    enable = true;
    autoEnable = true;
    inherit (config.custom.catppuccin) flavor accent sources;
  };

  # fixes svg icons
  programs.gdk-pixbuf.modulePackages = [ pkgs.librsvg ];
}
