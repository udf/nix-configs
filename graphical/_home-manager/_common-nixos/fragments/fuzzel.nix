{ osConfig, ... }: {
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        icon-theme = "Papirus";
        dpi-aware = "no";
      };
    };
  };

  catppuccin.fuzzel = {
    enable = true;
    inherit (osConfig.custom.catppuccin) flavor accent;
  };
}
