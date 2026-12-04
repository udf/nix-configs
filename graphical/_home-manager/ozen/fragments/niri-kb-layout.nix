{
  osConfig,
  pkgs,
  ...
}:
let
  layoutFile = pkgs.writeText "us-iso.xkb" ''
    xkb_keymap {
      xkb_keycodes  { include "evdev+aliases(qwerty)" };
      xkb_types     { include "complete" };
      xkb_compat    { include "complete" };
      ${osConfig.services.xserver.xkb.extraLayouts.us-iso.symbolsFile.text}
      xkb_geometry  { include "pc(pc105)" };
    };
  '';
in
{
  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "kb-layout.kdl";
      text = ''
        input {
          keyboard {
            xkb {
              file "${layoutFile}"
            }
          }
        }
      '';
    })
  ];
}
