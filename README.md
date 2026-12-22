# Sam's nix-configs

NixOS and home-manager configurations for my machines: dedicated servers, VPSes,
Raspberry Pis, a desktop, a laptop, and the odd free-tier VM. If you steal anything from here then you owe me a coffee.

<sup>Nix? Flaked.  
Fops? Sopped.  
Git? Crypted.  
Hotel? Trivago.
</sup>

## Hosts

Chronological by first appearance. See git history for more info.

### hanzo/kurisu (2021-03-07 to 2023-04-17)

Hetzner dedicated server (retired). Seedbox, ZFS storage and bots. Renamed in
place Jan 2022 (better waifu); roles moved to durga using a Hetzner storage box (this section paid for by the Germans).

### dionysus (2021-05-04 to 2024-03-31)

$2 BuyVM VPS (retired). WireGuard VPN exit node. Thank you Francisco.

### ananke (2021-05-31 - present)

Raspberry Pi 4. Pi-hole, NUT server for a UPS, formerly the UniFi
controller.

### hades (2021-09-25 to 2026-02-28)

Raspberry Pi 3 (retired).

### aqua (2022-01-27 to 2023-04-17)

GCP free-tier VM (retired).  
Not sure what the purpose of this one was.

### karen-chan/ozen (2022-02-06 - present)

AMD desktop. This machine ran Arch until Dec 2026, then became ozen (better waifu). 2026 is the year of the NixOS desktop.

### durga (2023-04-05 - present)

Oracle Cloud Free Tier (aarch64) VPS.  
Skiddies (yes, the one reading this), please don't ruin this for us.

### phanes (2024-12-06 - present)

Thinkpad x390 rescued from e-waste. Only useful as a headless server as it lacks a keyboard and battery.

### riko (2026-02-08 - present)

ASUS Flow X13 (2021) laptop. Has hybrid graphics with a 3050 Ti (thank you Jensen Huang).  
They shouldn't make laptops bigger than this.

## Repo layout

```
flake.nix             top-level flake wiring hosts into outputs
common/               fragments and modules shared by every host
graphical/            desktop machines and home-manager configs
  _common/            shared graphical fragments/modules/packages
  _home-manager/      per-host home-manager configs
    _common/          shared configs for non-NixOS* and NixOS systems
    _common-nixos/    shared configs for NixOS systems
  {host}/             per-host NixOS configs
headless/             servers
  _common/            shared headless fragments/modules/packages
  {host}/             per-host NixOS configs

*Note: will be removed soon
```

Fragments and modules are "autoloaded" from the
`_common` directories via `_autoload.nix`, so hosts only carry what is specific
to them.

## Terminology that I made up

### Fragments

Small (hopefully) composable option sets, that define no options of their own.

### Modules

Option sets that define options of their own, and have no side-effects if their enable option is not set.
They usually need corresponding fragments to set their options.

### Packages

Locally-defined derivations that don't belong in nixpkgs.

### Helpers

Functions imported by fragments and modules; not option sets themselves.

### Constants

Static data (config files, scripts) consumed by modules at build time.

### Patches

Patches applied to upstream package sources via `stdenv.mkDerivation` overrides.
Should probably be placed next to their corresponding package.

### Secrets

Wouldn't you like to know?

## Building

The top-level flake exposes all active hosts as `nixosConfigurations`:

```sh
# on the host itself:
./prebuild.sh && nixos-rebuild switch --flake .#<host>
# build another machine's config:
./prebuild.sh && nix build '.#nixosConfigurations.<host>.config.system.build.toplevel'
```

Each host directory (`graphical/ozen`, `headless/durga`, ...) is also a flake
in its own right, which is how each host gets its own set of inputs (and corresponding `flake.lock`). They're not very useful on their own, however.

`prebuild.sh` updates the root flake's reference to each host; this is a workaround for an issue with referencing a flake by `path:` - the hashes of those paths need to be up to date or the eval will fail with a cryptic error.  
It also writes `.root`, which is used for some impure shenanigans that reference the real disk path of this repo.
