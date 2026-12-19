{ ... }: {
  services.snirid = {
    enable = true;
    pluginDirs = [
      (builtins.path {
        path = ./plugins;
        name = "riko-plugins";
      })
    ];
    extraPythonPackages = ps: [ ps.dbus-fast ];
  };
}
