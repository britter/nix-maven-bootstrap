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
#     automaticModuleName = "org.apache.maven.${finalAttrs.pname}";
#   })
#
# Expected source layout (inside `src`, optionally under `subdir`):
#
#   src/main/java        main sources
#   src/main/java<N>     optional multi-release sources for release N
#   src/main/resources   optional resources, copied into the jar
#
# When the `modello` package is passed, its setup hook generates sources from
# the configured .mdo models into build/generated-sources during preBuild.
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

      root = if (args.subdir or "") == "" then "" else args.subdir + "/";
      mainSources = "${root}src/main/java";

      classpath = lib.concatMapStringsSep ":" (dep: "${dep}/share/java/*") (args.deps or [ ]);
      classpathArgs = lib.optionalString ((args.deps or [ ]) != [ ]) "-classpath ${classpath}";
    in
    {
      pname = args.pname;
      version = args.version;
      src = args.src;

      nativeBuildInputs = [ jdk ] ++ lib.optional ((args.modello or null) != null) args.modello;

      modelloModels = args.modelloModels or [ ];
      modelloTypes = args.modelloTypes or [ ];
      modelloVersion = args.modelloVersion or null;
      modelloPluralExceptions = args.modelloPluralExceptions or [ ];

      jarName = args.jarName or "${args.pname}-${args.version}.jar";

      buildPhase = ''
        runHook preBuild

        # build/generated-sources may stay empty when the hook is inert
        mkdir -p build/classes build/generated-sources

        find ${mainSources} build/generated-sources -name '*.java' > build/sources.txt

        javac \
          --release ${toString (args.javaRelease or 8)} \
          -encoding UTF-8 \
          -proc:none \
          ${classpathArgs} \
          -d build/classes \
          @build/sources.txt

        # Multi-release sources: src/main/java<N>, compiled for each release
        for sourceDir in ${mainSources}[0-9]*; do
          [ -d "$sourceDir" ] || continue

          release="''${sourceDir##*java}"

          mkdir -p "build/classes/META-INF/versions/$release"

          find "$sourceDir" -name '*.java' > "build/sources-$release.txt"

          if [ -s "build/sources-$release.txt" ]; then
            javac \
              --release "$release" \
              -encoding UTF-8 \
              -proc:none \
              -classpath "build/classes${lib.optionalString ((args.deps or [ ]) != [ ]) ":${classpath}"}" \
              -d "build/classes/META-INF/versions/$release" \
              @"build/sources-$release.txt"
          fi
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

        {
          echo "Manifest-Version: 1.0"
          echo "Build-By: Nix"
          echo "Multi-Release: true"
          ${lib.optionalString ((args.automaticModuleName or null) != null) ''
            echo "Automatic-Module-Name: ${args.automaticModuleName}"
          ''}
          echo ""
        } > build/MANIFEST.MF

        jar --create \
          --file $out/share/java/${args.jarName or "${args.pname}-${args.version}.jar"} \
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
