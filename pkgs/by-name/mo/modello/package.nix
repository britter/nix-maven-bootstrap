# Binary bootstrap of Modello 2.10.0 (the version pinned by maven 3.10.2 for
# maven-model code generation), fetched from Maven Central instead of built
# from source.
#
# Generators are looked up at runtime through a Sisu/Plexus container, so the
# wrapper's classpath must contain the generator jars plus their transitive
# runtime dependencies (sisu, guice, asm, plexus, ...). Versions follow the
# dependencyManagement in modello-2.10.0's parent poms.
{
  lib,
  stdenvNoCC,
  jdk,
  fetchMavenArtifact,
  makeWrapper,
  javax-inject,
}:
let
  version = "2.10.0";

  artifact = { groupId, artifactId, version, hash }: fetchMavenArtifact {
    inherit groupId artifactId version hash;
  };

  jars = {
    modello-core = artifact {
      groupId = "org.codehaus.modello";
      artifactId = "modello-core";
      inherit version;
      hash = "sha256-zF9a3uA1AxEnsL6aZeMiloq3q9ekrR4VDYmkHKfuuc4=";
    };
    modello-plugin-java = artifact {
      groupId = "org.codehaus.modello";
      artifactId = "modello-plugin-java";
      inherit version;
      hash = "sha256-v+LlYfzGE0tDesBkJT9IhDjLtOC/9D44o8B97TFD508=";
    };
    modello-plugin-xml = artifact {
      groupId = "org.codehaus.modello";
      artifactId = "modello-plugin-xml";
      inherit version;
      hash = "sha256-Ju7IlGye5zqbsN5LrUBM4NAxw+3tjc22diS2KjXBod8=";
    };
    modello-plugin-xpp3 = artifact {
      groupId = "org.codehaus.modello";
      artifactId = "modello-plugin-xpp3";
      inherit version;
      hash = "sha256-HCCvyysJQvb+MCdGvVJKlPmAak/k9iktsFOP4kUfMSs=";
    };
    sisu-plexus = artifact {
      groupId = "org.eclipse.sisu";
      artifactId = "org.eclipse.sisu.plexus";
      version = "1.1.2";
      hash = "sha256-/DdTdAJYx0757ia7iwsjIV2gPcbTLQxfGi0f1AAX4Rc=";
    };
    sisu-inject = artifact {
      groupId = "org.eclipse.sisu";
      artifactId = "org.eclipse.sisu.inject";
      version = "1.1.2";
      hash = "sha256-bhtU9FyVYn0CgIl5ozV/bZNwiHOWaP7qVSyCXGy74H8=";
    };
    guice = artifact {
      groupId = "com.google.inject";
      artifactId = "guice";
      version = "5.1.0";
      hash = "sha256-QTDlC/rEgJnIYPDZA7kYYMgaJJyQ84JF+P7Vj8gXvCY=";
    };
    guava = artifact {
      groupId = "com.google.guava";
      artifactId = "guava";
      version = "33.8.0-jre";
      hash = "sha256-l7eew/LApjE6DC31HOGr34kH5lMYA0Z7ge/Kr5mzUWE=";
    };
    failureaccess = artifact {
      groupId = "com.google.guava";
      artifactId = "failureaccess";
      version = "1.0.3";
      hash = "sha256-y/w5BrGbj1XdfP1t/gqkUy6DQlDX8IC9jSEaPiRrWcs=";
    };
    asm = artifact {
      groupId = "org.ow2.asm";
      artifactId = "asm";
      version = "9.11.1";
      hash = "sha256-rk5uENWdChUAMXdkshiBrYg/hVDjPGbmFC9wMsb7Vmw=";
    };
    plexus-utils = artifact {
      groupId = "org.codehaus.plexus";
      artifactId = "plexus-utils";
      version = "4.1.0";
      hash = "sha256-ai/mnpgwGIK7K7Ba/jZBTrgtb3xjKZzM2y3AK0NYqWg=";
    };
    plexus-xml = artifact {
      groupId = "org.codehaus.plexus";
      artifactId = "plexus-xml";
      version = "3.1.1";
      hash = "sha256-ZwgQEe3UksTpXVu5DiPYCt+Vmpn+ooQsD1Lxw9V1i/k=";
    };
    plexus-component-annotations = artifact {
      groupId = "org.codehaus.plexus";
      artifactId = "plexus-component-annotations";
      version = "2.1.0";
      hash = "sha256-veNhfOm1vPlYQSYEYIAEOvaks7rqQKOxU/Aue7wyrKw=";
    };
    plexus-classworlds = artifact {
      groupId = "org.codehaus.plexus";
      artifactId = "plexus-classworlds";
      version = "2.9.0";
      hash = "sha256-GtMpLNVjOB4/1jLz/e0ZiPnpsr56nz22P/TEztuhP6U=";
    };
    slf4j-api = artifact {
      groupId = "org.slf4j";
      artifactId = "slf4j-api";
      version = "1.7.36";
      hash = "sha256-0+9XXj5JeWeNwBvx3M5RAhSTtNEft/G+itmCh3wWocA=";
    };
    slf4j-nop = artifact {
      groupId = "org.slf4j";
      artifactId = "slf4j-nop";
      version = "1.7.36";
      hash = "sha256-whSViweBbLRBKzDHvb1DCP/ca6KoN2e486kinL2SdNY=";
    };
  };

  # javax.inject is not among the fetched jars: it is source-built
  # (pkgs/by-name/ja/javax-inject, same version 1) and pinned into the
  # classpath by its share/java path (the builder installs jars as
  # <pname>-<version>.jar).
  classpath = lib.concatStringsSep ":" (
    lib.mapAttrsToList (_: jar: "${jar.jar}") jars
    ++ [ "${javax-inject}/share/java/${javax-inject.pname}-${javax-inject.version}.jar" ]
  );
in
stdenvNoCC.mkDerivation {
  pname = "modello";
  inherit version;

  dontUnpack = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    mkdir -p $out/bin $out/nix-support

    makeWrapper ${jdk}/bin/java $out/bin/modello \
      --add-flags "-cp" \
      --add-flags "${classpath}" \
      --add-flags "org.codehaus.modello.ModelloCli"

    # Setup hook: when modello is in nativeBuildInputs, this runs the
    # generators configured via modelloModels/modelloTypes/modelloVersion
    # during preBuild.
    cp ${./setup-hook.sh} $out/nix-support/setup-hook
  '';

  passthru = {
    inherit jars classpath;
  };

  meta = {
    description = "Modello code generator (binary bootstrap, not built from source)";
    longDescription = ''
      Runs org.codehaus.modello.ModelloCli against a .mdo model file, e.g.:

        modello --model maven.mdo --type java,xpp3-reader --dir out \
          --version 4.0.0 --encoding UTF-8
    '';
    license = lib.licenses.mit;
    platforms = jdk.meta.platforms or lib.platforms.unix;
  };
}
