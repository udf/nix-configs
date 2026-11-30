{ inputs, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  systemd.services.stringifybot = {
    description = "Stringify Telegram Bot";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      User = "stringifybot";
      Type = "simple";
      Restart = "always";
      RestartSec = 5;
      WorkingDirectory = "/home/stringifybot/stringifybot";
      ExecStart = "${inputs.stringifybot.apps.${system}.default.program}";
      EnvironmentFile = "/home/stringifybot/stringifybot.env";
    };
  };

  users.extraUsers.stringifybot = {
    description = "stringifybot user";
    home = "/home/stringifybot";
    isSystemUser = true;
    group = "stringifybot";
  };
  users.groups.stringifybot = { };
}
