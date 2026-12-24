{
  description = "Ozen flake inputs";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    snirid = {
      url = "github:udf/snirid";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri-personal = {
      url = "github:udf/niri/personal";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Third party sources
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko-zfs = {
      url = "github:numtide/disko-zfs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.disko.follows = "disko";
    };
    guesthouse = {
      url = "github:ruxnlabs/guesthouse";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Untrusted sources
    wayland-pipewire-idle-inhibit = {
      # MARK: pinned version
      url = "github:rafaelrc7/wayland-pipewire-idle-inhibit/948aa87003f6c94080650804a6974182e5948ca1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # MARK: pinned version
    nix-colorizer.url = "github:nutsalhan87/nix-colorizer/c9ce6c710f4ed749f773104a8092a3e542dd1d7c";
  };

  outputs = inputs: {
    inherit inputs;
    extraModules = [ inputs.catppuccin.nixosModules.catppuccin ];
    extraHomeManagerModules = [
      inputs.catppuccin.homeModules.catppuccin
      inputs.snirid.homeModules.snirid
    ];
  };
}
