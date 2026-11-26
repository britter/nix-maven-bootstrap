{
  stdenvNoCC,
  fetchFromGitHub,
  jdk,
  plexus-utils,
  modello,
  lib,
  ...
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "maven";
  version = "3.10.2";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven";
    tag = "maven-${finalAttrs.version}";
    hash = "sha256-QpZeaZGQRsV1NNEOvARrc/kk4uHFBj6KBcwYXLQdYME=";
  };

  nativeBuildInputs = [
    jdk
    plexus-utils
    modello
  ];

  buildPhase =
    let
      getJars = dep: "${dep}/share/java/*";
      mkClasspath = lib.concatMapStringsSep ":" getJars;
      classpath = mkClasspath [ plexus-utils ];
    in
    ''
      runHook preBuild

      mkdir -p build/classes build/generated-sources

      # Generate the mdo-based sources with the binary modello tool, mirroring
      # the goals configured in maven-model/pom.xml
      modello \
        --model maven-model/src/main/mdo/maven.mdo \
        --type java,xpp3-reader,xpp3-extended-reader,xpp3-writer,xpp3-extended-writer \
        --dir build/generated-sources \
        --version 4.0.0 \
        --encoding UTF-8

      # Main sources: Java 8
      find maven-model/src/main/java build/generated-sources -name '*.java' > build/sources.txt

      javac \
        --release 8 \
        -encoding UTF-8 \
        -proc:none \
        -classpath ${classpath} \
        -d build/classes \
        @build/sources.txt

      # Multi-release sources
      for release in 9 10 11; do
        sourceDir="maven-model/src/main/java$release"

        if [ -d "$sourceDir" ]; then
          mkdir -p "build/classes/META-INF/versions/$release"

          find "$sourceDir" -name '*.java' \
            > "build/sources-$release.txt"

          if [ -s "build/sources-$release.txt" ]; then
            javac \
              --release "$release" \
              -encoding UTF-8 \
              -proc:none \
              -classpath "build/classes:${classpath}" \
              -d "build/classes/META-INF/versions/$release" \
              @"build/sources-$release.txt"
          fi
        fi
      done

      # Copy resources
      if [ -d maven-model/src/main/resources ]; then
        cp -r maven-model/src/main/resources/. build/classes/
      fi

      runHook postBuild
    '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/java

    cat > build/MANIFEST.MF <<EOF
    Manifest-Version: 1.0
    Build-By: Nix
    Multi-Release: true
    Automatic-Module-Name: org.apache.maven.maven-model

    EOF

    jar --create \
      --file $out/share/java/maven-model.jar \
      --manifest build/MANIFEST.MF \
      -C build/classes .

    runHook postInstall
  '';
})
