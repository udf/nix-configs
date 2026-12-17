{ config, ... }:
let
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."nginx-syncthing-pw" = {
    format = "binary";
    sopsFile = "${secretsDir}/nginx-syncthing-pw";
    owner = "nginx";
  };

  systemd.services.nginx.restartTriggers = [ config.sops.secrets."nginx-syncthing-pw".path ];

  services.syncthing = {
    enable = true;
    user = "syncthing";
    dataDir = "/home/syncthing";
    configDir = "/home/syncthing/.config/syncthing";
    openDefaultPorts = true;
  };

  services.nginxProxy.paths = {
    "syncthing" = {
      port = 8384;
      authMessage = "What are you doing in my swamp?!";
      authSopsFile = "${config.custom.sops.secretDir}/nginx-auth/syncthing";
      extraConfig = ''
        include ${config.sops.secrets."nginx-syncthing-pw".path};
      '';
    };
  };

  users.users.sam.extraGroups = [ "syncthing" ];
  users.users.syncthing.extraGroups = [
    "cl_qbit"
    "cl_music"
    "cl_backups"
    "factorio"
  ];

  boot.kernel.sysctl = {
    "fs.inotify.max_user_watches" = 204800;
  };
}
