{
  config,
  pkgs,
  lib,
  ...
}:
let
  uid = toString config.users.users.sam.uid;
in
{
  systemd.packages = [
    (pkgs.writeTextDir "etc/systemd/system/user@${uid}.service.d/increase-evilness.conf" ''
      [Service]
      LimitNICE=-20
    '')
  ];
}

