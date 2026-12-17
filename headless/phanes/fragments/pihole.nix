{
  config,
  ...
}:
let
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."pihole-nebula-sync-env" = {
    format = "binary";
    sopsFile = "${secretsDir}/pihole-nebula-sync-env";
    restartUnits = [ "podman-nebula-sync.service" ];
  };

  services.pihole-container = {
    enable = true;
    serverIP = "192.168.0.5";
    httpsPort = 16443;
    openFirewall = true;
  };

  virtualisation.oci-containers.containers.nebula-sync = {
    image = config.custom.pinnedVersions.containers.nebula-sync;
    environmentFiles = [ config.sops.secrets."pihole-nebula-sync-env".path ];
    environment = {
      FULL_SYNC = "true";
      RUN_GRAVITY = "true";
      CRON = "14 * * * *";
      CLIENT_SKIP_TLS_VERIFICATION = "true";
    };
    extraOptions = [ "--no-healthcheck" ];
  };

  users.users.sam.extraGroups = [ "podman" ];
}
