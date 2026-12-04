{ pkgs, ... }:
{
  services.xserver.xkb = {
    layout = "us-iso";
    variant = "altgr-intl";
    model = "pc105";
    extraLayouts.us-iso = {
      description = "US International (AltGr) with ISO backslash";
      languages = [ "eng" ];
      symbolsFile = pkgs.writeText "us-iso" ''
        default partial alphanumeric_keys
        xkb_symbols {
          include "pc+us(altgr-intl)+inet(evdev)+compose(ralt)"
          key <LSGT> { [ backslash, bar, backslash, bar ] };
        };
      '';
    };
  };

  console.useXkbConfig = false;
  console.keyMap = "us";
}
