# treefmt configuration, evaluated per system in flake.nix
# (treefmt-nix.lib.evalModule). The resulting wrapper is the `nix fmt`
# formatter and the pre-commit hook's tool (pre-commit.nix), so this file
# stays the only place formatters are configured.
{
  projectRootFile = "flake.nix";
  programs = {
    deadnix.enable = true;
    nixfmt.enable = true;
    statix.enable = true;
  };
}
