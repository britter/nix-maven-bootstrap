# The Eclipse Sisu project (github.com/eclipse-sisu/sisu-project).
#
# Sisu-plexus is the Plexus container compat layer that maven-plugin-api and
# maven-core compile against; sisu-inject is its compile-time sibling. Like
# pkgs/by-name/ma/maven, this is a multi-module reactor modeled as one project
# derivation with the module jars under passthru.modules (keys = artifactIds).
#
# The module poms keep most third-party jars in provided scope (often
# optional): guice, and the junit family because the main jars ship
# PlexusTestCase/InjectedTestCase. Those ride compileOnlyDependencies — on
# javac's classpath, but out of the runtime closure; at runtime the container
# provides them (maven's own guice/slf4j-api), exactly as upstream intends.
{
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  maven-pom-hook,
  asm,
  javax-inject,
  slf4j-api_1,
  plexus-classworlds,
  plexus-utils,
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
  servlet-api = fetchMavenArtifact {
    groupId = "javax.servlet";
    artifactId = "servlet-api";
    version = "2.5";
    hash = "sha256-xljqNgpw+u6ttm+zyQpwLkFCoKt3aPmumChnjg2a1Nw=";
  };
  osgi-core = fetchMavenArtifact {
    groupId = "org.osgi";
    artifactId = "org.osgi.core";
    version = "5.0.0";
    hash = "sha256-tEDGv/KGMyr89crgZ7YGli52HA3wDl/Yp0bwsxJlYZs=";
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
  javax-annotation-api = fetchMavenArtifact {
    groupId = "javax.annotation";
    artifactId = "javax.annotation-api";
    version = "1.3.2";
    hash = "sha256-4EulGVvNVV3JVlD3zGFNFR5LzVLSmhC4qiGX86uJq5s=";
  };
  cdi-api = fetchMavenArtifact {
    groupId = "javax.enterprise";
    artifactId = "cdi-api";
    version = "1.2";
    hash = "sha256-zFziy8Yv6Wv1mvALugC96COhCURitDZHR4Y1ELdsBRg=";
  };
  plexus-component-annotations = fetchMavenArtifact {
    groupId = "org.codehaus.plexus";
    artifactId = "plexus-component-annotations";
    version = "2.2.0";
    hash = "sha256-UO25PHN4bmKCK0/hM24iiA/fFHGRNzz1yRE3DhZ0j88=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "sisu";
  version = "1.1.2";

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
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
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "org.eclipse.sisu.inject";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.eclipse.sisu";
      # compile scope in the parent pom (javax.inject) and the module pom
      # (asm: "ASM is required") — both jars ship in the maven dist
      compileDependencies = [
        javax-inject
        asm
      ];
      # provided (optional) scope in the module pom; the container supplies
      # them at runtime, the dist ships none of them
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
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "org.eclipse.sisu.plexus";
      nativeBuildInputs = [ maven-pom-hook ];
      mavenGroupId = "org.eclipse.sisu";
      # compile scope in the module pom (plus javax.inject from the parent
      # pom) — all ship in the maven dist
      compileDependencies = [
        finalAttrs.passthru.modules.sisu-inject
        javax-inject
        plexus-component-annotations
        plexus-classworlds
        plexus-utils
      ];
      # provided (optional) scope in the module pom; junit because the main
      # jar ships PlexusTestCase. Supplied by the container at runtime, the
      # dist ships none of them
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
  };
})
