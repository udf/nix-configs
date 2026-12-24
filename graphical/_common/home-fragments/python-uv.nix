{
  pkgs,
  lib,
  config,
  ...
}:
let
  uvPkg = pkgs.symlinkJoin {
    name = "uv-wrapped";
    paths = [ pkgs.uv ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/uv \
        --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.gcc ]}
    '';
    meta = pkgs.uv.meta;
  };

  uvActivationPkg = pkgs.writeShellScriptBin "uv" ''
    exit 0
  '';

  replaceUvActivationPkg =
    script: lib.replaceStrings [ (lib.getExe uvActivationPkg) ] [ (lib.getExe uvPkg) ] script;

  pythonPkg = pkgs.python3.withPackages (
    ps: with ps; [
      numpy
      matplotlib
      ffmpeg-python
    ]
  );
in
{
  home-manager.owner = {
    home.packages = [
      pkgs.pypy3
      pythonPkg
      uvPkg
    ];

    home.sessionVariables = {
      NIX_PYTHON_PATH = "${lib.getExe pythonPkg}";
    };

    programs.uv = {
      enable = true;
      package = (lib.lowPrio uvActivationPkg);
      python = {
        versions = [ "3.15" ];
        prune = true;
      };
      tool = {
        prune = true;
        packages = [
          "gallery-dl @ https://codeberg.org/mikf/gallery-dl/archive/master.tar.gz"
          "yt-dlp[default] @ https://github.com/yt-dlp/yt-dlp/archive/master.tar.gz"
        ];
      };
      settings = {
        python-preference = "only-managed";
      };
    };

    systemd.user.timers.uv-sync = {
      Unit.Description = "Daily uv Python and tool sync";
      Timer = {
        OnCalendar = "daily";
        RandomizedDelaySec = "20min";
        AccuracySec = "1s";
        Persistent = true;
      };
      Install.WantedBy = [ "timers.target" ];
    };

    systemd.user.services.uv-sync = {
      Unit = {
        Description = "uv Python and tool sync";
        Wants = [
          "uv-python.service"
          "uv-tool.service"
        ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${pkgs.coreutils}/bin/true";
      };
    };

    systemd.user.services.uv-python = {
      Unit = {
        Description = "Manage uv-managed Python installations";
        After = [ "network-online.target" ];
        Wants = [ "network-online.target" ];
      };
      Service = {
        Type = "oneshot";
        Environment = [
          "PATH=${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.jq
              pkgs.gnugrep
              pkgs.gnused
            ]
          }"
        ];
        ExecStart = pkgs.writeShellScript "uv-python" ''
          set -euo pipefail
          run() { "$@"; }
          VERBOSE_ARG=""
          ${replaceUvActivationPkg config.home-manager.owner.home.activation.uvPython.data}
        '';
      };
    };

    systemd.user.services.uv-tool = {
      Unit = {
        Description = "Manage uv tools";
        After = [
          "network-online.target"
          "uv-python.service"
        ];
      };
      Service = {
        Type = "oneshot";
        Environment = [
          "PATH=${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.jq
            ]
          }"
        ];
        ExecStart = pkgs.writeShellScript "uv-tool" ''
          set -euo pipefail
          run() { "$@"; }
          VERBOSE_ARG=""
          ${replaceUvActivationPkg config.home-manager.owner.home.activation.uvTool.data}
          ${lib.getExe uvPkg} cache prune
        '';
      };
    };
  };
}
