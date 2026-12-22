{ pkgs, ... }: {
  virtualisation = {
    libvirtd = {
      enable = true;
      qemu.vhostUserPackages = with pkgs; [ virtiofsd ];
    };
    spiceUSBRedirection = {
      enable = true;
    };
  };

  environment.systemPackages = with pkgs; [
    virtio-win
  ];

  programs.virt-manager.enable = true;
  users.groups.libvirtd.members = [ "sam" ];
}
