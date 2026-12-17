{
  config,
  lib,
  pkgs,
  ...
}:
let
  defaultServerHost = "churro.withsam.org";
  serverHost = (import ../../_common/constants/private.nix).homeHostname;
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."ovh-api-key" = {
    format = "binary";
    sopsFile = "${secretsDir}/ovh-api-key";
  };

  services.nginxProxy = {
    enable = true;
    serverHost = serverHost;
    defaultServerACMEHost = defaultServerHost;
  };

  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "tabhooked@gmail.com";
      dnsProvider = "ovh";
      environmentFile = config.sops.secrets."ovh-api-key".path;
    };
    certs = {
      "${defaultServerHost}" = { };
      "${serverHost}".extraDomainNames = [
        "*.${serverHost}"
        "trans-rights.withsam.org"
      ];
    };
  };
}
