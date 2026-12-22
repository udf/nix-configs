{
  pkgs,
  osConfig,
  ...
}:
let
  gemini-mcp = pkgs.callPackage ../packages/rlabs-gemini-mcp { };
in
{
  custom.copilotMcp = {
    enable = true;
    servers.gemini = {
      package = gemini-mcp;
      secretFile = osConfig.sops.secrets."mcp-gemini-api-key".path;
      exportVar = "GEMINI_API_KEY";
      env = {
        GEMINI_TOOL_PRESET = "minimal";
        GEMINI_MODEL = "gemini-3.1-flash-lite";
        GEMINI_PRO_MODEL = "gemini-3.5-flash-lite";
        GEMINI_FLASH_MODEL = "gemini-3.5-flash-lite";
        GEMINI_LITE_MODEL = "gemini-3.1-flash-lite";
      };
    };
  };
}
