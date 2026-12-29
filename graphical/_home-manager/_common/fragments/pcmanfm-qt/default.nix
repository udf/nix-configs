{ lib, pkgs, ... }:
let
  pcmanfmQtPkg = (
    pkgs.pcmanfm-qt.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./path-and-appname-in-window-title.patch ];
    })
  );
in
{
  home.packages = with pkgs; [
    pcmanfmQtPkg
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

  systemd.user.services.pcmanfm-qt = {
    Unit = {
      Description = "PCManFM-Qt file manager daemon";
      Documentation = [ "man:pcmanfm-qt(1)" ];
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      ConditionEnvironment = [ "WAYLAND_DISPLAY" ];
    };

    Service = {
      ExecStart = "${pcmanfmQtPkg}/bin/pcmanfm-qt --daemon-mode";
      Restart = "on-failure";
      RestartSec = 3;
    };

    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "pcmanfm-qt.kdl";
      text = ''
        // float all windows except for main browser windows
        window-rule {
          match app-id=r#"^pcmanfm-qt$"#
          open-floating true
        }

        window-rule {
          match app-id=r#"^pcmanfm-qt$"# title=r#"^PCManFM-Qt: "#
          open-floating false
        }

        binds {
          Mod+B hotkey-overlay-title="Run: pcmanfm-qt" { spawn "pcmanfm-qt"; }
        }
      '';
    })
  ];
}
