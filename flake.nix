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
      # support re-attached. buildMavenPackage is attached in the maven
      # package's passthru, sourced from pkgs.maven — under this overlay
      # that resolves through the // merge to the factory passthrough
      # below, whose right side lazily shadows the package's own member
      # (removing it would make that lookup self-referential). Attached in
      # passthru rather than here, it survives maven.override
      # { jdk_headless = ... } (anyk's pattern), which drops attributes
      # merged on top of a derivation. The overlay only binds buildMaven
      # itself, whose build derivation would otherwise silently run the
      # binary maven — build-maven.nix closes over prev's maven and cannot
      # be reattached from inside the scope.
      overlays.default =
        final: prev:
        let
          inherit ((import ./pkgs { pkgs = final; })) maven;
        in
        {
          maven = maven // {
            mkBuildMavenPackage = prev.maven.mkBuildMavenPackage;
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
            "buildJavaApplication"
            "classpathOrder"
            "lib"
            "callPackage"
            "newScope"
            "overrideScope"
            "packages"
          ];
          # Smoke tests ride with the maven package: they build nixpkgs'
          # maven.buildMavenPackage consumers against the overlay's maven
          # (pkgs/maven-smoke.nix), checking its drop-in contract, and sit
          # next to distribution-compare under passthru.tests.
          maven = cleaned.maven // {
            passthru = cleaned.maven.passthru // {
              tests =
                (cleaned.maven.passthru.tests or { })
                // lib.mapAttrs' (name: pkg: lib.nameValuePair "smoke-${name}" pkg) (
                  import ./pkgs/maven-smoke.nix {
                    inherit pkgs;
                    overlay = inputs.self.overlays.default;
                  }
                );
            };
          };
        in
        # Building the scope selects from pkgs (lib, newScope). On systems
        # nixpkgs no longer ships (darwin, dropped in 26.11) that evaluation
        # throws at the scope's own whnf — outside nix flake show's per-leaf
        # error handling, so it would crash the whole command. Degrade such
        # systems to an empty set; their packages could not evaluate anyway.
        if (builtins.tryEval (builtins.attrNames cleaned)).success then
          cleaned // { inherit maven; }
        else
          { }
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
