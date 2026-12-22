{ config, ... }:
let
  # graphical/secrets is shared across graphical hosts (ozen + riko).
  sharedSecretsDir = ../../secrets;
in
{
  sops.secrets = {
    "mcp-zoekt-password" = {
      format = "binary";
      sopsFile = "${sharedSecretsDir}/mcp-zoekt-password";
      owner = "sam";
    };
    "mcp-gemini-api-key" = {
      format = "binary";
      sopsFile = "${sharedSecretsDir}/mcp-gemini-api-key";
      owner = "sam";
    };
  };
}
