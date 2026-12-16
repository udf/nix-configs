{ ... }: {
  services.zoekt-local = {
    enable = true;
    repositories = {
      nixpkgs = {
        url = "https://github.com/NixOS/nixpkgs";
        branches = [ "master" ];
      };
      nix-dev = {
        url = "https://github.com/NixOS/nix.dev";
        branches = [ "master" ];
      };
      home-manager = {
        url = "https://github.com/nix-community/home-manager";
        branches = [ "master" ];
      };

      lix = {
        url = "https://github.com/lix-project/lix";
        branches = [ "main" ];
      };
      arion = {
        url = "https://github.com/hercules-ci/arion";
        branches = [ "main" ];
      };
      nixos-raspberrypi = {
        url = "https://github.com/nvmd/nixos-raspberrypi";
        branches = [ "main" ];
      };

      catppuccin-nix = {
        url = "https://github.com/catppuccin/nix";
        branches = [ "main" ];
      };
      wayland-pipewire-idle-inhibit = {
        url = "https://github.com/rafaelrc7/wayland-pipewire-idle-inhibit";
        branches = [ "master" ];
      };
      nix-colorizer = {
        url = "https://github.com/nutsalhan87/nix-colorizer";
        branches = [ "main" ];
      };

      snirid = {
        url = "https://github.com/udf/snirid";
        branches = [ "master" ];
      };
      niri-personal = {
        url = "https://github.com/udf/niri";
        branches = [ "personal" ];
      };
    };
  };
}
