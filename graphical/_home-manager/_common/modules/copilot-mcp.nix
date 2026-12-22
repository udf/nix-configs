{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.custom.copilotMcp;

  # Secret files are runtime paths; resolve them at spawn, not in the store.
  mkWrapper =
    name: srv:
    let
      secretExport = optionalString (srv.secretFile != null) ''
        export ${srv.exportVar}="$(cat ${toString srv.secretFile})"
      '';
    in
    pkgs.writeShellScriptBin name ''
      ${secretExport}
      exec ${getExe srv.package} ${concatStringsSep " " srv.args} "$@"
    '';

  secretServers = filterAttrs (_: srv: srv.secretFile != null) cfg.servers;
  wrappers = mapAttrs mkWrapper secretServers;
in
{
  options.custom.copilotMcp = {
    enable = mkEnableOption "global MCP config for the copilot agent harness";

    servers = mkOption {
      type = types.attrsOf (
        types.submodule (
          { ... }:
          {
            options = {
              package = mkOption {
                type = types.package;
                description = "The MCP server package to run.";
              };
              args = mkOption {
                type = types.listOf types.str;
                default = [ ];
                description = "Arguments passed to the server.";
              };
              env = mkOption {
                type = types.attrsOf types.str;
                default = { };
                description = "Static environment variables for the server.";
              };
              secretFile = mkOption {
                type = types.nullOr types.path;
                default = null;
                description = "Runtime file whose contents are exported as exportVar.";
              };
              exportVar = mkOption {
                type = types.str;
                default = "";
                description = "Env var name that secretFile contents are exported as.";
              };
            };
          }
        )
      );
      default = { };
      description = "MCP servers to register in the global config.";
    };
  };

  config = mkIf cfg.enable {
    home.file.".copilot/mcp-config.json".source = pkgs.writeText "copilot-mcp-config.json" (
      builtins.toJSON {
        mcpServers = mapAttrs (name: srv: {
          type = "stdio";
          command = getExe (if secretServers ? ${name} then builtins.getAttr name wrappers else srv.package);
          args = srv.args;
          env = srv.env;
        }) cfg.servers;
      }
    );

    home.packages = attrValues wrappers;
  };
}
