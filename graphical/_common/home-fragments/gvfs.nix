{ ... }: {
  services.gvfs.enable = true;
  systemd.user.services.gvfs-daemon.restartIfChanged = false;

  home-manager.owner = {
    systemd.user.services.gvfs-daemon.Service.X-RestartIfChanged = false;
  };
}
