{ inputs, ... }: {
  imports = [
    inputs.guesthouse.nixosModules.default
  ];

  programs.guesthouse.enable = true;

  boot.kernelParams = [ "udmabuf.size_limit_mb=16384" ];
  boot.extraModprobeConfig = ''
    options udmabuf size_limit_mb=16384
  '';

  users.groups.kvm.members = [ "sam" ];
}
