{ lib, ... }:
{
  home-manager.owner =
    { ... }@hm:
    let
      niriCmd = lib.getExe' hm.config.wayland.windowManager.niri.package "niri";
      kbdBacklightExe = lib.getExe hm.config.namedPackages.kbd-backlight;
    in
    {
      custom.swayidle.commands.displayOn = ''
        ${niriCmd} msg action power-on-monitors
        ${kbdBacklightExe} --silent 1
      '';
      custom.swayidle.commands.displayOff = ''
        ${niriCmd} msg action power-off-monitors
        ${kbdBacklightExe} --silent 0
      '';
    };

  services.acpid.handlers = {
    user-restart-swayidle = {
      event = "ac_adapter/*";
      action = "systemctl --user -M sam@ try-restart swayidle.service";
    };
  };
}
