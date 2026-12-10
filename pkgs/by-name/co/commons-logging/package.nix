{
  lib,
  fetchFromGitHub,
  fetchMavenArtifact,
  buildJavaPackage,
  maven-pom-hook,
  servlet-api,
  slf4j-api,
}:
# The distribution jar carries the optional logging adapters, and their
# sources import the vendor APIs at compile time, so the adapters' pins are
# fetched as binary jars — compile-only, they never ship anywhere.
let
  adapterPins = [
    (fetchMavenArtifact {
      groupId = "org.apache.logging.log4j";
      artifactId = "log4j-1.2-api";
      version = "2.26.0";
      hash = "sha256-1PGqkCca/+bT9WaJBffSasO0rMRp+56c7g/VS+C/5xw=";
    })
    (fetchMavenArtifact {
      groupId = "org.apache.logging.log4j";
      artifactId = "log4j-api";
      version = "2.26.0";
      hash = "sha256-gg3nu69DDq8uPlzLkvI+IIV5fFrE1Pf8bItmD776Hbw=";
    })
    (fetchMavenArtifact {
      groupId = "jakarta.servlet";
      artifactId = "jakarta.servlet-api";
      version = "5.0.0";
      hash = "sha256-M9OlvagsfS8biYaF+qlU8fw097CuXC9szG0FHooQlzs=";
    })
    (fetchMavenArtifact {
      groupId = "avalon-framework";
      artifactId = "avalon-framework";
      version = "4.1.5";
      hash = "sha256-gz8eUN+mKPE9SkIGs+xtj0LpYoSjXXbActiAgEt0egQ=";
    })
    (fetchMavenArtifact {
      groupId = "logkit";
      artifactId = "logkit";
      version = "2.0";
      hash = "sha256-o8ceTTv3GBxkssJs8VUzA+f5lHUY/FOUqbLyLL05hCM=";
    })
  ];
in
buildJavaPackage (_finalAttrs: {
  pname = "commons-logging";
  version = "1.4.0";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "commons-logging";
    tag = "rel/commons-logging-1.4.0";
    hash = "sha256-KR9JHzvRHhCQqXIx2uDrp2BR7seUjoTMLUpTKC4iiQQ=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "commons-logging";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.apache.commons.logging";

  # every dependency in the pom is optional or provided — none propagates
  compileOnlyDependencies = [
    slf4j-api
    servlet-api
  ]
  ++ adapterPins;
})
