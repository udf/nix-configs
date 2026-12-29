{
  inputs,
  ...
}:
{
  imports = [ inputs.wayland-pipewire-idle-inhibit.homeModules.default ];

  services.wayland-pipewire-idle-inhibit = {
    enable = true;
    systemdTarget = "graphical-session.target";
    settings = {
      verbosity = "INFO";
      media_minimum_duration = 5;
      idle_inhibitor = "wayland";
      node_blacklist = [
        { app_name = "Music Player Daemon"; }
      ];
    };
  };

  systemd.user.services.wayland-pipewire-idle-inhibit = {
    Unit = {
      PartOf = [ "graphical-session.target" ];
      ConditionEnvironment = [ "WAYLAND_DISPLAY" ];
    };
  };
}
