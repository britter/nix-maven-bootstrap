# Turns the pkgs/by-name directory tree into an attribute set of packages, as
# an overlay over a scope: each by-name/<shard>/<name>/package.nix becomes an
# attribute <name>, defined as `self.callPackage <path> { }` (see
# pkgs/default.nix for the scope).
#
# Adapted from nixpkgs pkgs/top-level/by-name-overlay.nix, which does the same
# for nixpkgs. The two-letter shard is a filesystem convention (first two
# characters of the name, keeping directory listings small at nixpkgs scale);
# it is flattened away here. No validity checks are done: a mistyped
# dependency fails with callPackage's own error, which points at the
# unresolved function argument.
directory:
let
  inherit (builtins)
    readDir
    attrNames
    concatLists
    listToAttrs
    ;

  # One { name, value = package.nix path } pair per package under a shard.
  # Non-directories (e.g. a README.md next to the shards) are ignored.
  namesForShard =
    shard:
    if (readDir directory).${shard} != "directory" then
      [ ]
    else
      map (name: {
        inherit name;
        value = directory + "/${shard}/${name}/package.nix";
      }) (attrNames (readDir (directory + "/${shard}")));

  packageEntries = concatLists (map namesForShard (attrNames (readDir directory)));
in
self:
listToAttrs (
  map (entry: {
    inherit (entry) name;
    value = self.callPackage entry.value { };
  }) packageEntries
)
