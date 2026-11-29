{ ... }: {
  services.snirid = {
    enable = true;
    pluginDirs = [ ./plugins ];
    extraPythonPackages = ps: [ ps.dbus-fast ];
  };
}
