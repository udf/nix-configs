{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    kdePackages.partitionmanager
    kdiskmark
  ];
}
