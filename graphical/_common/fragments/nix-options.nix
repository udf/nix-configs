{ ... }: {
  nix.gc.options = "--delete-older-than 15d";
}
