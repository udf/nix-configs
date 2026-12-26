{ config, ... }: {
  home-manager.owner = {
    xdg.configFile."autostart/input-remapper-autoload.desktop".source =
      "${config.services.input-remapper.package}/share/applications/input-remapper-autoload.desktop";
  };

  services.input-remapper = {
    enable = true;
    enableUdevRules = true;
  };
}
