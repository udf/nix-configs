{ config, lib, ... }:
let
  referencedDesktopFiles = lib.unique (
    lib.flatten (
      (lib.attrValues config.xdg.mimeApps.defaultApplications)
      ++ (lib.attrValues config.xdg.mimeApps.associations.added)
    )
  );
  desktop = "niri";
in
{
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "application/xhtml+xml" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
      "application/pdf" = "firefox.desktop";
      "inode/directory" = "pcmanfm-qt.desktop";
      "x-scheme-handler/tg" = "org.telegram.desktop.desktop";
    };
  };

  # move ~/.config/mimeapps.list to ~/.config/$desktop-mimeapps.list
  xdg.configFile."mimeapps.list".enable = false;
  xdg.configFile."${desktop}-mimeapps.list".source = config.xdg.configFile."mimeapps.list".source;

  home.extraBuilderCommands = ''
    for f in ${lib.escapeShellArgs referencedDesktopFiles}; do
      if [ ! -e "$out/home-path/share/applications/$f" ] && [ ! -e "/run/current-system/sw/share/applications/$f" ]; then
        echo "ERROR: xdg.mimeApps references missing desktop file: $f" >&2
        exit 1
      fi
    done
  '';
}
