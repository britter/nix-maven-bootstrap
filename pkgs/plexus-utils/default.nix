{
  stdenvNoCC,
  fetchFromGitHub,
  jdk,
  ...
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "plexus-utils";
  version = "3.6.4";

  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-utils";
    tag = "plexus-utils-${finalAttrs.version}";
    hash = "sha256-LXIVIH+yvFy2srcdKaOX9Lk0A5RxkUdkyT2UdDpihac=";
  };

  nativeBuildInputs = [ jdk ];

  buildPhase = ''
    runHook preBuild

    mkdir -p build/classes

    # Main sources: Java 8
    find src/main/java -name '*.java' > build/sources.txt

    javac \
      --release 8 \
      -encoding UTF-8 \
      -proc:none \
      -d build/classes \
      @build/sources.txt

    # Multi-release sources
    for release in 9 10 11; do
      sourceDir="src/main/java$release"

      if [ -d "$sourceDir" ]; then
        mkdir -p "build/classes/META-INF/versions/$release"

        find "$sourceDir" -name '*.java' \
          > "build/sources-$release.txt"

        if [ -s "build/sources-$release.txt" ]; then
          javac \
            --release "$release" \
            -encoding UTF-8 \
            -proc:none \
            -classpath build/classes \
            -d "build/classes/META-INF/versions/$release" \
            @"build/sources-$release.txt"
        fi
      fi
    done

    # Copy resources
    if [ -d src/main/resources ]; then
      cp -r src/main/resources/. build/classes/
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
    Automatic-Module-Name: org.codehaus.plexus.util

    EOF

    jar --create \
      --file $out/share/java/plexus-utils.jar \
      --manifest build/MANIFEST.MF \
      -C build/classes .

    runHook postInstall
  '';
})
