# The Eclipse Sisu reactor: sisu-inject and its Plexus container compat layer
# sisu-plexus, module jars under passthru.modules.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  annotation-processor-hook,
  maven-pom-hook,
  asm,
  cdi-api,
  javax-annotation-api,
  javax-inject,
  osgi-core,
  plexus-classworlds,
  plexus-component-annotations,
  plexus-utils,
  servlet-api,
  slf4j-api_1,
}:
let
  # Third-party compile-time jars, pinned by sisu's root pom
  guice = fetchMavenArtifact {
    groupId = "com.google.inject";
    artifactId = "guice";
    version = "4.2.3";
    hash = "sha256-oh5Q/7tn563FtGz3ueGkgPHg8E/UIB3bHGXakSkGAa8=";
  };
  guice-servlet = fetchMavenArtifact {
    groupId = "com.google.inject.extensions";
    artifactId = "guice-servlet";
    version = "4.2.3";
    hash = "sha256-V/FqNnxc0gDEJ1kczl3oYUY2n83ZDqcugpZ5OSekMk0=";
  };
  junit = fetchMavenArtifact {
    groupId = "junit";
    artifactId = "junit";
    version = "4.13.2";
    hash = "sha256-jklbY0Rp1k+4rPo0laBly6zIoP/1XOHjEAe+TBbcV9M=";
  };
  junit-jupiter-api = fetchMavenArtifact {
    groupId = "org.junit.jupiter";
    artifactId = "junit-jupiter-api";
    version = "5.14.4";
    hash = "sha256-qhrghf2S39v4XYZ+YOWa3FmbrBg7Rvx+BpgZi/QmrT8=";
  };
  testng = fetchMavenArtifact {
    groupId = "org.testng";
    artifactId = "testng";
    version = "6.14.3";
    hash = "sha256-cma2i5Zo6gxOhuOE/XLMqimiCiU4sgxYb9OQLwCLEU4=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "sisu";
  version = "1.1.2";

  src = fetchFromGitHub {
    owner = "eclipse-sisu";
    repo = "sisu-project";
    tag = "releases/${finalAttrs.version}";
    hash = "sha256-hRyiA6i5yHy0u/0gQFoii6FCRXLtbrsfdG7AEG2FYsk=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    ln -s ${finalAttrs.src} $out/src
  '';

  # Module keys are dot-free so flake installable paths can traverse them
  # (.#sisu.passthru.modules.sisu-inject); the pnames carry the real
  # artifactIds.
  passthru.modules = {
    sisu-inject = buildJavaPackage {
      pname = "org.eclipse.sisu.inject";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      subdir = "org.eclipse.sisu.inject";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.eclipse.sisu";
      meta.license = lib.licenses.epl20;
      compileDependencies = [
        javax-inject
        asm
      ];
      compileOnlyDependencies = [
        guice
        guice-servlet
        javax-annotation-api
        slf4j-api_1
        servlet-api
        cdi-api
        osgi-core
        junit
        junit-jupiter-api
        testng
      ];
      manifest."Automatic-Module-Name" = "org.eclipse.sisu.inject";
    };

    sisu-plexus = buildJavaPackage {
      pname = "org.eclipse.sisu.plexus";
      inherit (finalAttrs) version;
      inherit (finalAttrs) src;
      subdir = "org.eclipse.sisu.plexus";
      nativeBuildInputs = [
        annotation-processor-hook
        maven-pom-hook
      ];
      annotationProcessorClasses = [ "org.eclipse.sisu.space.SisuIndexAPT6" ];
      annotationProcessorJars = [ finalAttrs.passthru.modules.sisu-inject ];
      mavenGroupId = "org.eclipse.sisu";
      meta.license = lib.licenses.epl20;
      compileDependencies = [
        finalAttrs.passthru.modules.sisu-inject
        javax-inject
        plexus-component-annotations
        plexus-classworlds
        plexus-utils
      ];
      # junit: the main jar ships PlexusTestCase
      compileOnlyDependencies = [
        guice
        javax-annotation-api
        cdi-api
        slf4j-api_1
        osgi-core
        junit
      ];
      manifest."Automatic-Module-Name" = "org.eclipse.sisu.plexus";
    };
  };

  meta = {
    description = "Eclipse Sisu project; module jars under passthru.modules";
    license = lib.licenses.epl20;
  };
})
