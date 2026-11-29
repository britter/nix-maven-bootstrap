# Generic builder for Java packages: compiles sources with javac and packs a
# jar, without Maven or Gradle. Builds on stdenvNoCC.
#
# Like mkDerivation, it takes either an attribute set or a
# `finalAttrs: attrSet` function. The fixpoint is built with
# lib.makeExtensible, so finalAttrs is the fully resolved set of derivation
# arguments (defaults applied) and arguments can reference each other:
#
#   buildJavaPackage (finalAttrs: {
#     pname = "maven-model";
#     ...
#     subdir = finalAttrs.pname;
#     manifest."Automatic-Module-Name" = "org.apache.maven.${finalAttrs.pname}";
#   })
#
# Attributes consumed by the builder itself:
#
#   src, pname, version
#   subdir                subdirectory of the checkout to build (default: "")
#   mainSourcesDir        java source root, relative to subdir (default:
#                         "src/main/java"; overridable for repos with a
#                         non-standard layout)
#   deps                  classpath dependencies (default: [])
#   javaRelease           javac --release for the main sources (default: 8)
#   manifest              extra jar manifest attributes, name -> value,
#                         written after the builder's prefill of
#                         Manifest-Version: 1.0, Build-By: Nix and
#                         Multi-Release: true (default: {})
#   jarName               installed jar name (default: "${pname}-${version}.jar")
#   nativeBuildInputs     merged with jdk
#   resourceFilterVars    attrset of ${placeholder} -> value, substituted in
#                         text resources by the process-resources hook
#                         (default: none)
#
# Every other attribute is forwarded to the derivation untouched. That is the
# extension point for setup hooks: adding a hook package to nativeBuildInputs
# activates it, and hook-specific attributes become environment variables it
# reads. E.g. the modello hook (pkgs/by-name/mo/modello) is activated with
# `nativeBuildInputs = [ modello ];` and configured through modelloModels,
# modelloTypes, modelloVersion and modelloPluralExceptions — none of which
# this builder knows about (see the hook's header for their meaning).
#
# Expected source layout (inside `src`, optionally under `subdir`):
#
#   src/main/java        main sources
#   src/main/java<N>     optional multi-release sources for release N
#   src/main/resources   optional resources, copied into the jar
{
  lib,
  stdenvNoCC,
  jdk,
}:
userArgs:
let
  scope = lib.makeExtensible (
    finalAttrs:
    let
      args = if lib.isFunction userArgs then userArgs finalAttrs else userArgs;

      # Attributes consumed by the builder; everything else is forwarded to
      # the derivation untouched.
      forwarded = builtins.removeAttrs args [
        "subdir"
        "mainSourcesDir"
        "deps"
        "javaRelease"
        "manifest"
        "jarName"
        "nativeBuildInputs"
        "resourceFilterVars"
      ];

      root = if (args.subdir or "") == "" then "" else args.subdir + "/";
      # Maven standard layout; overridable for repos that keep their java
      # root elsewhere (e.g. javax-inject's sources sit in src/ directly)
      mainSourcesDir = args.mainSourcesDir or "src/main/java";
      mainSources = "${root}${mainSourcesDir}";
      # Some modules (e.g. maven-repository-metadata) generate their entire
      # main source set from .mdo models and have no checked-in java directory
      mainSourcesArgs =
        lib.optionalString (builtins.pathExists (args.src + "/${root}${mainSourcesDir}")) "${mainSources} ";

      classpath = lib.concatMapStringsSep ":" (dep: "${dep}/share/java/*") (args.deps or [ ]);
      # Quoted: bash must not glob the wildcard entries (a multi-entry pattern
      # matches nothing and would vanish); javac expands dir/* itself
      classpathArgs = lib.optionalString ((args.deps or [ ]) != [ ]) ''-classpath "${classpath}"'';

      jarName = args.jarName or "${args.pname}-${args.version}.jar";
    in
    forwarded
    // {
      nativeBuildInputs = [ jdk ] ++ (args.nativeBuildInputs or [ ]);

      inherit jarName;

      # re-exported for hooks (e.g. maven-pom-hook locating the module pom)
      subdir = args.subdir or "";

      # newline-separated name=value pairs for the process-resources hook —
      # attribute sets cannot cross into the environment directly
      resourceFilterVars = lib.concatStringsSep "\n" (
        lib.mapAttrsToList (name: value: "${name}=${value}") (args.resourceFilterVars or { })
      );

      buildPhase = ''
        runHook preBuild

        # build/generated-sources may stay empty when no hook generates into it
        mkdir -p build/classes build/generated-sources

        # module-info.java is never compiled: a JPMS descriptor only compiles
        # as a whole module (--module-source-path), and consumers here run on
        # the classpath where META-INF/versions/9/module-info.class is dead
        # weight anyway
        find ${mainSourcesArgs}build/generated-sources -name '*.java' \
          ! -name module-info.java > build/sources.txt

        javac \
          --release ${toString (args.javaRelease or 8)} \
          -encoding UTF-8 \
          ''${annotationProcessorFlags:--proc:none} \
          -Xpkginfo:always \
          ${classpathArgs} \
          -d build/classes \
          @build/sources.txt

        # Multi-release sources: src/main/java<N>, compiled for each release
        for sourceDir in ${mainSources}[0-9]*; do
          [ -d "$sourceDir" ] || continue

          release="''${sourceDir##*java}"

          find "$sourceDir" -name '*.java' ! -name module-info.java \
            > "build/sources-$release.txt"

          # skip releases with nothing but a (filtered) module descriptor
          [ -s "build/sources-$release.txt" ] || continue

          mkdir -p "build/classes/META-INF/versions/$release"

          javac \
            --release "$release" \
            -encoding UTF-8 \
            -proc:none \
            -Xpkginfo:always \
            -classpath "build/classes${lib.optionalString ((args.deps or [ ]) != [ ]) ":${classpath}"}" \
            -d "build/classes/META-INF/versions/$release" \
            @"build/sources-$release.txt"
        done

        # Copy resources
        if [ -d "${root}src/main/resources" ]; then
          cp -r "${root}src/main/resources/." build/classes/
        fi

        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p $out/share/java

        # jar manifest: fixed prefill, then user entries from the manifest
        # attribute (attrSet name -> value)
        {
          echo "Manifest-Version: 1.0"
          echo "Build-By: Nix"
          echo "Multi-Release: true"
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (name: value: ''echo "${name}: ${value}"'') (args.manifest or { })
          )}
          echo ""
        } > build/MANIFEST.MF

        jar --create \
          --file $out/share/java/${jarName} \
          --manifest build/MANIFEST.MF \
          -C build/classes .

        runHook postInstall
      '';
    }
  );

  # makeExtensible adds scope plumbing; strip it before mkDerivation
  derivationArgs = builtins.removeAttrs scope [
    "extend"
    "__unfix__"
  ];
in
stdenvNoCC.mkDerivation derivationArgs
