{
  description = "Nix Flake producing Apache Maven from source without requiring Apache Maven";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    # Formatters and hooks, pinned to our nixpkgs so the tooling evals
    # against the same tree the packages do.
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      inherit (inputs.nixpkgs) lib;

      # The repo's treefmt configuration. Its wrapper is the `nix fmt`
      # formatter and the pre-commit hook's tool, so treefmt.nix stays the
      # only place formatters are configured.
      treefmtConfig = import ./treefmt.nix;

      # Per-system tooling wiring: the treefmt evaluation feeds the pre-commit
      # hook run, and both feed the devShell. Returns the output fragments
      # (formatter, checks, devShells) for one system.
      perSystem =
        system: pkgs:
        let
          inherit ((import ./pkgs { inherit pkgs; })) maven;
          treefmt = inputs.treefmt-nix.lib.evalModule pkgs treefmtConfig;
          preCommit = inputs.pre-commit-hooks.lib.${system}.run (
            {
              src = ./.;
            }
            // import ./pre-commit.nix treefmt.config.build.wrapper
          );
        in
        {
          # fragments are keyed by system so the fold below deep-merges them
          # into system-mapped flake outputs
          formatter.${system} = treefmt.config.build.wrapper;

          checks.${system} = {
            treefmt = treefmt.config.build.check ./.;
            pre-commit-check = preCommit;
          };

          devShells.${system}.default = pkgs.mkShell {
            inherit (preCommit) shellHook;
            # the hooks' packages: the treefmt wrapper, git, pre-commit, ...
            buildInputs = preCommit.enabledPackages;
            packages = [ maven ];
          };
        };
    in
    {
      # Sets the source-built maven as pkgs.maven, with nixpkgs' maven build
      # support re-attached. The re-attachment reuses prev.maven's own
      # machinery instead of vendoring the builder: mkBuildMavenPackage is
      # nixpkgs' declared reuse interface for the builder (maven_4 builds on
      # it) and stays a passthrough, so maven_4 keeps working under this
      # overlay; buildMavenPackage binds it to the source-built maven (its
      # mvnJdk default, PATH mvn and meta.platforms all resolve here);
      # buildMaven is rebound explicitly, or its build derivation would
      # silently run the binary maven.
      overlays.default =
        final: prev:
        let
          inherit ((import ./pkgs { pkgs = final; })) maven;
        in
        {
          maven = maven // {
            mkBuildMavenPackage = prev.maven.mkBuildMavenPackage;
            buildMavenPackage = prev.maven.mkBuildMavenPackage maven;
            buildMaven = prev.maven.buildMaven.override { inherit maven; };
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
    }
    # formatter, checks and devShells come from the per-system wiring,
    # merged over the systems git-hooks.nix supports (its lib is defined for
    # a subset only — no armv6l etc.), intersected with nixpkgs'.
    // builtins.foldl' lib.recursiveUpdate { } (
      lib.attrValues (
        builtins.mapAttrs perSystem (
          builtins.intersectAttrs inputs.pre-commit-hooks.lib inputs.nixpkgs.legacyPackages
        )
      )
    );
}
