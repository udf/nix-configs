{
  lib,
  config,
  ...
}:
let
  frigateVersion = lib.last (lib.splitString ":" config.custom.pinnedVersions.containers.frigate);
in
{
  services.zoekt-local = {
    enable = true;
    listenAddress = "127.0.0.1:6070";
    repositories = {
      # core
      "https://github.com/NixOS/nixpkgs" = {
        repoName = "nixpkgs";
        branches = [
          "master"
          "nixpkgs-unstable"
          "nixos-unstable"
          # MARK: pinned version
          "nixos-26.11-small"
          "nixos-26.11"
        ];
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
      # sops
      "https://github.com/Mic92/sops-nix.git" = {
        repoName = "sops-nix";
        branches = [ "master" ];
      };
      "https://github.com/getsops/sops.git" = {
        repoName = "sops";
        branches = [ "main" ];
      };
      "https://github.com/getsops/docs.git" = {
        repoName = "docs";
        branches = [ "main" ];
      };
      # utils
      "https://github.com/xddxdd/nix-math" = {
        repoName = "nix-math";
        branches = [ "master" ];
      };
      # zfs
      "https://github.com/openzfs/zfs" = {
        repoName = "zfs";
        branches = [
          # MARK: pinned version
          "zfs-2.4-release"
        ];
      };

      # host specific
      # durga
      "https://github.com/hercules-ci/arion" = {
        repoName = "arion";
        branches = [ "main" ];
      };
      # ananke
      "https://github.com/nvmd/nixos-raspberrypi" = {
        repoName = "nixos-raspberrypi";
        branches = [ "main" ];
      };
      # ozen
      "https://github.com/nix-community/disko" = {
        repoName = "disko";
        branches = [ "master" ];
      };
      "https://github.com/numtide/disko-zfs" = {
        repoName = "disko-zfs";
        branches = [ "main" ];
      };
      "https://github.com/ruxnlabs/guesthouse" = {
        repoName = "guesthouse";
        branches = [ "main" ];
      };

      # graphical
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

      # repos referenced via fetchFromGitHub
      "https://github.com/udf/the-watcher" = {
        repoName = "the-watcher";
        branches = [ "master" ];
      };
      "https://github.com/udf/bepis_bot" = {
        repoName = "bepis-bot";
        branches = [ "master" ];
      };
      "https://github.com/udf/mpd-ratings-sync" = {
        repoName = "mpd-ratings-sync";
        branches = [ "master" ];
      };

      "https://github.com/marcelohdez/dim" = {
        repoName = "dim";
        branches = [ "master" ];
      };
      "https://github.com/marlonrichert/zasync" = {
        repoName = "zasync";
        branches = [ "main" ];
      };
      "https://github.com/N-R-K/thumbfast" = {
        repoName = "thumbfast";
        branches = [
          "master"
          "nrk/preview-api"
        ];
      };
      "https://github.com/nicotine-plus/nicotine-plus" = {
        repoName = "nicotine-plus";
        branches = [ "master" ];
      };
      "https://github.com/jahales/mcp-zoekt" = {
        repoName = "mcp-zoekt";
        branches = [ "main" ];
      };
      "https://github.com/sourcegraph/zoekt" = {
        repoName = "zoekt";
        branches = [ "main" ];
      };

      # docker containers
      "https://github.com/blakeblackshear/frigate" = {
        repoName = "frigate";
        branches = [
          "dev"
          "v${frigateVersion}"
        ];
      };
      "https://git.stilldeadco.de/radiance/radiance-ro.git" = {
        repoName = "radiance";
        branches = [ "main" ];
      };

      # misc
      "https://github.com/ipetkov/crane" = {
        repoName = "crane";
        branches = [ "master" ];
      };
      "https://github.com/mpv-player/mpv.git" = {
        repoName = "mpv";
        branches = [ "master" ];
      };
    };
  };

  services.nginxProxy.paths = {
    "zoekt" = {
      port = 6070;
      authMessage = "The slopmachine provides, and you must answer in kind";
      authSopsFile = "${config.custom.sops.secretDir}/nginx-auth/zoekt";
    };
  };
}
