{ pkgs, ... }:
{
  # force wayland for drag/drop to work
  home.packages = [
    (pkgs.symlinkJoin {
      name = "audacity-wayland";
      paths = [ pkgs.audacity ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/audacity \
          --set AU_QT_QPA_PLATFORM wayland \
          --set QT_QPA_PLATFORM wayland
      '';
    })
  ];
}
