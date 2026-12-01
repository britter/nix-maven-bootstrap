# Pre-commit hook configuration (cachix/git-hooks.nix), evaluated per system
# in flake.nix: the hook runs the treefmt wrapper built from treefmt.nix
# rather than individual formatters, so treefmt.nix stays the only place
# formatters are configured.
treefmtWrapper: {
  hooks.treefmt = {
    enable = true;
    package = treefmtWrapper;
  };
}
