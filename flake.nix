{
  description = "Nix Flake producing Apache Maven from source without requiring Apache Maven";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs = inputs: {
    # Sets the source-built maven as pkgs.maven, with nixpkgs' maven build
    # support re-attached. The re-attachment reuses prev.maven's own
    # machinery instead of vendoring the builder: mkBuildMavenPackage is
    # nixpkgs' declared reuse interface for the builder (maven_4 builds on
    # it) and stays a passthrough, so maven_4 keeps working under this
    # overlay; buildMavenPackage binds it to the source-built maven (its
    # mvnJdk default, PATH mvn and meta.platforms all resolve here);
    # buildMaven is rebound explicitly, or its build derivation would
    # silently run the binary maven.
    overlays.default = final: prev:
      let
        maven = (import ./pkgs { pkgs = final; }).maven;
      in
      {
        maven = maven // {
          mkBuildMavenPackage = prev.maven.mkBuildMavenPackage;
          buildMavenPackage = prev.maven.mkBuildMavenPackage maven;
          buildMaven = prev.maven.buildMaven.override { maven = maven; };
          tests = maven.tests or { } // {
            version = final.testers.testVersion {
              package = maven;
              command = ''
                env MAVEN_OPTS="-Dmaven.repo.local=$TMPDIR/m2" \
                  mvn --version
              '';
            };
          };
        };
      };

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
