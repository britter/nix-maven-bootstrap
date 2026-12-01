{
  lib,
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

  # CDDL-1.1 OR GPL-2.0-only with classpath exception, the JavaEE API license;
  # no single nixpkgs license attribute — and this jar does not ship in the
  # distribution, so no license text is needed for it
  meta.license = {
    spdxId = "CDDL-1.1 OR GPL-2.0-only WITH Classpath-exception-2.0";
    fullName = "CDDL + GPLv2 with classpath exception";
  };

  manifest."Automatic-Module-Name" = "java.annotation";
})
