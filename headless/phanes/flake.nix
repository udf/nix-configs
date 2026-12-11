{
  description = "Phanes flake inputs";

  inputs = {
    # MARK: pinned version
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
  };

  outputs = inputs: {
    inherit inputs;
  };
}
