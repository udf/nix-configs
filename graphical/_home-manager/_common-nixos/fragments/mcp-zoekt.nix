{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  mcp-zoekt = pkgs.callPackage ../packages/mcp-zoekt { };

  # Server reads ZOEKT_AUTH_HEADER, not URL userinfo.
  zoektWrapper = pkgs.writeShellScriptBin "mcp-zoekt" ''
    export ZOEKT_AUTH_HEADER="Authorization: Basic $(printf 'sam:%s' "$(cat ${
      osConfig.sops.secrets."mcp-zoekt-password".path
    })" | base64 -w0)"
    exec ${lib.getExe mcp-zoekt} --url https://zoekt.durga.withsam.org "$@"
  '';
in
{
  home.packages = [
    zoektWrapper
  ];

  custom.copilotMcp = {
    enable = true;
    servers.zoekt.package = zoektWrapper;
  };
}
