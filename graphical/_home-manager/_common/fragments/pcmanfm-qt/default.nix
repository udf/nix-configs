{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [
    (pcmanfm-qt.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./path-and-appname-in-window-title.patch ];
    }))
    lxmenu-data
    shared-mime-info
    kdePackages.qtsvg
  ];

  # generate thumbnails for files up to 1GB in size
  home.activation.pcmanfmQtThumbnailLimit = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    conf="$HOME/.config/pcmanfm-qt/default/settings.conf"
    if [ -f "$conf" ]; then
      ${pkgs.crudini}/bin/crudini --set "$conf" Thumbnail MaxThumbnailFileSize ${toString (1024 * 1024 * 1)}
    fi
  '';

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "binds-pcmanfm-qt.kdl";
      text = ''
        binds {
          Mod+B hotkey-overlay-title="Run: pcmanfm-qt" { spawn "pcmanfm-qt"; }
        }
      '';
    })
  ];
}
