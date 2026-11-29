# JSR-250: Common Annotations for the Java Platform (javax.annotation) —
# @Generated, @PostConstruct, @PreDestroy, @Resource, the security annotations.
#
# Source is the Java EE project's own repository at the 1.3.2 tag (the pom's
# scm; the project later moved to eclipse-ee4j as common-annotations-api,
# whose 1.3.5 release builds jakarta.annotation-api). Zero compile
# dependencies; the sources target Java 8, like the released jar.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "javax.annotation-api";
  version = "1.3.2";

  src = fetchFromGitHub {
    owner = "javaee";
    repo = "javax.annotation";
    tag = finalAttrs.version;
    hash = "sha256-8V0aNgGAcMGKRPwL1cVGUM6RK/P+G1Gz5rTO50n1GKg=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.annotation";

  manifest."Automatic-Module-Name" = "java.annotation";
})
