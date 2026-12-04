# Upstream artifactId is error_prone_annotations; pname normalizes the
# underscores to dashes.
{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "error-prone-annotations";
  version = "2.50.0";

  src = fetchFromGitHub {
    owner = "google";
    repo = "error-prone";
    tag = "v2.50.0";
    hash = "sha256-0ZlVJWTQy/bW3Iz3bo/gU9mgt0t4d8la6XbhYgM4Uy8=";
  };

  sourceRoot = "${finalAttrs.src.name}/annotations";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.errorprone";
  mavenArtifactId = "error_prone_annotations";

  meta.license = lib.licenses.asl20;
})
