{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
}:

buildNpmPackage rec {
  pname = "mcp-zoekt";
  # MARK: pinned version
  version = "2.4.1";

  src = fetchFromGitHub {
    owner = "jahales";
    repo = "mcp-zoekt";
    rev = "mcp-zoekt-v${version}";
    hash = "sha256-UaF22LEaIgj6/4tcJDVBKNHP6s92W8cDp3GVfGo/xWs=";
  };

  sourceRoot = "${src.name}/zoekt-mcp";

  npmDepsHash = "sha256-WQ+TiqG3ko8azoaxTL8bFLU6oIiBaDtZEu+xV5XbSI4=";

  # See auth-header.patch for details on the Authorization header support.
  patches = [ ./auth-header.patch ];
  # Upstream sources use CRLF line endings; --binary prevents GNU patch
  # from stripping trailing CRs from the patch (which breaks matching).
  patchFlags = [
    "-p1"
    "--binary"
  ];

  meta = {
    description = "MCP server for Zoekt code search";
    homepage = "https://github.com/jahales/mcp-zoekt";
    license = lib.licenses.mit;
    mainProgram = "mcp-zoekt";
  };
}
