{
  config,
  lib,
  pkgs,
  ...
}:
let
  real = {
    name = "SKYDATA S.P.A. TV-monitor 0x01010101";
    port = "HDMI-A-1";
    w = 3840;
    h = 2160;
    x = 2560;
    y = 0;
  };
  virtual = {
    topName = "SKYDATA-virtual-split-top";
    bottomName = "SKYDATA-virtual-split-bottom";
    w = real.w;
    h = real.h / 2;
  };
  getVirtualOutputBlocks =
    {
      name,
      x,
      y,
    }:
    ''
      output "${name}" {
        mode "${toString virtual.w}x${toString virtual.h}@240.000"
        position x=${toString x} y=${toString y}
        create-virtual
        scale 1.0
        layout {
          preset-column-widths {
            proportion 0.25
            proportion 0.5
          }
        }
      }
      window-rule {
        match app-id=r#"at\.yrlf\.wl_mirror$"# title="^${name}$"
        default-floating-position relative-to="top-right" x=${toString (x - real.x)} y=${toString (y - real.y)}
        default-column-width { fixed ${toString virtual.w}; }
        default-window-height { fixed ${toString virtual.h}; }
        open-on-output "${real.name}"
        open-floating true
        open-focused true

        border {
          off
        }
        focus-ring {
          off
        }
      }
    '';
in
{
  custom.niri.extraConfigFiles = [
    (pkgs.writeTextFile {
      name = "tv-virtual-split.kdl";
      text = ''
        output "${real.name}" {
          position x=${toString (real.x + real.w + 200)} y=${toString real.y}
          mode "${toString real.w}x${toString real.h}@60.000"
          max-bpc 16
          scale 1
          screenshot-ui-passthrough
          hidden-from-switching
        }

        ${getVirtualOutputBlocks {
          name = virtual.topName;
          x = real.x;
          y = real.y;
        }}

        ${getVirtualOutputBlocks {
          name = virtual.bottomName;
          x = real.x;
          y = real.y + real.h / 2;
        }}
      '';
    })
  ];

  systemd.user.services =
    let
      getCommand =
        outputName:
        lib.escapeShellArgs [
          (lib.getExe pkgs.wl-mirror)
          "--scaling"
          "nearest"
          "--backend"
          "screencopy-dmabuf"
          "--title"
          outputName
          outputName
        ];
      commonServiceOptions = {
        Unit = {
          After = [
            "niri.service"
            config.wayland.systemd.target
          ];
          PartOf = [ config.wayland.systemd.target ];
          Requisite = [ config.wayland.systemd.target ];
          ConditionEnvironment = [
            "WAYLAND_DISPLAY"
            "NIRI_SOCKET"
          ];
        };

        Install = {
          WantedBy = [ config.wayland.systemd.target ];
        };

        Service = {
          Type = "simple";
          Restart = "always";
          RestartSec = 5;
          Nice = -10;
        };
      };
    in
    {
      virtual-split-top = lib.mkMerge [
        commonServiceOptions
        {
          Unit.Description = "wl-mirror instance for virtual split upper section";
          Service.ExecStart = getCommand virtual.topName;
        }
      ];

      virtual-split-bottom = lib.mkMerge [
        commonServiceOptions
        {
          Unit.Description = "wl-mirror instance for virtual split lower section";
          Unit.After = [ "virtual-split-top.service" ];
          Service.ExecStart = getCommand virtual.bottomName;
        }
      ];
    };

  programs.waybar.settings = {
    topBar.output = [
      "!${real.port}"
      "!${virtual.bottomName}"
      "${virtual.topName}"
    ];
    bottomBar.output = [
      "${virtual.bottomName}"
    ];
  };
}
