{
  config,
  pkgs,
  ...
}:
let
  PORT = 4567;
  UID = toString config.users.users.suwayomi.uid;
  GID = toString config.users.groups.suwayomi.gid;
  mkMappedBind =
    {
      fromUser,
      toUser,
      fromGroup,
      toGroup,
      toPath,
    }:
    {
      device = toPath;
      fsType = "fuse.bindfs";
      options = [
        "map=${fromUser}/${toUser}:@${fromGroup}/@${toGroup}"
        "force-user=${toUser}"
        "force-group=${toGroup}"
      ];
      noCheck = true;
    };
  mkSuwayomiSyncthingBind =
    toPath:
    (mkMappedBind {
      fromUser = "suwayomi";
      toUser = "syncthing";
      fromGroup = "suwayomi";
      toGroup = "suwayomi";
      toPath = toPath;
    });
in
{
  virtualisation.oci-containers.containers.suwayomi = {
    image = config.custom.pinnedVersions.containers.suwayomi-tachidesk;
    ports = [
      "127.0.0.1:${toString PORT}:${toString PORT}"
    ];
    volumes = [
      "suwayomi:/home/suwayomi/.local/share/Tachidesk"
    ];
    environment = {
      TZ = "Africa/Johannesburg";
      EXTENSION_REPOS = ''[ "https://github.com/keiyoushi/extensions/tree/repo" ]'';
      BIND_PORT = toString PORT;
    };
    extraOptions = [
      "--memory=2048m"
      "--user=${UID}:${GID}"
    ];
  };

  system.fsPackages = [ pkgs.bindfs ];
  fileSystems."/sync/downloads/suwayomi/local" =
    mkSuwayomiSyncthingBind "/var/lib/docker/volumes/suwayomi/_data/local";
  fileSystems."/sync/downloads/suwayomi/downloads" =
    mkSuwayomiSyncthingBind "/var/lib/docker/volumes/suwayomi/_data/downloads";
  fileSystems."/sync/downloads/suwayomi/backups" =
    mkSuwayomiSyncthingBind "/var/lib/docker/volumes/suwayomi/_data/backups";

  users.extraUsers.suwayomi = {
    home = "/home/suwayomi";
    isSystemUser = true;
    group = "suwayomi";
  };
  users.groups.suwayomi = { };

  services.nginxProxy.paths = {
    "suwayomi" = {
      port = PORT;
      authMessage = "*notices ur bulge* OwO, what's this?";
      authSopsFile = "${config.custom.sops.secretDir}/nginx-auth/suwayomi";
      extraConfig = ''
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade;
      '';
    };
  };
}
