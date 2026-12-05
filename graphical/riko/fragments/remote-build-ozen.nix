{
  config,
  pkgs,
  lib,
  ...
}:
{
  home-manager.users.root = {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings."*" = { };
      extraConfig = ''
        Host ozen
          HostName 192.168.0.2
          Port 22
          User rbuild
          IdentitiesOnly yes
          IdentityFile /root/.ssh/id_rbuild_ozen
          ConnectTimeout 1
          ConnectionAttempts 1
      '';
    };
    home.stateVersion = "25.11";
  };

  nix = {
    settings = {
      trusted-substituters = [
        "ssh-ng://rbuild@ozen"
      ];
      trusted-public-keys = [
        "builder-cache-1:oPawzl74IehVDWgapcZRNn+Pg4k+wyai/u8bUBsCQ9c=%"
      ];
    };
    buildMachines = [
      {
        hostName = "ozen";
        sshUser = "rbuild";
        sshKey = "/root/.ssh/id_rbuild_ozen";
        protocol = "ssh-ng";
        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
        maxJobs = 12;
        speedFactor = 1;
        supportedFeatures = [
          "nixos-test"
          "benchmark"
          "big-parallel"
          "kvm"
        ];
        mandatoryFeatures = [ ];
      }
    ];
    distributedBuilds = true;
    extraOptions = ''
      builders-use-substitutes = true
    '';
  };
}
