# The Eclipse Sisu project (github.com/eclipse-sisu/sisu-project).
#
# Sisu-plexus is the Plexus container compat layer that maven-plugin-api and
# maven-core compile against; sisu-inject is its compile-time sibling. Like
# pkgs/maven, this is a multi-module reactor modeled as one project
# derivation with the module jars under passthru.modules (keys = artifactIds).
#
# guice is provided-scope in both module poms but sits on the compile
# classpath; junit too, because the main jars ship PlexusTestCase and
# InjectedTestCase.
{
  stdenvNoCC,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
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
  slf4j-api = fetchMavenArtifact {
    groupId = "org.slf4j";
    artifactId = "slf4j-api";
    version = "1.7.36";
    hash = "sha256-0+9XXj5JeWeNwBvx3M5RAhSTtNEft/G+itmCh3wWocA=";
  };
  servlet-api = fetchMavenArtifact {
    groupId = "javax.servlet";
    artifactId = "servlet-api";
    version = "2.5";
    hash = "sha256-xljqNgpw+u6ttm+zyQpwLkFCoKt3aPmumChnjg2a1Nw=";
  };
  javax-inject = fetchMavenArtifact {
    groupId = "javax.inject";
    artifactId = "javax.inject";
    version = "1";
    hash = "sha256-kcdwRKUMSBY2wy2Rb9ickRinIZU5BFLIEGUID5V95/8=";
  };
  asm = fetchMavenArtifact {
    groupId = "org.ow2.asm";
    artifactId = "asm";
    version = "9.11.1";
    hash = "sha256-rk5uENWdChUAMXdkshiBrYg/hVDjPGbmFC9wMsb7Vmw=";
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
      deps = [
        guice
        guice-servlet
        javax-inject
        javax-annotation-api
        slf4j-api
        servlet-api
        cdi-api
        asm
        osgi-core
        junit
        junit-jupiter-api
        testng
      ];
      automaticModuleName = "org.eclipse.sisu.inject";
    };

    sisu-plexus = buildJavaPackage {
      pname = "org.eclipse.sisu.plexus";
      version = finalAttrs.version;
      src = finalAttrs.src;
      subdir = "org.eclipse.sisu.plexus";
      deps = [
        finalAttrs.passthru.modules.sisu-inject
        guice
        javax-inject
        slf4j-api
        osgi-core
        junit
        plexus-component-annotations
        plexus-classworlds
        plexus-utils
      ];
      automaticModuleName = "org.eclipse.sisu.plexus";
    };
  };

  meta = {
    description = "Eclipse Sisu project; module jars under passthru.modules";
  };
})
