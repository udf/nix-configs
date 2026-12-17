{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.custom.sops.secretDir = mkOption {
    type = types.path;
    description = "Directory holding this host's sops-encrypted secret files.";
  };

  config = {
    # Decrypt secrets with the host's SSH ed25519 key (converted to age).
    # Individual secrets are declared in the fragments that consume them,
    # as binary sops files under custom.sops.secretDir. Reference them via
    # config.sops.secrets.<name>.path (/run/secrets/...).
    sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  };
}
