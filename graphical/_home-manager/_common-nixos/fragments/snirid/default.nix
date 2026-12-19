{ pkgs, ... }: {
  custom.niri.extraConfigFiles = [
    # plugins/regent_urgent.py
    (pkgs.writeTextFile {
      name = "focus-recent-urgent.kdl";
      text = ''
        binds {
          Mod+Z { spawn "systemctl" "--user" "kill" "-s" "SIGUSR1" "snirid.service"; }
        }
      '';
    })
  ];

  services.snirid = {
    enable = true;
    pluginDirs = [
      (builtins.path {
        path = ./plugins;
        name = "common-plugins";
      })
    ];
  };
}
