{
  lib,
  repoRootPath,
  repoRealRoot,
  ...
}:
with lib;
rec {
  listFilesWithExt =
    {
      dir,
      ext,
      relative ? false,
    }:
    map (f: if relative then "${f}" else dir + "/${f}") (
      attrNames (filterAttrs (k: v: (v == "regular" && hasSuffix ext k)) (readDir dir))
    );

  listImportable =
    dir:
    map (f: dir + "/${f}") (
      attrNames (
        filterAttrs (
          k: v:
          (v == "regular" && hasSuffix ".nix" k)
          || (v == "directory" && pathExists (dir + "/${k}/default.nix"))
        ) (readDir dir)
      )
    );

  listImportables = dirs: builtins.concatMap listImportable dirs;

  getRealAbsolutePath =
    path:
    let
      realRootPath = /. + repoRealRoot;
      pathRelative = lib.path.removePrefix (/. + repoRootPath) path;
    in
    lib.path.append realRootPath pathRelative;

  # Write a script derivation laid out under baseDir with a passthru.scriptName.
  # scriptName defaults to the path's basename:
  #   mkNamedScript { inherit pkgs; baseDir = "share/mpv/scripts"; path = ./autofit-snap.js; }
  #   mkNamedScript { inherit pkgs; baseDir = "share/mpv/scripts"; scriptName = "x.js"; text = "..."; }
  mkNamedScript =
    {
      pkgs,
      baseDir,
      path ? null,
      scriptName ? null,
      text ? null,
    }:
    let
      resolvedName =
        if scriptName != null then
          scriptName
        else if path != null then
          baseNameOf path
        else
          throw "mkNamedScript: either path or scriptName must be given";
      resolvedText =
        if path != null then
          builtins.readFile path
        else if text != null then
          text
        else
          throw "mkNamedScript: either path or text must be given";
    in
    (pkgs.writeTextDir "${baseDir}/${resolvedName}" resolvedText).overrideAttrs (_: {
      passthru.scriptName = resolvedName;
    });
}
