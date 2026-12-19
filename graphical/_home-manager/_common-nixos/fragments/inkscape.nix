{ pkgs, ... }: {
  home.packages = with pkgs; [
    inkscape-with-extensions
  ];

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "window-rules-inkscape.kdl";
      text = ''
        window-rule {
          match app-id=r#"org.inkscape.Inkscape"#
          exclude title=r#".* - Inkscape$"#
          open-floating true
        }
      '';
    })
  ];
}
