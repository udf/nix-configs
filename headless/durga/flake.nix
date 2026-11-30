{
  description = "Durga flake inputs";

  inputs = {
    # MARK: pinned version
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05-small";
    arion = {
      url = "github:hercules-ci/arion";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stringifybot.url = "github:udf/stringifybot";
  };

  outputs = inputs: {
    inherit inputs;
  };
}
