{
  description = "Sam's NixOS configurations";

  inputs = {
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nix-math = {
      url = "github:xddxdd/nix-math";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.flake-parts.follows = "flake-parts";
    };

    # host inputs
    ananke.url = "path:./headless/ananke";
    durga.url = "path:./headless/durga";
    phanes.url = "path:./headless/phanes";
    riko.url = "path:./graphical/riko";
    ozen.url = "path:./graphical/ozen";

    durga.inputs.arion.inputs.flake-parts.follows = "flake-parts";
    ozen.inputs.disko-zfs.inputs.flake-parts.follows = "flake-parts";
  };

  outputs =
    inputs:
    let
      inherit (inputs.nixpkgs-unstable) lib;
      forSystems =
        systems: function:
        lib.genAttrs systems (system: function inputs.nixpkgs-unstable.legacyPackages.${system});
      hostFlakePaths = {
        ananke = "headless/ananke";
        durga = "headless/durga";
        phanes = "headless/phanes";
        riko = "graphical/riko";
        ozen = "graphical/ozen";
      };
      mkConfig =
        {
          hostName,
          hostDir,
          flake,
        }:
        let
          # drop the other hosts' inputs; the host's own stays via flake.inputs
          allInputs = lib.filterAttrs (name: _: !(hostFlakePaths ? ${name})) inputs // flake.inputs;
          flakeNixpkgs = flake.inputs.nixpkgs;
          home-manager = flake.inputs.home-manager or null;
          extraModules = flake.extraModules or [ ];
          extraHomeManagerModules = flake.extraHomeManagerModules or [ ];
          customUtils = (import ./common/injectable/utils.nix) {
            lib = flakeNixpkgs.lib;
            repoRootPath = ./.;
            repoRealRoot = builtins.readFile ./.root;
          };
        in
        flakeNixpkgs.lib.nixosSystem {
          system = null;
          specialArgs = allInputs // {
            inputs = allInputs;
            hostFlakePath = "./${hostDir}";
            customUtils = customUtils;
            hostName = hostName;
          };
          modules = [
            (./. + "/${hostDir}/configuration.nix")
            {
              nix.nixPath = [
                "nixpkgs=${flakeNixpkgs}"
              ];
              networking.hostName = hostName;
            }
            inputs.nix-index-database.nixosModules.default
            inputs.sops-nix.nixosModules.sops
          ]
          ++ extraModules
          ++ lib.optionals (home-manager != null) [
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = allInputs // {
                inputs = allInputs;
                customUtils = customUtils;
                hmRootPath = ./graphical/_home-manager;
              };
              home-manager.sharedModules = extraHomeManagerModules;
            }
          ];
        };
    in
    rec {
      nixosConfigurations = lib.mapAttrs (
        hostName: hostDir:
        mkConfig {
          inherit hostName hostDir;
          flake = inputs.${hostName};
        }
      ) hostFlakePaths;

      checks = lib.foldlAttrs (
        acc: hostName: cfg:
        let
          sys = cfg.pkgs.stdenv.hostPlatform.system;
        in
        lib.recursiveUpdate acc {
          ${sys}.${hostName} = cfg.config.system.build.toplevel;
        }
      ) { } nixosConfigurations;

      hostChecks =
        predicate:
        lib.mapAttrs (_: cfg: cfg.config.system.build.toplevel) (
          lib.filterAttrs (hostName: _: predicate hostFlakePaths.${hostName}) nixosConfigurations
        );

      # for use with `nix-eval-jobs --workers 8 --flake '.#allHosts'` or `nix-fast-build --flake '.#allHosts'`
      allHosts = hostChecks (_: true);
      allGraphical = hostChecks (dir: lib.hasPrefix "graphical/" dir);
      allHeadless = hostChecks (dir: lib.hasPrefix "headless/" dir);

      devShells = forSystems [ "x86_64-linux" ] (
        pkgs:
        let
          unstablePkgs = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
          pythonPkg = pkgs.python3.withPackages (
            ps: with ps; [
              (ps.callPackage inputs.riko.inputs.snirid.lib.snirid { })
              boltons
              dbus-fast
              ffmpeg-python
              pyasn
              python-mpd2
              systemd-python
              telethon
              aiostream
              rich
              (pkgs.callPackage ./headless/_common/packages/nicotine-plus-gtk3.nix {
                inherit unstablePkgs;
                config = {
                  custom.pinnedVersions.programs.nicotine-plus = unstablePkgs.nicotine-plus.version;
                };
              })
            ]
          );
        in
        {
          default = pkgs.mkShell {
            shellHook = ''
              export NIX_PYTHON_PATH="${lib.getExe pythonPkg}"
            '';

            packages = [ pythonPkg ];
          };
        }
      );
    };
}
