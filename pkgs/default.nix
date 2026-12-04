# Scope wiring for the packages auto-discovered from pkgs/by-name (see
# by-name-overlay.nix): every by-name/<shard>/<name>/package.nix becomes an
# attribute of this scope, and each package's callPackage arguments resolve
# from nixpkgs overlaid with the scope itself. Repo-local packages therefore
# depend on each other by attribute name, with no manual wiring. Scope
# attributes win over nixpkgs on name collision — this is what makes e.g.
# `modello` resolve to this repo's Modello build, not nixpkgs'.
#
# The scope body below is the complete set of attributes that by-name cannot
# express:
#
# - buildJavaPackage is the generic builder (pkgs/build-java-package), and
#   buildJavaApplication (pkgs/build-java-application) layers a mainClass
#   wrapper on it. Both are functions rather than derivations, so they are
#   wired here once and filtered out of the flake's packages output
#   (flake.nix).
# - lib is nixpkgs lib extended with java packaging helpers (getJar,
#   makeClasspath): scope attributes win over nixpkgs, so every package's
#   `lib` argument resolves to it.
# - The slf4j module jars that other packages compile against are reactor
#   members (passthru.modules of the slf4j projects), not packages of their
#   own. callPackage resolves arguments by name, so the slf4j version is part
#   of the name: sisu compiles against 1.7.36 (its 1.1.2 pins it), maven and
#   maven-resolver against 2.x.
{ pkgs }:
let
  inherit (pkgs) lib;

  byName = import ./by-name-overlay.nix ./by-name;
in
lib.makeScope pkgs.newScope (
  self:
  {
    lib = pkgs.lib.extend (
      self: _: {
        # Path of a package's jar, like getExe for executables. Source-built
        # packages (buildJavaPackage) install a single jar at
        # share/java/<jarName> (re-exported on the derivation, defaulting to
        # <pname>-<version>.jar); fetched artifacts (fetchMavenArtifact) expose
        # the raw jar as passthru.jar — their own share/java name derives from
        # the artifactId, which the derivation does not retain.
        getJar =
          pkg:
          pkg.passthru.jar or (
            if pkg ? jarName then
              "${pkg}/share/java/${pkg.jarName}"
            else
              "${pkg}/share/java/${pkg.pname}-${pkg.version}.jar"
          );

        # Colon-joined getJar over a list of packages, like makeLibraryPath.
        makeClasspath = lib.concatMapStringsSep ":" self.getJar;
      }
    );

    # Wired with the scope's callPackage (not pkgs') so scope helpers like
    # classpathOrder reach the builder.
    buildJavaPackage = self.callPackage ./build-java-package { };

    buildJavaApplication = self.callPackage ./build-java-application { };

    # Canonical order for classpath entries: sorted by pname-version, so the
    # order of a dependency declaration cannot change the classpath (and
    # with it, the derivation). Classpath order is otherwise meaningless:
    # no single classpath here carries duplicate classes, and the
    # distribution's lib/ is globbed at runtime. Overlapping jars on one
    # classpath are a graph bug to fix, not an ordering knob.
    classpathOrder = lib.sort (
      a: b: "${a.pname or ""}-${a.version or ""}" < "${b.pname or ""}-${b.version or ""}"
    );

    slf4j-api = self.slf4j_2.passthru.modules.slf4j-api;
    slf4j-simple = self.slf4j_2.passthru.modules.slf4j-simple;
    slf4j-api_1 = self.slf4j_1.passthru.modules.slf4j-api;
    # only slf4j 1.7.36 builds slf4j-nop (the modello CLI's runtime binding)
    slf4j-nop = self.slf4j_1.passthru.modules.slf4j-nop;
    jcl-over-slf4j = self.slf4j_2.passthru.modules.jcl-over-slf4j;
    # wagon-provider-api is a reactor member of the wagon project (maven-compat
    # and the resolver's wagon transport compile against it)
    wagon-provider-api = self.wagon.passthru.modules.wagon-provider-api;
    # logback-core is a reactor member of the logback project (maven's
    # embedder compiles against it); logback-classic follows later.
    logback-core = self.logback.passthru.modules.logback-core;
  }
  // byName self
)
