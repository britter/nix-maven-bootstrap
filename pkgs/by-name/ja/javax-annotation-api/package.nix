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
