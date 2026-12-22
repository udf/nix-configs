{
  inputs,
  pkgs,
  lib,
  ...
}:
let
  math = inputs.nix-math.lib.math;
  splitEdid = pkgs.runCommand "virtual-split-edid" { } ''
    mkdir -p $out/lib/firmware/edid
    cp ${./edid_3840x1080_240.bin} $out/lib/firmware/edid/virtual-split-edid
  '';

  real = {
    name = "SKYDATA S.P.A. TV-monitor 0x01010101";
    port = "HDMI-A-1";
    w = 3840;
    h = 2160;
    x = 2560;
    y = 0;
    diagonalSize = 100 / 2.54;
  };
  virtual = {
    top = {
      port = "DP-2";
      windowName = "SKYDATA-virtual-split-top";
      mode = "${toString virtual.w}x${toString virtual.h}@239.815";
    };
    bottom = {
      port = "HDMI-A-2";
      windowName = "SKYDATA-virtual-split-bottom";
      mode = "${toString virtual.w}x${toString virtual.h}@120.011";
    };
    w = real.w;
    h = real.h / 2;
    diagonalSize =
      let
        vw = virtual.w * 1.0;
        vh = virtual.h * 1.0;
        rw = real.w * 1.0;
        rh = real.h * 1.0;
      in
      math.sqrt ((vw * vw + vh * vh) / (rw * rw + rh * rh)) * real.diagonalSize;
  };
  getVirtualOutputBlocks =
    {
      mode,
      port,
      windowName,
      x,
      y,
    }:
    ''
      output "${port}" {
        mode "${mode}"
        position x=${toString x} y=${toString y}
        scale 1.0
        layout {
          preset-column-widths {
            proportion 0.25
            proportion 0.5
          }
        }
      }
      window-rule {
        match app-id=r#"at\.yrlf\.wl_mirror$"# title="^${windowName}$"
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
  hardware.firmware = [ splitEdid ];

  security.wrappers.wl-mirror =
    let
      wl-mirror-highprio = pkgs.wl-mirror.overrideAttrs (old: {
        # Request a high-priority GL context (EGL_IMG_context_priority) so the GPU
        # driver schedules wl-mirror's render work ahead of normal-priority clients.
        # EGL_CONTEXT_PRIORITY_LEVEL_IMG = 0x3100
        # EGL_CONTEXT_PRIORITY_HIGH_IMG  = 0x3101
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/egl.c \
            --replace-fail "EGL_CONTEXT_MINOR_VERSION, 0," "EGL_CONTEXT_MINOR_VERSION, 0, 0x3100, 0x3101,"
        '';
      });
    in
    {
      owner = "root";
      group = "root";
      capabilities = "cap_sys_nice+ep";
      source = "${wl-mirror-highprio}/bin/wl-mirror";
    };

  boot.kernelParams = [
    "drm.edid_firmware=${virtual.bottom.port}:edid/virtual-split-edid,${virtual.top.port}:edid/virtual-split-edid"
    "video=${virtual.bottom.port}:e"
    "video=${virtual.top.port}:e"
  ];

  home-manager.owner = { osConfig, config, ... }: {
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
            inherit (virtual.top) port windowName mode;
            x = real.x;
            y = real.y;
          }}

          ${getVirtualOutputBlocks {
            inherit (virtual.bottom) port windowName mode;
            x = real.x;
            y = real.y + real.h / 2;
          }}
        '';
      })
    ];

    systemd.user.services =
      let
        getCommand =
          { port, windowName }:
          lib.escapeShellArgs [
            "${osConfig.security.wrapperDir}/${osConfig.security.wrappers.wl-mirror.program}"
            "--scaling"
            "nearest"
            "--backend"
            "screencopy-dmabuf"
            "--title"
            windowName
            port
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
            CPUSchedulingPolicy = "rr";
            CPUSchedulingPriority = 10;
          };
        };
      in
      {
        virtual-split-top = lib.mkMerge [
          commonServiceOptions
          {
            Unit.Description = "wl-mirror instance for virtual split upper section";
            Service.ExecStart = getCommand { inherit (virtual.top) port windowName; };
          }
        ];

        virtual-split-bottom = lib.mkMerge [
          commonServiceOptions
          {
            Unit.Description = "wl-mirror instance for virtual split lower section";
            Unit.After = [ "virtual-split-top.service" ];
            Service.ExecStart = getCommand { inherit (virtual.bottom) port windowName; };
          }
        ];
      };

    programs.waybar.settings = {
      topBar.output = [
        "!${real.port}"
        "!${virtual.bottom.port}"
        "${virtual.top.port}"
      ];
      bottomBar.output = [
        "${virtual.bottom.port}"
      ];
    };

    custom.tiled-cats-wallpaper = {
      enable = true;
      monitors = {
        "${real.port}" = {
          width = real.w;
          height = real.h;
          inherit (real) diagonalSize;
        };
        "${virtual.top.port}" = {
          width = virtual.w;
          height = virtual.h;
          inherit (virtual) diagonalSize;
        };
        "${virtual.bottom.port}" = {
          width = virtual.w;
          height = virtual.h;
          inherit (virtual) diagonalSize;
        };
      };
    };
  };
}
