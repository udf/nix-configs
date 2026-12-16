{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.zoekt-local;
in
{
  options.services.zoekt-local = {
    enable = lib.mkEnableOption "Zoekt code search webserver and daily repo indexer";

    package = lib.mkPackageOption pkgs "zoekt" { };

    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1:6070";
      description = ''
        Address and port for zoekt-webserver to listen on.

        WARNING: zoekt-webserver serves all indexed source code over plain,
        unauthenticated HTTP. Only bind to loopback (or otherwise put a
        reverse proxy with authentication in front); do not expose this to
        untrusted networks.
      '';
    };

    repositories = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            branches = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ "HEAD" ];
              description = "List of branches to index (passed to zoekt-git-index's -branches).";
            };
            repoName = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              example = "nixpkgs";
              description = ''
                Optional name for the bare clone directory under the cache
                directory. Defaults to a sanitized form of the URL.
                Must be unique across repositories.
              '';
            };
          };
        }
      );
      default = { };
      example = lib.literalExpression ''
        {
          "https://github.com/NixOS/nixpkgs" = {
            branches = [ "nixos-unstable" ];
          };
        }
      '';
      description = ''
        Declarative map of repositories to clone and index, keyed by git URL.
        Keying by URL makes duplicate indexing of the same repository
        structurally impossible (zoekt derives shard names from the origin
        URL, so duplicate URLs would collide on one shard prefix).
      '';
    };

    schedule = lib.mkOption {
      type = lib.types.str;
      default = "daily";
      description = "Systemd OnCalendar schedule for updating and re-indexing repositories.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.zoekt = {
      isSystemUser = true;
      group = "zoekt";
    };
    users.groups.zoekt = { };

    systemd.services.zoekt-webserver = {
      description = "Zoekt Code Search Webserver";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        User = "zoekt";
        Group = "zoekt";
        CacheDirectory = "zoekt";
        CacheDirectoryMode = "0750";
        Restart = "always";
        RestartSec = "5s";
        ExecStart = "${cfg.package}/bin/zoekt-webserver -rpc -index %C/zoekt/index -listen ${cfg.listenAddress}";

        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };

    systemd.services.zoekt-indexer = {
      description = "Zoekt Daily Repository Sync, Indexer, and Cleanup";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      onSuccess = [ "zoekt-webserver-try-restart.service" ];
      restartIfChanged = false;

      path = [
        pkgs.git
        pkgs.universal-ctags
        cfg.package
      ];

      serviceConfig = {
        Type = "oneshot";
        User = "zoekt";
        Group = "zoekt";
        CacheDirectory = "zoekt";
        CacheDirectoryMode = "0750";
        Nice = 10;

        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;

        # indexer.py handles per-repo error tolerance, stale pruning, and
        # incremental indexing; it always exits 0 so OnSuccess fires.
        ExecStart = "${pkgs.python3}/bin/python3 ${./indexer.py}";
      };
    };

    systemd.timers.zoekt-indexer = lib.mkIf (cfg.repositories != { }) {
      description = "Daily timer for Zoekt repository indexing";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.schedule;
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
    };

    systemd.services.zoekt-webserver-try-restart = {
      description = "Restart Zoekt webserver to pick up freshly indexed shards";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.systemd}/bin/systemctl try-restart zoekt-webserver.service";
      };
    };

    systemd.services.zoekt-config-sync = {
      description = "Sync Zoekt repositories.json config to cache directory";
      after = [ "systemd-tmpfiles-setup.service" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = "zoekt";
        Group = "zoekt";
        CacheDirectory = "zoekt";
        CacheDirectoryMode = "0750";

        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };

      script =
        let
          repoConfigJson = pkgs.writeText "zoekt-repositories.json" (builtins.toJSON cfg.repositories);
        in
        ''
          set -euo pipefail
          STATE_FILE="$CACHE_DIRECTORY/repositories.json"

          if [ -L "$STATE_FILE" ] || ! ${pkgs.diffutils}/bin/cmp -s "${repoConfigJson}" "$STATE_FILE"; then
            ${pkgs.coreutils}/bin/install -m 0644 "${repoConfigJson}" "$STATE_FILE"
          fi
        '';
    };

    systemd.paths.zoekt-indexer = {
      description = "Watch Zoekt repository config for changes";
      after = [ "zoekt-config-sync.service" ];
      wantedBy = [ "multi-user.target" ];
      pathConfig = {
        PathModified = "%C/zoekt/repositories.json";
        Unit = "zoekt-indexer.service";
      };
    };
  };
}
