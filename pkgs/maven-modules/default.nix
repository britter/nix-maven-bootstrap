# The Apache Maven modules, one Nix package per artifact (jar).
#
# Maven builds these through a multi-module reactor from a single repository;
# here each module jar is its own derivation built from the shared monorepo
# source. Dependencies between modules are expressed as ordinary Nix
# dependencies (`deps`), which become classpath entries. Adding a module is a
# matter of declaring its `pname` (== artifactId == monorepo subdirectory),
# its `deps`, and its modello configuration, if it has .mdo models.
{
  fetchFromGitHub,
  plexus-utils,
  buildJavaPackage,
  modello,
}:
let
  version = "3.10.2";

  # The monorepo source is shared by all modules; fetchFromGitHub is
  # content-addressed, so every module unpacks the same store path.
  src = fetchFromGitHub {
    owner = "apache";
    repo = "maven";
    tag = "maven-${version}";
    hash = "sha256-QpZeaZGQRsV1NNEOvARrc/kk4uHFBj6KBcwYXLQdYME=";
  };
in
{
  maven-model = buildJavaPackage (finalAttrs: {
    pname = "maven-model";
    inherit version src;
    subdir = finalAttrs.pname;
    deps = [ plexus-utils ];
    automaticModuleName = "org.apache.maven.${finalAttrs.pname}";
    inherit modello;
    modelloModels = [ "${finalAttrs.pname}/src/main/mdo/maven.mdo" ];
    modelloTypes = [
      "java"
      "xpp3-reader"
      "xpp3-extended-reader"
      "xpp3-writer"
      "xpp3-extended-writer"
    ];
    # Model version from maven-model/pom.xml's modello-maven-plugin configuration
    modelloVersion = "4.0.0";
  });
}
