{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "javax.inject";
  version = "1";

  src = fetchFromGitHub {
    owner = "javax-inject";
    repo = "javax-inject";
    tag = finalAttrs.version;
    hash = "sha256-/cgR2LZVRO5cFf5Os4SU1LDYR+IzMmaNizLMPS2gV+c=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.inject";

  meta.license = lib.licenses.asl20;

  mainSourcesDir = "src";
})
