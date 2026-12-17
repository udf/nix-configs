{ config, ... }:
let
  secretsDir = config.custom.sops.secretDir;
in
{
  sops.secrets."nix-cache-priv-key" = {
    format = "binary";
    sopsFile = "${secretsDir}/nix-cache-priv-key";
  };

  users.users.rbuild = {
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      ''command="nix-daemon --stdio",restrict ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHOMiWVimtPOosemKPkHP6X8K6DJuwCH9x0Az1SE+YVN root-rbuild@riko''
    ];
  };

  nix = {
    settings = {
      trusted-users = [ "rbuild" ];
      secret-key-files = [ config.sops.secrets."nix-cache-priv-key".path ];
    };
  };
}
