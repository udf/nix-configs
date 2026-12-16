{ ... }: {
  services.zoekt-local = {
    enable = true;
    repositories = {
      "https://github.com/NixOS/nixpkgs" = {
        repoName = "nixpkgs";
        branches = [ "master" ];
      };
      "https://github.com/NixOS/nix.dev" = {
        repoName = "nix-dev";
        branches = [ "master" ];
      };
      "https://github.com/nix-community/home-manager" = {
        repoName = "home-manager";
        branches = [ "master" ];
      };

      "https://github.com/lix-project/lix" = {
        repoName = "lix";
        branches = [ "main" ];
      };
      "https://github.com/hercules-ci/arion" = {
        repoName = "arion";
        branches = [ "main" ];
      };
      "https://github.com/nvmd/nixos-raspberrypi" = {
        repoName = "nixos-raspberrypi";
        branches = [ "main" ];
      };

      "https://github.com/catppuccin/nix" = {
        repoName = "catppuccin-nix";
        branches = [ "main" ];
      };
      "https://github.com/rafaelrc7/wayland-pipewire-idle-inhibit" = {
        repoName = "wayland-pipewire-idle-inhibit";
        branches = [ "master" ];
      };
      "https://github.com/nutsalhan87/nix-colorizer" = {
        repoName = "nix-colorizer";
        branches = [ "main" ];
      };

      "https://github.com/udf/snirid" = {
        repoName = "snirid";
        branches = [ "master" ];
      };
      "https://github.com/udf/niri" = {
        repoName = "niri-personal";
        branches = [ "personal" ];
      };
    };
  };
}
