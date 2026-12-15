{
  config,
  pkgs,
  ...
}:
let
  yamlFormat = pkgs.formats.yaml { };
  extraReposFile = yamlFormat.generate "extra-repos.yml" [
    {
      name = config.custom.pinnedVersions.containers.radiance;
      watch_mode = "semver";
      platform = {
        os = "linux";
        arch = "amd64";
      };
    }
  ];
in
{
  services.diun-container = {
    enable = true;
    socketPath = "/var/run/docker.sock";
  };

  virtualisation.oci-containers.containers.diun = {
    environment = {
      DIUN_PROVIDERS_FILE_FILENAME = "/extra-repos.yml";
    };
    volumes = [
      "${extraReposFile}:/extra-repos.yml:ro"
    ];
  };
}
