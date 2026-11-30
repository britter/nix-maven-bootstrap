{
  description = "Nix Flake producing Apache Maven from source without requiring Apache Maven";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs = inputs: {
    devShells = builtins.mapAttrs (_system: pkgs: {
      default = pkgs.mkShell {
        packages = [
          pkgs.hello
        ];
      };
    }) inputs.nixpkgs.legacyPackages;
    packages = builtins.mapAttrs (
      _system: pkgs:
      let
        scope = import ./pkgs { inherit pkgs; };
        # Drop the scope's non-derivation attributes (the makeScope plumbing,
        # the builder and the repo lib).
        cleaned = builtins.removeAttrs scope [
          "buildJavaPackage"
          "classpathOrder"
          "lib"
          "callPackage"
          "newScope"
          "overrideScope"
          "packages"
        ];
      in
      # Building the scope selects from pkgs (lib, newScope). On systems
      # nixpkgs no longer ships (darwin, dropped in 26.11) that evaluation
      # throws at the scope's own whnf — outside nix flake show's per-leaf
      # error handling, so it would crash the whole command. Degrade such
      # systems to an empty set; their packages could not evaluate anyway.
      if (builtins.tryEval (builtins.attrNames cleaned)).success then cleaned else { }
    ) inputs.nixpkgs.legacyPackages;
  };
}
