# The distribution ships the "classes" classifier jar: guice's own classes,
# with javax.inject/aopalliance/guava/asm supplied by lib/ instead of
# jarjar-embedded — the main jar's com.google.inject.internal.asm.*
# relocation does not apply here, and guice 5 replaced CGLIB with its own
# aop package. Divergences from the upstream jar: no felix OSGi manifest
# headers (the osgi-core precedent), maven-pom-hook adds META-INF/maven
# where upstream disables the descriptor, and the pom's ant-style src/
# resource copy accidentally packs BUILD and META-INF
# LICENSE/NOTICE/DEPENDENCIES — dropped here.
{
  lib,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  maven-pom-hook,
  aopalliance,
  asm,
  error-prone-annotations,
  guava,
  javax-inject,
}:
let
  # jsr305 is guava's transitive compile dep, imported for
  # javax.annotation.Nullable/concurrent: annotation-only and never ships in
  # the distribution — compile-only, like guava's j2objc-annotations.
  jsr305 = fetchMavenArtifact {
    groupId = "com.google.code.findbugs";
    artifactId = "jsr305";
    version = "3.0.2";
    hash = "sha256-dmrSoHg/JoeWLIrXTO7MOKKLn3Ki0IXuQ4t4E+ko0Mc=";
  };
in
buildJavaPackage (finalAttrs: {
  pname = "guice";
  version = "5.1.0";

  src = fetchFromGitHub {
    owner = "google";
    repo = "guice";
    tag = finalAttrs.version;
    hash = "sha256-4WwZXJnQ6gy/biGChzffhDjoY/ZdMOPMGsIgWWl6iBc=";
  };

  sourceRoot = "${finalAttrs.src.name}/core";
  mainSourcesDir = "src";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.inject";

  meta.license = lib.licenses.asl20;

  compileDependencies = [
    aopalliance
    asm
    error-prone-annotations
    guava
    javax-inject
  ];
  compileOnlyDependencies = [ jsr305 ];

  # upstream's compiler setup: SourceFormatter reports constructor and method
  # parameter names in binding errors when the bytecode carries them
  javacFlags = [ "-parameters" ];

  manifest."Automatic-Module-Name" = "com.google.guice";
})
