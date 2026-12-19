{
  lib,
  buildNpmPackage,
  fetchurl,
}:

buildNpmPackage rec {
  pname = "rlabs-gemini-mcp";
  version = "0.8.1";

  src = fetchurl {
    url = "https://registry.npmjs.org/@rlabs-inc/gemini-mcp/-/gemini-mcp-${version}.tgz";
    hash = "sha256-XQXR1kolgiUxCQ9HQO2RA3roEMewFMFY9hKngVOJjPA=";
  };

  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  # package.json has a prepare script ("bun run build") that npm runs during
  # `npm rebuild` (invoked by npmConfigHook after `npm ci`). bun is not
  # available in the build sandbox, so neuter the script. The tarball
  # already ships pre-compiled JS in dist/, so nothing is lost.
  # Done via patches on package.json before any hook runs: patchPhase has
  # neither npm nor node on PATH (npmConfigHook only wires those up later).
  patches = [ ./remove-prepare.patch ];

  npmDepsHash = "sha256-zBo1i/pQpyfmpnzm7QzLfYvyv4YLXPTR74jOmg/f7fs=";

  # The npm tarball already ships pre-compiled JS in dist/
  dontNpmBuild = true;

  meta = {
    description = "MCP Server for Google Gemini 3 models, search, media, and code execution";
    homepage = "https://github.com/rlabs-inc/gemini-mcp";
    license = lib.licenses.mit;
    mainProgram = "gemini-mcp";
  };
}
