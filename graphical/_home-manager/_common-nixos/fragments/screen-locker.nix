{
  pkgs,
  config,
  lib,
  ...
}:
{
  assertions = [
    {
      assertion = config.programs.hyprlock.enable;
      message = "screen-locker.service requires programs.hyprlock.enable to be true";
    }
  ];

  systemd.user.services.screen-locker = {
    Unit = {
      Description = "Screen locker";
      ConditionEnvironment = [
        "WAYLAND_DISPLAY"
      ];
      Requisite = [ config.wayland.systemd.target ];
    };

    Service = {
      Type = "simple";
      ExecStart = lib.getExe config.programs.hyprlock.package;
    };
  };
}
