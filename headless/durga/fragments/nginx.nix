{
  config,
  lib,
  pkgs,
  ...
}:
let
  defaultServerHost = "donut.withsam.org";
  serverHost = "durga.withsam.org";
  util = (import ../../_common/helpers/nginx-util.nix) { inherit lib pkgs; };
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."ovh-api-key" = {
    format = "binary";
    sopsFile = "${secretsDir}/ovh-api-key";
  };

  sops.secrets."nginx-auth-music" = {
    format = "binary";
    sopsFile = "${secretsDir}/nginx-auth/music";
    owner = "nginx";
    restartUnits = [ "nginx.service" ];
  };

  sops.secrets."nginx-auth-files" = {
    format = "binary";
    sopsFile = "${secretsDir}/nginx-auth/files";
    owner = "nginx";
    restartUnits = [ "nginx.service" ];
  };

  custom.ipset-block.exceptPorts = [ 443 ];

  services.nginx.additionalModules = [ pkgs.nginxModules.dav ];

  services.nginxProxy = {
    enable = true;
    serverHost = serverHost;
    defaultServerACMEHost = defaultServerHost;
  };

  security.acme = {
    acceptTerms = true;
    certs = {
      "${defaultServerHost}" = {
        email = "tabhooked@gmail.com";
        dnsProvider = "ovh";
        environmentFile = config.sops.secrets."ovh-api-key".path;
      };
      "${serverHost}" = {
        email = "tabhooked@gmail.com";
        extraDomainNames = [
          "*.${serverHost}"
          "piracy.withsam.org"
          "music.withsam.org"
        ];
        dnsProvider = "ovh";
        environmentFile = config.sops.secrets."ovh-api-key".path;
      };
    };
  };

  services.nginx.virtualHosts = {
    "piracy.withsam.org" = util.addErrorPageOpts {
      useACMEHost = serverHost;
      forceSSL = true;
      root = "/var/www/files";
      extraConfig = "dav_ext_methods PROPFIND OPTIONS;";
      locations = {
        "/".extraConfig = ''
          ${util.denyWriteMethods}
          # prevent viewing directories without auth
          if ($request_method = PROPFIND) {
            rewrite ^(.*[^/])$ $1/ last; 
          }
        '';
        "~ .*/$".extraConfig = ''
          ${util.denyWriteMethods}
          autoindex on;
          auth_basic "Keep trying";
          auth_basic_user_file ${config.sops.secrets."nginx-auth-files".path};
        '';
      };
    };

    "music.withsam.org" = util.addErrorPageOpts {
      useACMEHost = serverHost;
      forceSSL = true;
      root = "/var/www/files/music";
      extraConfig = "dav_ext_methods PROPFIND OPTIONS;";
      locations = {
        "/".extraConfig = ''
          ${util.denyWriteMethods}
          autoindex on;
          auth_basic "An otter in my water?";
          auth_basic_user_file ${config.sops.secrets."nginx-auth-music".path};
        '';
      };
    };
  };
}
