{ ... }: {
  nix.settings = {
    cores = 22;
  };

  systemd.services.nix-daemon.serviceConfig = {
    # Keep cores 0/12 and 1/13 free for everything else
    AllowedCPUs = "2-11,14-23";
  };
}
