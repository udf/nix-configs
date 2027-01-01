{ inputs, ... }: {
  custom.devShell.pythonPackageFns = [
    (ps: [ (ps.callPackage inputs.snirid.lib.snirid { }) ])
  ];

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
