{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage (finalAttrs: {
  pname = "failureaccess";
  # in-tree pom still says 1.0.2: the release CI overrides the version, the
  # bump was never committed
  version = "1.0.3";

  src = fetchFromGitHub {
    owner = "google";
    repo = "guava";
    tag = "v33.4.0";
    hash = "sha256-eIvZpBlKgJhO3QdcpsU4sJWXh5EwT12XXC6xc/y8r3I=";
  };

  sourceRoot = "${finalAttrs.src.name}/futures/failureaccess";
  mainSourcesDir = "src";

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "com.google.guava";

  meta.license = lib.licenses.asl20;
})
