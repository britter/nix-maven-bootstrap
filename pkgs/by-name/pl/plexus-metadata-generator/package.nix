# CLI front end for plexus-component-metadata's descriptor generator: the
# generate-metadata mojo's engine (org.codehaus.plexus.metadata.*) built as a
# program, so a hook can produce the META-INF/plexus/components.xml that
# Maven's runtime container reads for legacy @Component components. The mojo
# itself is a Maven plugin whose dependency closure reaches into the very
# reactor it bootstraps — unusable here.
#
# The generator sources come from the plexus-containers checkout, copied
# (minus the Maven mojos) into the source root next to the in-repo Main at
# build time; the engine boots a Sisu/Plexus container that wires its own
# components from their annotations plus the checkout's own descriptor, so
# the classpath carries the container's runtime graph (sisu-plexus, guice)
# plus the merger's jdom2 and the source-gleaner's qdox. Neither tool jar
# ships in the distribution: this is a build-time tool, like Modello.
{
  lib,
  jdk,
  makeWrapper,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  maven-pom-hook,
  maven,
  sisu,
  plexus-utils,
  plexus-component-annotations,
  asm,
  guice,
  guava,
  failureaccess,
  slf4j-api_1,
  slf4j-nop,
}:
let
  # build-tooling-only pins, keyed by plexus-containers' own pom
  jdom2 = fetchMavenArtifact {
    groupId = "org.jdom";
    artifactId = "jdom2";
    version = "2.0.6.1";
    hash = "sha256-CyD0XjoP2PDRLNxTFrBndukCsTZdsAEYh2+RdcYPMCw=";
  };
  qdox = fetchMavenArtifact {
    groupId = "com.thoughtworks.qdox";
    artifactId = "qdox";
    version = "2.0.3";
    hash = "sha256-/3DBAWVxT+lUbEGKZddOzV1XYjukCM7N6UKPCmCbXRw=";
  };
in
buildJavaPackage (finalAttrs: {
  pname = "plexus-metadata-generator";
  # the plexus-containers release the generator sources come from
  version = "2.2.0";

  # same fetch as plexus-component-annotations: content-addresses to the
  # store path already pinned there
  src = fetchFromGitHub {
    owner = "codehaus-plexus";
    repo = "plexus-containers";
    tag = "plexus-containers-${finalAttrs.version}";
    hash = "sha256-Q8Jdv1jWuxGAGsaxJbn2p2pOolf4goXPIROkkY4mR14=";
  };

  sourceRoot = "${finalAttrs.src.name}/plexus-component-metadata";

  nativeBuildInputs = [
    maven-pom-hook
    makeWrapper
  ];
  mavenGroupId = "org.codehaus.plexus";

  # the extractor's error path throws org.apache.maven.plugin.MojoExecutionException:
  # verifying the class resolves the catch type at load time, so the jar is
  # needed on the runtime classpath, not just javac's
  compileDependencies = [
    sisu.passthru.modules.sisu-plexus
    plexus-utils
    plexus-component-annotations
    asm
    jdom2
    qdox
    maven.passthru.modules.maven-plugin-api
  ];
  # slf4j-nop silences the API's "no binding" fallback.
  runtimeDependencies = [
    guice
    guava
    failureaccess
    slf4j-api_1
    slf4j-nop
  ];

  # merge the generator engine (mojos need maven-plugin-api's annotations and
  # are not invoked by the CLI) and the in-repo Main into one source root.
  # postUnpack runs before stdenv cds into sourceRoot, so the paths go
  # through the variable rather than the working directory
  postUnpack = ''
    rm -rf "$sourceRoot/src/main/java/org/codehaus/plexus/maven"
    mkdir -p "$sourceRoot/src/main/java/org/codehaus/plexus/metadata/cli"
    cp ${./src/org/codehaus/plexus/metadata/cli/Main.java} \
      "$sourceRoot/src/main/java/org/codehaus/plexus/metadata/cli/Main.java"
  '';

  postInstall = ''
    mkdir -p $out/bin $out/nix-support

    makeWrapper ${jdk}/bin/java $out/bin/plexus-metadata-generator \
      --add-flags "-cp" \
      --add-flags "$out/share/java/${finalAttrs.pname}-${finalAttrs.version}.jar:${lib.makeClasspath finalAttrs.passthru.runtimeClasspath}" \
      --add-flags "org.codehaus.plexus.metadata.cli.Main"

    # setup hook: generates components.xml during postBuild (see the
    # file-header comment for the configuration attributes)
    cp ${./setup-hook.sh} $out/nix-support/setup-hook
  '';

  meta.license = lib.licenses.asl20;
})
