{ config, ... }:
let
  port = 64738;
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."murmur-password" = {
    format = "binary";
    sopsFile = "${secretsDir}/murmur-password";
    restartUnits = [ "murmur.service" ];
  };

  systemd.services.murmur.after = [ "acme-renew-durga.withsam.org.timer" ];

  services.murmur = {
    enable = true;
    welcometext = "Congratulation! You have earned one (1) autism!";
    bandwidth = 144000;
    environmentFile = config.sops.secrets."murmur-password".path;
    password = "$MURMUR_PASSWORD";
    tls = {
      certPath = "/var/lib/acme/durga.withsam.org/fullchain.pem";
      keyPath = "/var/lib/acme/durga.withsam.org/key.pem";
    };
  };

  users.groups.acme.members = [ "murmur" ];

  networking.firewall = {
    allowedUDPPorts = [ port ];
    allowedTCPPorts = [ port ];
  };
}
