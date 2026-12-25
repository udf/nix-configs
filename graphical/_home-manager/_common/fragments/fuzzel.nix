{ osConfig, pkgs, ... }: {
  imports = [ ./alacritty.nix ];

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        icon-theme = "Papirus";
        dpi-aware = "no";
        font = "Hack Nerd Font:size=16";
        terminal = "alacritty -e";
      };
    };
  };

  catppuccin.fuzzel = {
    enable = true;
    inherit (osConfig.custom.catppuccin) flavor accent;
  };

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "binds-fuzzel.kdl";
      text = ''
        binds {
          Mod+D hotkey-overlay-title="Run: fuzzel" { spawn "fuzzel"; }
        }
      '';
    })
  ];
}
