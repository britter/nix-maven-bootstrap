{
  lib,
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

  sourceRoot = "${finalAttrs.src.name}/api";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "jakarta.annotation";

  # dual-licensed EPL-2.0 OR GPL-2.0-only with classpath exception; upstream's
  # rendered distribution resolves it to the EPL-2.0 text
  # (appended-resources/META-INF/LICENSE.vm)
  meta.license = lib.licenses.epl20;

  manifest."Automatic-Module-Name" = "java.annotation";
})
