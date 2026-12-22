{
  config,
  lib,
  pkgs,
  ...
}:
{
  home-manager.owner = {
    home.packages = with pkgs; [
      ddcutil
      ddcui
    ];

    xdg.desktopEntries =
      lib.mapAttrs'
        (
          inputName: hexCode:
          lib.nameValuePair "ddcutil-DELL-S2721DGF-Input-${inputName}" {
            name = "DELL S2721DGF: ${inputName} Input";
            exec = ''${lib.getExe pkgs.ddcutil} --model "DELL S2721DGF" setvcp 60 ${hexCode}'';
            icon = config.custom.icons.findIconPath "display-symbolic";
            comment = "Changes the input of a connected DELL S2721DGF to ${inputName}";
          }
        )
        {
          DP = "0x10";
          HDMI1 = "0x11";
          HDMI2 = "0x12";
        };

    programs.zsh.shellAliases = {
      dell_S2721DGF_brightness = "ddcutil --model 'DELL S2721DGF' setvcp 10";
    };
  };

  hardware.i2c.enable = true;
  users.users.sam.extraGroups = [ "i2c" ];
}
