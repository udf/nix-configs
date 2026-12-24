{ pkgs, ... }: {
  virtualisation = {
    libvirtd = {
      enable = true;
      qemu = {
        vhostUserPackages = with pkgs; [ virtiofsd ];
        package = pkgs.qemu_kvm;
      };
    };
    spiceUSBRedirection = {
      enable = true;
    };
  };

  environment.systemPackages = with pkgs; [
    virtio-win
  ];

  environment.etc."virtio-win.iso".source = pkgs.virtio-win.src;

  programs.virt-manager.enable = true;
  users.groups.libvirtd.members = [ "sam" ];
}
