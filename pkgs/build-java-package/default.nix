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
#     # sourceRoot is relative to the unpacked checkout, named after the
#     # fetcher's `name` (src.name — "source" for a default fetchFromGitHub)
#     sourceRoot = "${finalAttrs.src.name}/${finalAttrs.pname}";
#     manifest."Automatic-Module-Name" = "org.apache.maven.${finalAttrs.pname}";
#   })
#
# Attributes consumed by the builder itself:
#
#   src, pname, version, sourceRoot
#                         as in mkDerivation
#   mainSourcesDir        java source root, relative to sourceRoot (default:
#                         "src/main/java"; overridable for repos with a
#                         non-standard layout)
#   compileDependencies   jars javac compiles against: the module pom's
#                         compile scope, transitives flattened by hand
#                         (default: []). They propagate at runtime.
#   runtimeDependencies   jars only the runtime graph needs: kept off javac's
#                         classpath, still propagated (Maven runtime scope,
#                         or pom compile scope the sources never import)
#                         (default: [])
#   compileOnlyDependencies
#                         jars javac compiles against that do not
#                         propagate at runtime (Maven's provided scope, or
#                         compile scope the runtime graph satisfies some
#                         other way, e.g. classes merged into the module's
#                         own jar). They — and their transitive closures —
#                         stay out of the runtime classpath (default: [])
#   exclusions            derivations dropped from the runtime closure
#                         wherever the fold finds them (compared by
#                         outPath): a dependency's transitive graph carries
#                         a jar a conflicting version supersedes on this
#                         classpath. Every exclusion must be part of the
#                         closure (default: [])
#   annotationProcessorDependencies
#                         jars on javac's -processorpath only: annotation
#                         processors run during the main compilation. They
#                         stay off the compile classpath and out of both
#                         classpath passthrus (default: [])
#   annotationProcessors  processor entrypoint classes (javac -processor).
#                         With neither attribute set, javac runs with
#                         -proc:none (default: none)
#   javaRelease           javac --release for the main sources (default: 8)
#   javacFlags            extra flags appended to every javac invocation,
#                         one flag per list element (default: none)
#   manifest              extra jar manifest attributes, name -> value,
#                         written after the builder's prefill of
#                         Manifest-Version: 1.0, Build-By: Nix and
#                         Multi-Release: true (default: {})
#   jarName               installed jar name (default: "${pname}-${version}.jar")
#   nativeBuildInputs     merged with jdk
#   resourceFilterVars    attrset of ${placeholder} -> value, substituted in
#                         text resources by the filter-resources hook
#                         (default: none)
#
# Two classpath concepts are exposed on every built package via passthru:
#
#   passthru.compileClasspath   what javac compiles against: the declared
#                               compile and compile-only dependencies
#   passthru.runtimeClasspath  the declared compile and runtime dependencies
#                               plus every dep's runtimeClasspath, applied
#                               recursively: the transitive runtime
#                               dependency closure — compile-only deps, and
#                               their transitive closures, are never part of
#                               it; `exclusions` are dropped from it.
#                               Deduplicated and sorted by pname-version, so
#                               reordering the declaration cannot change it. Does
#                               not include the module's own jar (nor
#                               build-time tools like hook jars) — consumers
#                               add roots, e.g. a distribution's lib/ is the
#                               union over modules of
#                               [ module ] ++ runtimeClasspath. Deps
#                               without the attribute (binary stopgap jars)
#                               are leaves and contribute themselves only.
#
# Every other attribute is forwarded to the derivation untouched. That is the
# extension point for setup hooks: adding a hook package to nativeBuildInputs
# activates it, and hook-specific attributes become environment variables it
# reads. E.g. the modello hook (pkgs/by-name/mo/modello) is activated with
# `nativeBuildInputs = [ modello ];` and configured through modelloModels,
# modelloTypes, modelloVersion and modelloPluralExceptions — none of which
# this builder knows about (see the hook's header for their meaning).
#
# Expected source layout (inside `sourceRoot`, i.e. the build directory):
#
#   src/main/java        main sources
#   src/main/java<N>     optional multi-release sources for release N
#   src/main/resources   optional resources, copied into the jar
{
  lib,
  stdenvNoCC,
  jdk,
  classpathOrder,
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
        "mainSourcesDir"
        "compileDependencies"
        "runtimeDependencies"
        "compileOnlyDependencies"
        "exclusions"
        "annotationProcessorDependencies"
        "annotationProcessors"
        "javaRelease"
        "javacFlags"
        "manifest"
        "jarName"
        "nativeBuildInputs"
        "resourceFilterVars"
        "compileClasspath"
        "runtimeClasspath"
      ];

      # stdenv cds into sourceRoot after unpacking, so every build-phase
      # path (sources, resources, generated-sources) is relative to the
      # build directory — the builder needs no path prefixing of its own
      #
      # Maven standard layout; overridable for repos that keep their java
      # root elsewhere (e.g. javax-inject's sources sit in src/ directly)
      mainSourcesDir = args.mainSourcesDir or "src/main/java";
      mainSources = mainSourcesDir;

      # The classpath concepts (see the header comment):
      #
      #   compileClasspath  what javac compiles against — the declared
      #                     compileDependencies plus compileOnlyDependencies
      #   runtimeClasspath  the transitive runtime dependency closure:
      #                     declared compile and runtime dependencies, plus
      #                     each dep's runtimeClasspath; deps without the
      #                     attribute are leaves. Compile-only dependencies —
      #                     and their transitive closures — stay out of the
      #                     fold; exclusions are dropped from it. Both
      #                     classpaths are in canonical order
      #                     (classpathOrder), so the order of a declaration
      #                     cannot change the derivation.
      compileDependencies = args.compileDependencies or [ ];
      runtimeDependencies = args.runtimeDependencies or [ ];
      # The propagating half of the graph: what the runtime closure folds
      # over. Compile-only deps are on javac's classpath only.
      propagatingDependencies = classpathOrder (lib.unique (compileDependencies ++ runtimeDependencies));
      compileClasspath = classpathOrder (
        lib.unique (compileDependencies ++ (args.compileOnlyDependencies or [ ]))
      );

      # The runtime closure before exclusions: direct deps plus each dep's
      # own closure, deduplicated and canonically ordered
      runtimeClosure = classpathOrder (
        lib.unique (
          propagatingDependencies
          ++ lib.concatMap (dep: dep.passthru.runtimeClasspath or [ ]) propagatingDependencies
        )
      );

      # Exclusions name derivations; comparison by outPath, so the same jar
      # is dropped wherever the fold finds it
      excludedPaths = map (dep: dep.outPath) (args.exclusions or [ ]);
      runtimeClasspath = lib.filter (dep: !lib.elem dep.outPath excludedPaths) runtimeClosure;

      unknownExclusions = lib.filter (
        dep: !lib.elem dep.outPath (map (dep: dep.outPath) runtimeClosure)
      ) (args.exclusions or [ ]);

      # A dependency is either propagating (compile/runtime scope) or
      # compile-only, never both — a double declaration would leave the
      # runtime closure at the mercy of which list a reader happens to see.
      # Nix compares derivations by outPath.
      compileOnlyOverlap = lib.intersectLists (args.compileOnlyDependencies or [ ]) (
        compileDependencies ++ runtimeDependencies
      );

      # Annotation processing: -processorpath from the declared processor
      # dependencies (canonical order, like the classpaths), -processor the
      # entrypoint classes. With neither attribute set, javac runs with
      # -proc:none. Processor jars are build-time tools: on -processorpath
      # only, never on the compile classpath, never in the passthrus.
      #
      # The processor path is globbed to explicit jars by the build phase
      # (below): javac expands dir/* wildcards in -classpath, but not in
      # -processorpath.
      annotationProcessorDependencies = classpathOrder (
        lib.unique (args.annotationProcessorDependencies or [ ])
      );
      annotationProcessors = args.annotationProcessors or [ ];
      annotationProcessorArgs =
        if annotationProcessors == [ ] && annotationProcessorDependencies == [ ] then
          "-proc:none"
        else
          lib.concatStringsSep " " (
            lib.optionals (annotationProcessors != [ ]) [
              "-processor"
              (lib.concatStringsSep "," annotationProcessors)
            ]
            ++ lib.optionals (annotationProcessorDependencies != [ ]) [
              ''-processorpath "$processorPath"''
            ]
          );

      classpath = lib.concatMapStringsSep ":" (dep: "${dep}/share/java/*") compileClasspath;
      # Quoted: bash must not glob the wildcard entries (a multi-entry pattern
      # matches nothing and would vanish); javac expands dir/* itself
      classpathArgs = lib.optionalString (compileClasspath != [ ]) ''-classpath "${classpath}"'';

      jarName = args.jarName or "${args.pname}-${args.version}.jar";

      javacFlags = lib.concatStringsSep " " (args.javacFlags or [ ]);
    in
    assert lib.assertMsg (compileOnlyOverlap == [ ])
      "${args.pname or "?"}: dependencies declared both in compileOnlyDependencies and in compileDependencies/runtimeDependencies (a dependency is either propagating or compile-only, never both): ${
        lib.concatMapStringsSep ", " (dep: dep.pname or (toString dep)) compileOnlyOverlap
      }";
    assert lib.assertMsg (unknownExclusions == [ ])
      "${args.pname or "?"}: exclusions that are not part of the runtime closure (a no-op exclusion means the version conflict it resolves did not resolve): ${
        lib.concatMapStringsSep ", " (dep: dep.pname or (toString dep)) unknownExclusions
      }";
    forwarded
    // {
      nativeBuildInputs = [ jdk ] ++ (args.nativeBuildInputs or [ ]);

      inherit jarName;

      # The classpath graph, for consumers (distribution assembly, run
      # scripts). See the header comment for the semantics.
      passthru = (args.passthru or { }) // {
        inherit compileClasspath runtimeClasspath;
      };

      # newline-separated name=value pairs for the filter-resources hook —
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
        # weight anyway. Some modules (e.g. maven-repository-metadata)
        # generate their entire main source set from .mdo models and have no
        # checked-in java directory
        mainSourcesArgs=""
        if [ -d "${mainSources}" ]; then
          mainSourcesArgs="${mainSources} "
        fi
        find ''${mainSourcesArgs}build/generated-sources -name '*.java' \
          ! -name module-info.java > build/sources.txt

        # annotation processor path: the declared processor dependencies'
        # jars, globbed to explicit store paths (see the classpath comment)
        processorPath=""
        for dep in ${toString annotationProcessorDependencies}; do
          for jar in "$dep"/share/java/*; do
            [ -e "$jar" ] || continue
            processorPath="''${processorPath:+$processorPath:}$jar"
          done
        done

        javac \
          --release ${toString (args.javaRelease or 8)} \
          -encoding UTF-8 \
          ${annotationProcessorArgs} \
          ${javacFlags} \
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
            ${javacFlags} \
            -Xpkginfo:always \
            -classpath "build/classes${lib.optionalString (compileClasspath != [ ]) ":${classpath}"}" \
            -d "build/classes/META-INF/versions/$release" \
            @"build/sources-$release.txt"
        done

        # Copy resources
        if [ -d "src/main/resources" ]; then
          cp -r "src/main/resources/." build/classes/
        fi

        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall

        # The default install phase packs whatever the build produced; a
        # derivation that builds nothing (an assembler, dontBuild) packs no
        # jar and installs no share/java directory
        if [ -d build/classes ]; then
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

          # Reproducible packing: `jar` stamps every entry with the current
          # time unless given an explicit --date (ISO-8601). Derive it from
          # stdenv's SOURCE_DATE_EPOCH, clamped to the zip timestamp floor:
          # zip dates start at 1980-01-01T00:00:02Z (2-second DOS granularity),
          # one tick above stdenv's fallback default 315532800. Entry order is
          # the jar tool's own lexicographic sort, independent of the build
          # filesystem's readdir order — with the timestamps fixed, the jar
          # hash depends only on the entry contents.
          jarEpoch=$(( SOURCE_DATE_EPOCH < 315532802 ? 315532802 : SOURCE_DATE_EPOCH ))

          jar --create \
            --date "$(date -u -d "@''${jarEpoch}" '+%Y-%m-%dT%H:%M:%SZ')" \
            --file $out/share/java/${jarName} \
            --manifest build/MANIFEST.MF \
            -C build/classes .
        fi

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
