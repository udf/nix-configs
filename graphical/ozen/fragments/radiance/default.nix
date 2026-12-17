{ config, ... }:
let
  stateDir = "/var/lib/radiance";
  containerName = "radiance-qwen4";
  userName = "radiance";
  groupName = "radiance";
  configPath = ./radiance.yaml;
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."radiance-env" = {
    format = "binary";
    sopsFile = "${secretsDir}/radiance-env";
  };

  users = {
    users = {
      ${userName} = {
        isSystemUser = true;
        group = groupName;
        home = stateDir;
        uid = 10072;
      };
    };
    groups = {
      ${groupName} = {
        gid = 10072;
      };
    };
  };

  systemd.services."${config.virtualisation.oci-containers.backend}-${containerName}" = {
    after = [
      "systemd-tmpfiles-setup.service"
      "local-fs.target"
    ];
    wants = [ "systemd-tmpfiles-setup.service" ];
    restartTriggers = [ config.sops.secrets."radiance-env".path ];
    unitConfig = {
      RequiresMountsFor = [
        "/downloads/models"
        stateDir
      ];
    };
  };

  systemd.tmpfiles.rules = [
    "d ${stateDir} 0750 radiance radiance -"
    "d ${stateDir}/state 0750 radiance radiance -"
    "d ${stateDir}/state/checkpoints 0750 radiance radiance -"
  ];

  virtualisation.oci-containers.containers.${containerName} =
    let
      uid = config.users.users.${userName}.uid;
      gid = config.users.groups.${groupName}.gid;
    in
    {
      image = config.custom.pinnedVersions.containers.radiance;
      autoStart = true;

      user = "${toString uid}:${toString gid}";

      environmentFiles = [
        config.sops.secrets."radiance-env".path
      ];

      cmd = [
        "--config"
        "/etc/radiance/radiance.yaml"
      ];

      ports = [
        "9932:9932/tcp"
      ];

      volumes = [
        "/downloads/models:/models:ro"
        "${configPath}:/etc/radiance/radiance.yaml:ro"
        "${stateDir}/state:/state:rw"
      ];

      extraOptions = [
        "--init"
        "--ulimit=memlock=-1"
        "--device=/dev/kfd"
        "--device=/dev/dri"
        "--security-opt=seccomp=unconfined"
        "--security-opt=label=disable"
        "--group-add=${toString config.users.groups.video.gid}"
        "--group-add=${toString config.users.groups.render.gid}"
      ];
    };
}
