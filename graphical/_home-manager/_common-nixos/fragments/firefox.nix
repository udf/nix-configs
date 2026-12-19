{ config, pkgs, ... }: {
  programs.firefox = {
    enable = true;
    configPath = "${config.xdg.configHome}/mozilla/firefox";
  };

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "window-rules-firefox.kdl";
      text = ''
        window-rule {
          match app-id=r#"firefox$"# title="^Picture-in-Picture$"
          open-floating true
        }

        window-rule {
          match app-id=r#"firefox$"#
          open-maximized true
        }
      '';
    })
  ];
}
