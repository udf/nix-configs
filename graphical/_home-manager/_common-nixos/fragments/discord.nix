{ pkgs, ... }:
{
  home.packages = [
    (pkgs.discord.override {
      withOpenASAR = true;
      withVencord = true;
    })
  ];

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "window-rules-discord.kdl";
      text = ''
        window-rule {
          match app-id=r#"^discord$"#
          on-xdg-activate "focus"
        }
      '';
    })
  ];
}
