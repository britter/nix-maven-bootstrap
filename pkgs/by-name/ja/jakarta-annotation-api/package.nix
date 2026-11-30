{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "jakarta.annotation-api";
  version = "1.3.5";

  src = fetchFromGitHub {
    owner = "jakartaee";
    repo = "common-annotations-api";
    tag = finalAttrs.version;
    hash = "sha256-fSe7sQaVO3d/gAn3ibGHh3pSMEogYPpwBQElUpjYWGA=";
  };

  subdir = "api";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "jakarta.annotation";

  manifest."Automatic-Module-Name" = "java.annotation";
})
