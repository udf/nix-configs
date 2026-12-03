{ pkgs, lib, ... }:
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
  pythonPkg = (
    pkgs.python3.withPackages (
      ps: with ps; [
        numpy
        matplotlib
        ffmpeg-python
      ]
    )
  );
in
{
  home-manager.owner = {
    home.packages = [
      pkgs.pypy3
      pythonPkg
    ];

    home.sessionVariables = {
      NIX_PYTHON_PATH = "${lib.getExe pythonPkg}";
    };

    programs.uv = {
      enable = true;
      package = uvPkg;
      python = {
        versions = [ "3.15" ];
        prune = true;
      };
      # Note: upgrade with uv tool upgrade --reinstall --all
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
  };

  # TODO: move home.activation.{uvPython,uvTool} into their own user unit
  systemd.services."home-manager-sam" = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
  };
}
