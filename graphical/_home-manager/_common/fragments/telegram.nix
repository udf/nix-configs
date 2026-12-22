{ pkgs, ... }: {
  home.packages = with pkgs; [
    telegram-desktop
  ];

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "window-rules-telegram.kdl";
      text = ''
        window-rule {
          match app-id=r#"^org.telegram.desktop$"#
          on-xdg-activate "focus"
        }

        window-rule {
          match app-id=r#"org.telegram.desktop$"# title="^Media viewer$"
          open-floating true
          open-fullscreen false

          default-column-width { proportion 1.0; }
          default-window-height { proportion 1.0; }

          border {
            off
          }
        }
      '';
    })
  ];
}
