{
  config,
  pkgs,
  ...
}:
let
  stateDir = "/var/lib/radiance";
  containerName = "radiance-qwen4";
  userName = "radiance";
  groupName = "radiance";
  configPath = ./radiance.yaml;
  secretsDir = config.custom.sops.secretDir;
  radiancePkg = pkgs.callPackage ./package.nix {
    caCertificates = pkgs.cacert;
  };
  radianceImage = radiancePkg.passthru.image;
  configCheck = pkgs.runCommand "radiance-config" { } ''
    export RADIANCE_HOME="${radiancePkg}/share/radiance"
    export RADIANCE_API_KEY=check-only
    "${radiancePkg}/bin/radiance" --config ${configPath} --check
    mkdir $out
    cp ${configPath} $out/radiance.yaml
  '';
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
        "/models"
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
      image = "radiance-gfx1201:v2.13.0";
      imageFile = radianceImage;
      autoStart = true;

      user = "${toString uid}:${toString gid}";

      environmentFiles = [
        config.sops.secrets."radiance-env".path
      ];

      environment = {
        GLIMMER_RAD_TREE = "1";
        GLIMMER_RAD_CHAIN = "1";
      };

      cmd = [
        "--config"
        "/etc/radiance/radiance.yaml"
      ];

      ports = [
        "9932:9932/tcp"
      ];

      volumes = [
        "/models:/models:ro"
        "${configCheck}/radiance.yaml:/etc/radiance/radiance.yaml:ro"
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
