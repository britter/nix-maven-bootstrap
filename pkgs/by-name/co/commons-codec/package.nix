{
  lib,
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
}:
buildJavaPackage {
  pname = "commons-codec";
  version = "1.23.0";

  src = fetchFromGitHub {
    owner = "apache";
    repo = "commons-codec";
    tag = "rel/commons-codec-1.23.0";
    hash = "sha256-qLzAFW5FePx33QyDx269hRB0uMabJ7V8PU5BUXKt5PU=";
  };

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "commons-codec";

  meta.license = lib.licenses.asl20;

  manifest."Automatic-Module-Name" = "org.apache.commons.codec";
}
