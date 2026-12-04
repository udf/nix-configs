{ osConfig, ... }: {
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        icon-theme = "Papirus";
        dpi-aware = "no";
        font = "Hack Nerd Font:size=16";
      };
    };
  };

  catppuccin.fuzzel = {
    enable = true;
    inherit (osConfig.custom.catppuccin) flavor accent;
  };
}
