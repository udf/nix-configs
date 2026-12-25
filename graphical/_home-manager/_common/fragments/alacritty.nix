{
  osConfig,
  pkgs,
  ...
}:
let
  inherit (osConfig.custom.catppuccin.black) paletteHexExtra;
in
{
  programs.alacritty = {
    enable = true;
    package = pkgs.alacritty-graphics;
    settings = {
      window = {
        opacity = 0.85;
        blur = true;
      };
      colors.normal = {
        red = paletteHexExtra.darkRed;
        green = paletteHexExtra.darkGreen;
        yellow = paletteHexExtra.darkYellow;
        blue = paletteHexExtra.darkBlue;
        magenta = paletteHexExtra.darkPink;
        cyan = paletteHexExtra.darkTeal;
      };
    };
  };

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "window-rules-alacritty.kdl";
      text = ''
        window-rule {
          match app-id="^Alacritty$"

          background-effect {
            blur true
          }
        }
      '';
    })
    (pkgs.writeTextFile {
      name = "binds-alacritty.kdl";
      text = ''
        binds {
          Mod+C hotkey-overlay-title="Run: alacritty" { spawn "alacritty"; }
        }
      '';
    })
  ];
}
